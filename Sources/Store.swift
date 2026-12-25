import AppKit
import ServiceManagement

struct AppRow: Identifiable {
    let id: String
    let name: String
    let icon: NSImage?
    let isHelper: Bool
}

/// Apps that share one menu bar icon. Clicking it shows or hides theirs.
struct AppGroup: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var symbol: String
    var apps: Set<String> = []

    static let symbols = ["square.grid.2x2", "folder", "briefcase", "hammer", "star", "bubble.left", "gamecontroller", "cloud"]
}

/// Where an app's icon goes.
enum Place: Hashable {
    case shown, hidden, group(UUID)
}

/// Knows which apps to hide and asks macOS to hide or show them.
final class Store: ObservableObject {
    @Published var apps: [AppRow] = []
    @Published var hidden: Set<String> = []
    @Published var groups: [AppGroup] = []
    @Published var collapsed = false
    @Published var openGroup: UUID?
    @Published var autoHide = 10
    @Published var startsAtLogin = false
    @Published var error: String?

    private let defaults = UserDefaults.standard
    private var assertion: Any?
    private var generation = 0
    private var timer: Timer?

    func start() {
        defaults.register(defaults: ["autoCollapse": 10])
        hidden = Set(defaults.stringArray(forKey: "hidden") ?? [])
        if let data = defaults.data(forKey: "groups"), let saved = try? JSONDecoder().decode([AppGroup].self, from: data) {
            groups = saved
        }
        autoHide = defaults.integer(forKey: "autoCollapse")
        // An app launched while collapsed is not on the allow-list yet, so refresh it.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self, self.assertion != nil else { return }
                self.apply()
            }
        collapse()
    }

    // MARK: Settings

    func place(of id: String) -> Place {
        if let group = groups.first(where: { $0.apps.contains(id) }) { return .group(group.id) }
        return hidden.contains(id) ? .hidden : .shown
    }

    /// An app is in one place only: shown, hidden or in one group.
    func move(_ id: String, to place: Place) {
        hidden.remove(id)
        for index in groups.indices { groups[index].apps.remove(id) }
        switch place {
        case .shown: break
        case .hidden: hidden.insert(id)
        case .group(let group):
            if let index = groups.firstIndex(where: { $0.id == group }) { groups[index].apps.insert(id) }
        }
        defaults.set(hidden.sorted(), forKey: "hidden")
        saveGroups()
        collapse()
    }

    func addGroup() {
        groups.append(AppGroup(name: "Group \(groups.count + 1)", symbol: AppGroup.symbols[groups.count % AppGroup.symbols.count]))
        saveGroups()
    }

    func updateGroup(_ group: AppGroup) {
        guard let index = groups.firstIndex(where: { $0.id == group.id }) else { return }
        groups[index] = group
        saveGroups()
    }

    /// Its apps go back to being shown.
    func removeGroup(_ id: UUID) {
        groups.removeAll { $0.id == id }
        if openGroup == id { openGroup = nil }
        saveGroups()
        apply()
    }

    private func saveGroups() { defaults.set(try? JSONEncoder().encode(groups), forKey: "groups") }

    func setAutoHide(_ seconds: Int) {
        autoHide = seconds
        defaults.set(seconds, forKey: "autoCollapse")
        scheduleCollapse()
    }

    func setStartsAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            error = nil
        } catch { self.error = error.localizedDescription }
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// Reloads what the panel shows. Called each time it opens.
    func refresh() {
        startsAtLogin = SMAppService.mainApp.status == .enabled
        var seen: Set<String> = [Bundle.main.bundleIdentifier ?? ""]
        var rows: [AppRow] = []
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy != .prohibited {
            guard let id = app.bundleIdentifier, seen.insert(id).inserted else { continue }
            // macOS does not say who owns an icon. Helpers and system agents rarely do.
            let path = app.bundleURL?.path ?? ""
            let isMainApp = path.hasPrefix("/Applications/") && !path.dropLast(4).contains(".app/")
                && !id.hasPrefix("com.apple.")
            rows.append(AppRow(id: id, name: app.localizedName ?? id, icon: app.icon,
                               isHelper: !isMainApp && place(of: id) == .shown))
        }
        // Keep hidden apps that are not running, so they can be switched off again.
        for id in groups.reduce(hidden, { $0.union($1.apps) }).subtracting(seen) {
            let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            rows.append(AppRow(id: id, name: url?.deletingPathExtension().lastPathComponent ?? id,
                               icon: url.map { NSWorkspace.shared.icon(forFile: $0.path) }, isHelper: false))
        }
        apps = rows.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Hide / show

    /// What should be out of sight right now.
    var tucked: Set<String> {
        groups.filter { $0.id != openGroup }.reduce(collapsed ? hidden : []) { $0.union($1.apps) }
    }

    func toggle() {
        collapsed.toggle()
        apply()
    }

    func toggleGroup(_ id: UUID) {
        openGroup = openGroup == id ? nil : id
        apply()
    }

    func collapse() {
        collapsed = true
        openGroup = nil
        apply()
    }

    /// Shows every icon, groups included, until the next click.
    func showAll() {
        collapsed = false
        openGroup = nil
        release()
    }

    private func release() {
        generation += 1
        if let assertion { MBVInvalidate(assertion) }
        assertion = nil
        scheduleCollapse()
    }

    private func apply() {
        let tucked = self.tucked
        guard !tucked.isEmpty else { return release() }
        scheduleCollapse()
        // macOS only recognizes apps in /Applications on the allow-list. From
        // anywhere else Tuckbar would hide its own arrow too.
        guard Bundle.main.bundleURL.deletingLastPathComponent().path == "/Applications" else {
            error = "Move Tuckbar to the Applications folder to hide icons."
            NSLog("Tuckbar: not running from /Applications, hiding is off")
            collapsed = false
            return
        }
        generation += 1
        let current = generation
        let running = NSWorkspace.shared.runningApplications
        // An app's icon may belong to a helper inside its bundle, so hide those too.
        let hiddenPaths = running.filter { tucked.contains($0.bundleIdentifier ?? "") }
            .compactMap { $0.bundleURL.map { $0.path + "/" } }
        let allowed = Set(running.filter { app in
            !hiddenPaths.contains { (app.bundleURL?.path ?? "").hasPrefix($0) }
        }.compactMap(\.bundleIdentifier))
            .subtracting(tucked).union([Bundle.main.bundleIdentifier!]).sorted()
        // Unknown system item numbers are ignored, so this keeps all of them visible.
        MBVActivate((0..<64).map { NSNumber(value: $0) }, allowed) { [weak self] new, message in
            guard let self, current == self.generation else {
                if let new { MBVInvalidate(new) }
                return
            }
            // Take the new restriction before dropping the old one to avoid a flash.
            let old = self.assertion
            self.assertion = new
            if let old { MBVInvalidate(old) }
            if new == nil { self.collapsed = false }
            self.error = message
            if let message { NSLog("Tuckbar: %@", message) }
        }
    }

    private func scheduleCollapse() {
        timer?.invalidate()
        guard autoHide > 0, openGroup != nil || (!collapsed && !(hidden.isEmpty && groups.isEmpty)) else { return }
        timer = .scheduledTimer(withTimeInterval: TimeInterval(autoHide), repeats: false) { [weak self] _ in
            // A pointer in the menu bar means the user is still busy there.
            let pointer = NSEvent.mouseLocation
            let inBar = NSScreen.screens.contains { $0.frame.contains(pointer) && pointer.y >= $0.visibleFrame.maxY }
            guard let self else { return }
            inBar || self.hasOpenPanel ? self.scheduleCollapse() : self.collapse()
        }
    }

    /// Whether a menu or panel of a tucked app is open. Hiding its icon now would pull it away.
    private var hasOpenPanel: Bool {
        let ids = groups.reduce(hidden) { $0.union($1.apps) }
        let pids = Set(NSWorkspace.shared.runningApplications.filter { ids.contains($0.bundleIdentifier ?? "") }.map(\.processIdentifier))
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, pids.contains(pid),
                  let layer = window[kCGWindowLayer as String] as? Int, (25...101).contains(layer),
                  let bounds = window[kCGWindowBounds as String] as? [String: CGFloat] else { return false }
            return (bounds["Height"] ?? 0) > 40
        }
    }
}

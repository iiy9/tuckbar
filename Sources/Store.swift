import AppKit
import ServiceManagement

struct AppRow: Identifiable {
    let id: String
    let name: String
    let icon: NSImage?
    let isHelper: Bool
}

/// Knows which apps to hide and asks macOS to hide or show them.
final class Store: ObservableObject {
    @Published var apps: [AppRow] = []
    @Published var hidden: Set<String> = []
    @Published var collapsed = false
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
        autoHide = defaults.integer(forKey: "autoCollapse")
        // An app launched while collapsed is not on the allow-list yet, so refresh it.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self, self.collapsed else { return }
                self.collapse()
            }
        if !hidden.isEmpty { collapse() }
    }

    // MARK: Settings

    func setHidden(_ id: String, _ on: Bool) {
        if on { hidden.insert(id) } else { hidden.remove(id) }
        defaults.set(hidden.sorted(), forKey: "hidden")
        hidden.isEmpty ? expand() : collapse()
    }

    func setAutoHide(_ seconds: Int) {
        autoHide = seconds
        defaults.set(seconds, forKey: "autoCollapse")
        if !collapsed { scheduleCollapse() }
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
                               isHelper: !isMainApp && !hidden.contains(id)))
        }
        // Keep hidden apps that are not running, so they can be switched off again.
        for id in hidden.subtracting(seen) {
            let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            rows.append(AppRow(id: id, name: url?.deletingPathExtension().lastPathComponent ?? id,
                               icon: url.map { NSWorkspace.shared.icon(forFile: $0.path) }, isHelper: false))
        }
        apps = rows.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Hide / show

    func toggle() { collapsed ? expand() : collapse() }

    func collapse() {
        timer?.invalidate()
        // macOS only recognizes apps in /Applications on the allow-list. From
        // anywhere else Tuckbar would hide its own arrow too.
        guard Bundle.main.bundleURL.deletingLastPathComponent().path == "/Applications" else {
            error = "Move Tuckbar to the Applications folder to hide icons."
            NSLog("Tuckbar: not running from /Applications, hiding is off")
            return
        }
        generation += 1
        let current = generation
        let running = NSWorkspace.shared.runningApplications
        // An app's icon may belong to a helper inside its bundle, so hide those too.
        let hiddenPaths = running.filter { hidden.contains($0.bundleIdentifier ?? "") }
            .compactMap { $0.bundleURL.map { $0.path + "/" } }
        let allowed = Set(running.filter { app in
            !hiddenPaths.contains { (app.bundleURL?.path ?? "").hasPrefix($0) }
        }.compactMap(\.bundleIdentifier))
            .subtracting(hidden).union([Bundle.main.bundleIdentifier!]).sorted()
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
            self.collapsed = new != nil
            self.error = message
            if let message { NSLog("Tuckbar: %@", message) }
        }
    }

    func expand() {
        generation += 1
        if let assertion { MBVInvalidate(assertion) }
        assertion = nil
        collapsed = false
        scheduleCollapse()
    }

    private func scheduleCollapse() {
        timer?.invalidate()
        guard autoHide > 0, !hidden.isEmpty else { return }
        timer = .scheduledTimer(withTimeInterval: TimeInterval(autoHide), repeats: false) { [weak self] _ in
            // A pointer in the menu bar means the user is still busy there.
            let pointer = NSEvent.mouseLocation
            let inBar = NSScreen.screens.contains { $0.frame.contains(pointer) && pointer.y >= $0.visibleFrame.maxY }
            inBar ? self?.scheduleCollapse() : self?.collapse()
        }
    }
}

import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let store = Store()
    private let popover = NSPopover()
    private var updates: Set<AnyCancellable> = []
    private var groupItems: [UUID: NSStatusItem] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.autosaveName = "tuckbar"
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        popover.behavior = .transient
        let controller = NSHostingController(rootView: PanelView(store: store))
        controller.sizingOptions = .preferredContentSize
        popover.contentViewController = controller
        store.$collapsed.sink { [weak self] collapsed in
            self?.item.button?.image = NSImage(systemSymbolName: collapsed ? "chevron.left" : "chevron.right",
                                               accessibilityDescription: collapsed ? "Show icons" : "Hide icons")
        }.store(in: &updates)
        store.$groups.combineLatest(store.$openGroup).sink { [weak self] in self?.updateGroupIcons($0, open: $1) }
            .store(in: &updates)
        store.start()
    }

    /// Opening the app again while it runs is the way back if the arrow is ever lost.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        store.showAll()
        showPanel(from: item)
        return false
    }

    /// One icon per group, filled while the group is open.
    private func updateGroupIcons(_ groups: [AppGroup], open: UUID?) {
        for (id, old) in groupItems where !groups.contains(where: { $0.id == id }) {
            NSStatusBar.system.removeStatusItem(old)
            groupItems[id] = nil
        }
        for group in groups {
            let icon = groupItems[group.id] ?? {
                let new = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
                new.autosaveName = "group-\(group.id)"
                new.button?.target = self
                new.button?.action = #selector(groupClicked)
                new.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
                groupItems[group.id] = new
                return new
            }()
            let filled = NSImage(systemSymbolName: group.symbol + ".fill", accessibilityDescription: group.name)
            let plain = NSImage(systemSymbolName: group.symbol, accessibilityDescription: group.name)
            icon.button?.image = group.id == open ? filled ?? plain : plain
            icon.button?.toolTip = group.name
        }
    }

    private var wantsPanel: Bool {
        let event = NSApp.currentEvent
        return event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
    }

    @objc private func clicked() {
        wantsPanel || store.hidden.isEmpty ? showPanel(from: item) : store.toggle()
    }

    @objc private func groupClicked(_ sender: NSStatusBarButton) {
        guard let (id, icon) = groupItems.first(where: { $0.value.button === sender }) else { return }
        let isEmpty = store.groups.first { $0.id == id }?.apps.isEmpty ?? true
        wantsPanel || isEmpty ? showPanel(from: icon) : store.toggleGroup(id)
    }

    private func showPanel(from item: NSStatusItem) {
        guard let button = item.button, !popover.isShown else { return popover.performClose(nil) }
        store.refresh()
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

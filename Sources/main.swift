import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let store = Store()
    private let popover = NSPopover()
    private var iconUpdates: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.autosaveName = "tuckbar"
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        popover.behavior = .transient
        let controller = NSHostingController(rootView: PanelView(store: store))
        controller.sizingOptions = .preferredContentSize
        popover.contentViewController = controller
        iconUpdates = store.$collapsed.sink { [weak self] collapsed in
            self?.item.button?.image = NSImage(systemSymbolName: collapsed ? "chevron.left" : "chevron.right",
                                               accessibilityDescription: collapsed ? "Show icons" : "Hide icons")
        }
        store.start()
    }

    /// Opening the app again while it runs is the way back if the arrow is ever lost.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        store.expand()
        showPanel()
        return false
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        let wantsPanel = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        wantsPanel || store.hidden.isEmpty ? showPanel() : store.toggle()
    }

    private func showPanel() {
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

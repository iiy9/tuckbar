// Draws the app icon and the README images. Uses made-up data, never your own apps.
import AppKit
import SwiftUI

/// Controls only use their accent color in the key window.
final class KeyWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
}

@MainActor func png(_ rep: NSBitmapImageRep, _ path: String) {
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

@MainActor func renderPanel(dark: Bool, to path: String) {
    let store = Store()
    let demo = [("Calendar", true), ("Mail", false), ("Music", true), ("Notes", true), ("Weather", false)]
    store.apps = demo.map { name, _ in
        AppRow(id: name, name: name, icon: NSWorkspace.shared.icon(forFile: "/System/Applications/\(name).app"), isHelper: false)
    }
    store.hidden = Set(demo.filter(\.1).map(\.0))
    store.collapsed = true
    store.startsAtLogin = true
    let host = NSHostingView(rootView: PanelView(store: store)
        .environment(\.controlActiveState, .key)
        .background(Color(nsColor: .windowBackgroundColor)).clipShape(.rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.secondary.opacity(0.35))).padding(16))
    host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let window = KeyWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
    window.backgroundColor = .clear
    window.isOpaque = false
    window.appearance = host.appearance
    window.contentView = host
    window.setFrameOrigin(NSPoint(x: -5000, y: -5000))
    window.orderFrontRegardless()
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let size = host.bounds.size
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    host.cacheDisplay(in: host.bounds, to: rep)
    png(rep, path)
}

_ = NSApplication.shared
let out = CommandLine.arguments[1]
MainActor.assumeIsolated {
    let iconset = out + "/AppIcon.iconset"
    try! FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let renderer = ImageRenderer(content: Mark().padding(100))
            renderer.scale = CGFloat(points * scale) / 1024
            png(NSBitmapImageRep(cgImage: renderer.cgImage!), "\(iconset)/icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png")
        }
    }
    renderPanel(dark: false, to: out + "/panel-light.png")
    renderPanel(dark: true, to: out + "/panel-dark.png")
}

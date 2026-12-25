// The stage for the README animations: a menu bar, a pointer, a caption and the app's real panel.
// Everything on it is made-up data. Shared by Tuckbar, Portbar, Clipbar and Cambar.
import AppKit
import SwiftUI

let ink = Color(red: 0.09, green: 0.09, blue: 0.10), paper = Color(red: 0.96, green: 0.95, blue: 0.93)

/// 0 before `start`, 1 after `start + length`, eased in between.
func ramp(_ t: Double, _ start: Double, _ length: Double = 0.35) -> Double {
    let x = min(max((t - start) / length, 0), 1)
    return x * x * (3 - 2 * x)
}

struct BarIcon {
    var symbol: String
    var shown = 1.0
    var active = false
}

struct Scene {
    var size: CGSize
    var icons: [BarIcon] = []
    var caption = ""
    var captionOpacity = 1.0
    var pointer = CGPoint.zero
    var press = 0.0
    var panel: AnyView?
    var panelOpacity = 1.0
    var panelX: CGFloat = 0
    var overlay: AnyView?
    var keys: AnyView?

    /// Where an icon sits, counted from the left in `icons`.
    func center(of index: Int) -> CGPoint {
        let right = icons[(index + 1)...].reduce(0) { $0 + $1.shown * 36 }
        return CGPoint(x: size.width - 74 - right - 18, y: 19)
    }

    /// Picks the caption for a moment and fades it at the changes.
    mutating func say(_ lines: [(Double, String)], at t: Double) {
        guard let index = lines.lastIndex(where: { $0.0 <= t }) else { return captionOpacity = 0 }
        caption = lines[index].1
        let next = index + 1 < lines.count ? lines[index + 1].0 : .infinity
        captionOpacity = ramp(t, lines[index].0, 0.25) * (1 - ramp(t, next - 0.2, 0.2))
    }

    /// Moves the pointer along its stops. Each stop is a time to arrive and a place.
    mutating func move(_ stops: [(Double, CGPoint)], clicks: [Double], at t: Double) {
        pointer = stops[0].1
        for (from, to) in zip(stops, stops.dropFirst()) {
            let p = ramp(t, max(from.0, to.0 - 0.7), min(0.7, to.0 - from.0))
            if p > 0 { pointer = CGPoint(x: from.1.x + (to.1.x - from.1.x) * p, y: from.1.y + (to.1.y - from.1.y) * p) }
        }
        press = clicks.map { ramp(t, $0 - 0.1, 0.1) * (1 - ramp(t, $0 + 0.05, 0.2)) }.max() ?? 0
    }
}

struct StageView: View {
    let scene: Scene

    var body: some View {
        ZStack(alignment: .topLeading) {
            paper
            Text(scene.caption)
                .font(.system(size: 38, weight: .bold)).tracking(-0.8).lineSpacing(2)
                .foregroundStyle(ink).opacity(scene.captionOpacity)
                .frame(width: scene.panel == nil ? scene.size.width : scene.size.width - 440,
                       height: scene.size.height - 38, alignment: scene.panel == nil ? .center : .leading)
                .multilineTextAlignment(scene.panel == nil ? .center : .leading)
                .offset(x: scene.panel == nil ? 0 : 44, y: 38)
            bar
            if let panel = scene.panel {
                panel
                    .background(Color.white, in: .rect(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(ink.opacity(0.14)))
                    .overlay(alignment: .topLeading) { scene.overlay }
                    .compositingGroup()
                    .offset(x: scene.panelX, y: 46 - 6 * (1 - scene.panelOpacity)).opacity(scene.panelOpacity)
            }
            scene.keys
            Image(nsImage: NSCursor.arrow.image).resizable().scaledToFit().frame(height: 30)
                .scaleEffect(1 - 0.18 * scene.press, anchor: .topLeading)
                .offset(x: scene.pointer.x - 6, y: scene.pointer.y - 5)
        }
        .frame(width: scene.size.width, height: scene.size.height).clipped()
        .environment(\.colorScheme, .light)
    }

    private var bar: some View {
        HStack(spacing: 0) {
            Image(systemName: "apple.logo").font(.system(size: 16)).padding(.trailing, 18)
            Text("Finder").bold()
            Spacer()
            ForEach(scene.icons.indices, id: \.self) { index in
                let icon = scene.icons[index]
                Image(systemName: icon.symbol).font(.system(size: 15, weight: .medium)).fixedSize()
                    .frame(width: 36, height: 26)
                    .background(ink.opacity(icon.active ? 0.12 : 0), in: .rect(cornerRadius: 7))
                    .scaleEffect(icon.shown).opacity(icon.shown).frame(width: 36 * icon.shown)
            }
            Text("9:41").frame(width: 56, alignment: .trailing)
        }
        .font(.system(size: 14)).foregroundStyle(ink)
        .padding(.horizontal, 18).frame(width: scene.size.width, height: 38).background(.white)
    }
}

final class KeyWindow: NSWindow {
    override var isKeyWindow: Bool { true }
}

/// Writes numbered PNG frames for ffmpeg, plus one still.
@MainActor func render(size: CGSize, seconds: Double, fps: Double = 20, still: Double, to folder: String, _ scene: (Double) -> Scene) {
    _ = NSApplication.shared
    try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    let host = NSHostingView(rootView: StageView(scene: scene(0)))
    host.appearance = NSAppearance(named: .aqua)
    let window = KeyWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
    window.appearance = host.appearance
    window.contentView = host
    func shoot(_ t: Double, _ path: String, settle: Double) {
        host.rootView = StageView(scene: scene(t))
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(settle))
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 1.5), pixelsHigh: Int(size.height * 1.5),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = size
        host.cacheDisplay(in: host.bounds, to: rep)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    }
    shoot(0, "\(folder)/still.png", settle: 0.4)
    for frame in 0..<Int(seconds * fps) { shoot(Double(frame) / fps, String(format: "%@/f%04d.png", folder, frame), settle: 0.012) }
    shoot(still, "\(folder)/still.png", settle: 0.4)
}

/// The card that the other apps' READMEs show and link to.
struct Card: View {
    let name: String
    let line: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The icon file has a transparent margin of about a tenth on each side.
            Image(nsImage: NSImage(contentsOfFile: "docs/icon.png")!).resizable().frame(width: 100, height: 100).padding(-10)
            Spacer()
            Text(name).font(.system(size: 32, weight: .bold)).tracking(-0.6)
            Text(line).font(.system(size: 21)).opacity(0.7).lineSpacing(2).padding(.top, 6)
        }
        .foregroundStyle(ink).padding(28)
        .frame(width: 400, height: 280, alignment: .leading)
        .background(paper, in: .rect(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(ink.opacity(0.1), lineWidth: 1.5))
    }
}

@MainActor func renderCard(_ name: String, _ line: String) {
    let renderer = ImageRenderer(content: Card(name: name, line: line))
    renderer.scale = 2
    try! NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "docs/card.png"))
}

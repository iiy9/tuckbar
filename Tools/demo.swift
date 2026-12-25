import SwiftUI

let size = CGSize(width: 680, height: 340)
MainActor.assumeIsolated {
    renderCard("Tuckbar", "Hide menu bar icons,\nor group them behind one.")
    render(size: size, seconds: 11, still: 6.2, to: CommandLine.arguments[1]) { t in
        // Hidden icons go at 1.9 and come back for a moment. The group opens at 5.4 and closes at 8.
        let rest = 1 - ramp(t, 1.9) + ramp(t, 10.3)
        let group = 1 - ramp(t, 3.6) + ramp(t, 5.4) - ramp(t, 8) + ramp(t, 10.3)
        var scene = Scene(size: size)
        scene.icons = ["bubble.left.fill", "envelope.fill", "music.note", "cloud.fill"].map { BarIcon(symbol: $0, shown: rest) }
            + ["network", "list.clipboard", "camera"].map { BarIcon(symbol: $0, shown: group) }
            + [BarIcon(symbol: t > 5.4 && t < 8 ? "square.grid.2x2.fill" : "square.grid.2x2", shown: ramp(t, 3.4) * (1 - ramp(t, 10.3))),
               BarIcon(symbol: t > 1.9 && t < 10.3 ? "chevron.left" : "chevron.right"),
               BarIcon(symbol: "wifi"), BarIcon(symbol: "battery.75percent")]
        scene.say([(0, "Too many icons?"), (1.7, "Tuck them away."), (3.4, "Put the rest behind one."), (5.2, "There when you need them."),
                   (7.8, "Gone when you don't."), (9.6, "No permissions asked.")], at: t)
        let arrow = scene.center(of: 8), folder = scene.center(of: 7)
        let idle = CGPoint(x: 420, y: 260)
        scene.move([(0, idle), (1.7, arrow), (3, CGPoint(x: 470, y: 250)), (5.2, folder), (9, folder), (10, idle)], clicks: [1.85, 5.35, 7.95], at: t)
        return scene
    }
}

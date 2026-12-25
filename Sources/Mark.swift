import SwiftUI

/// The Tuckbar mark: a disc slipping behind a bar. Drawn on an 824 pt tile and scaled.
struct Mark: View {
    var size: CGFloat = 824
    private let ink = Color(red: 0.09, green: 0.09, blue: 0.10)
    private let paper = Color(red: 0.96, green: 0.95, blue: 0.93)

    var body: some View {
        let s = size / 824
        ZStack {
            RoundedRectangle(cornerRadius: 185 * s, style: .continuous).fill(ink)
            ZStack {
                Circle().frame(width: 340 * s).offset(x: -20 * s)
                    .mask(Rectangle().frame(width: 400 * s, height: 400 * s).offset(x: -138 * s))
                Capsule().frame(width: 64 * s, height: 460 * s).offset(x: 130 * s)
            }
            .foregroundStyle(paper).offset(x: 14 * s)
        }
        .frame(width: size, height: size)
    }
}

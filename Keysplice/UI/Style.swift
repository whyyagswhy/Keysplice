import SwiftUI

extension Color {
    init(hex: Int, opacity: Double = 1) {
        self.init(
            .sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: opacity)
    }
}

struct Finish {
    let dark: Bool
    init(_ scheme: ColorScheme) { dark = scheme == .dark }
    var shell: Color { Color(hex: dark ? 0x303134 : 0xE9E7DF) }
    var ink: Color { Color(hex: dark ? 0xF4F3EB : 0x212322) }
    var muted: Color { Color(hex: dark ? 0xB3B4B4 : 0x5C5C56) }
    var cue: Color { Color(hex: dark ? 0xCACBCA : 0x555550) }
    var key: Color { Color(hex: dark ? 0x46474A : 0xF7F6EF) }
    var side: Color { Color(hex: dark ? 0x1E1E20 : 0xAAA79D) }
    var slot: Color { Color(hex: dark ? 0x101112 : 0x41423F) }
    var screen: Color { Color(hex: 0x181A1C) }
    var edge: Color { Color.white.opacity(dark ? 0.14 : 0.86) }
    var shadow: Color { Color.black.opacity(dark ? 0.58 : 0.2) }
    private static let printInks = [0xB9330F, 0x946000, 0x1163A7, 0x487407].map { Color(hex: $0) }
    // Tiny letters need more contrast against the casing than a wide bar.
    private static let lettering = [0xAD2B0D, 0x815200, 0x0C5F9F, 0x3C6806].map { Color(hex: $0) }
    func cueInk(_ index: Int) -> Color {
        if dark { return index == 0 ? Color(hex: 0xFF8367) : Self.accents[index] }
        return Self.lettering[index]
    }
    func transient(_ index: Int) -> Color { dark ? Self.accents[index] : Self.printInks[index] }
    static let accents = [0xFF603A, 0xFFBF37, 0x6AB7FF, 0xB2DD5D].map { Color(hex: $0) }
}

struct Mark: View {
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<4) { i in
                RoundedRectangle(cornerRadius: 1.5).frame(width: 4.7, height: 17.5)
                    .offset(y: (1.5 - CGFloat(i)) * 2.8)
            }
        }
        .rotationEffect(.degrees(16))
        .frame(width: 27, height: 25)
        .accessibilityHidden(true)
    }
}

struct SmallControl: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorScheme) private var scheme
    var prominent = false
    func makeBody(configuration: Configuration) -> some View {
        let finish = Finish(scheme)
        let destructive = configuration.role == .destructive
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(destructive ? Color(hex: 0xFFA08B) : (prominent ? finish.shell : finish.ink))
            .padding(.horizontal, prominent ? 15 : 10)
            .frame(minHeight: 33)
            .background(destructive ? Color(hex: 0x422F2C) : (prominent ? finish.ink : .clear), in: Capsule())
            .overlay { if destructive { Capsule().stroke(Color(hex: 0xBB634F), lineWidth: 1) } }
            .background(finish.ink.opacity(configuration.isPressed ? 0.15 : 0), in: Capsule())
            .opacity(!enabled ? 0.43 : configuration.isPressed ? 0.72 : 1)
            .contentShape(Rectangle())
    }
}

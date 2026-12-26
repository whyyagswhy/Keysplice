import SwiftUI

struct KeyBank: View {
    let deck: Deck
    let palette: Finish

    var body: some View {
        HStack(spacing: 5) {
            ForEach(deck.areas.indices, id: \.self) { index in
                InstrumentKey(deck: deck, area: deck.areas[index], index: index, palette: palette)
            }
        }
        .padding(6)
        .background(palette.slot, in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).inset(by: 0.5).stroke(palette.shadow, lineWidth: 1))
        .shadow(color: palette.edge, radius: 0, y: 1)
    }
}

private struct InstrumentKey: View {
    let deck: Deck
    let area: Movement
    let index: Int
    let palette: Finish
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let down = deck.pressed.contains(index)
        let hover = deck.hover == index
        let name = Keys.names[index]
        let accent = Finish.accents[index]
        Button(action: { deck.strike(index) }) {
            GeometryReader { proxy in
                let capHeight = proxy.size.height - 10
                let shoulder = RoundedRectangle(cornerRadius: 10, style: .continuous)
                ZStack(alignment: .top) {
                    shoulder.fill(palette.side.gradient)
                    shoulder.strokeBorder(Color.black.opacity(0.25), lineWidth: 1)
                    VStack(spacing: 5) {
                        HStack(alignment: .center) {
                            Text(name).font(.system(size: min(39, capHeight * 0.39), weight: .semibold))
                            Spacer()
                            Capsule()
                                .fill(accent)
                                .overlay(Capsule().strokeBorder(.black.opacity(0.12), lineWidth: 0.8))
                                .frame(width: 40, height: 8)
                        }
                        Spacer(minLength: 0)
                        Trace(data: area.trace(columns: max(16, min(104, Int(proxy.size.width / 4.6)))),
                              tint: palette.ink)
                            .frame(height: min(30, capHeight * 0.32))
                    }
                    .foregroundStyle(palette.ink)
                    .padding(.horizontal, 19)
                    .padding(.vertical, min(15, capHeight * 0.12))
                    .frame(height: capHeight)
                    .background(shoulder.fill(LinearGradient(
                        colors: [palette.key, palette.key.opacity(0.91)],
                        startPoint: .top, endPoint: .bottom)))
                    .overlay(shoulder.fill(accent.opacity(down ? 0.26 : hover ? 0.105 : 0)))
                    .overlay(shoulder.strokeBorder(hover ? accent : palette.edge, lineWidth: hover ? 2 : 1))
                    .padding(.horizontal, 3)
                    .padding(.top, 1)
                    .offset(y: down && !reduced ? 7 : 0)
                    .animation(reduced ? nil : .spring(duration: down ? 0.085 : 0.17, bounce: down ? 0 : 0.25), value: down)
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .triggerOnPress(deck: deck, key: index)
        .onHover { over in
            if over { deck.hover = index } else if deck.hover == index { deck.hover = nil }
        }
        .accessibilityLabel("Play movement \(name)")
        .accessibilityValue(String(format: "%.2f seconds", Double(area.length) / Double(deck.rate)))
        .help("Play movement \(name)  (\(name))")
    }
}

struct Trace: View {
    let data: [Float]
    let tint: Color
    var body: some View {
        Canvas { context, size in
            let pitch = size.width / CGFloat(max(data.count, 1))
            let width = max(1, pitch * 0.52)
            var path = Path()
            for (i, value) in data.enumerated() {
                let height = max(width, size.height * CGFloat(value))
                let x = (CGFloat(i) + 0.5) * pitch
                path.addRoundedRect(in: CGRect(x: x - width/2, y: (size.height-height)/2, width: width, height: height),
                                    cornerSize: CGSize(width: width/2, height: width/2))
            }
            context.fill(path, with: .color(tint))
        }
        .accessibilityHidden(true)
    }
}

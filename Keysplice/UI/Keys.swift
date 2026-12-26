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
    @Environment(\.accessibilityReduceMotion) private var reducedBySystem
    private var reduced: Bool { deck.reduceMotion(reducedBySystem) }

    private var cue: String {
        let value = deck.channel == .source ? area.first : deck.take.hits.first { $0.area == index }?.frame
        guard let value else { return "No cue" }
        let ms = Int((1_000 * Double(value) / Double(deck.rate)).rounded())
        return "\(ms) ms"
    }

    private var spokenCue: String {
        let location = deck.clip.map { area.box.position(in: $0.size).capitalized + ". " } ?? ""
        let duration = String(format: "%.2f seconds. ", Double(area.length) / Double(deck.rate))
        return location + duration + (cue == "No cue" ? "Held still" : "First cue at \(cue)")
    }

    private func face(width: CGFloat, capHeight: CGFloat, down: Bool) -> some View {
        let narrow = width < 202
        let columns = max(16, min(120, Int(width / 4.6)))
        let data = area.trace(columns: columns)
        return VStack(spacing: 5) {
            HStack(alignment: .center, spacing: 10) {
                Text(Keys.names[index])
                    .font(.system(size: min(39, capHeight * 0.39), weight: .semibold))
                Spacer(minLength: 0)
                Text(cue)
                    .font(.system(size: narrow ? 11 : 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(down ? palette.ink : palette.cue)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .contentTransition(.identity)
                    .transaction { $0.animation = nil }
                Capsule()
                    .fill(Finish.accents[index])
                    .overlay(Capsule().strokeBorder(.black.opacity(0.18), lineWidth: 0.8))
                    .frame(width: narrow ? 19 : 30, height: 8)
            }
            Spacer(minLength: 0)
            Trace(
                deck: deck, area: area, index: index,
                data: data,
                palette: palette, reduced: reduced
            )
            .frame(height: min(30, capHeight * 0.32))
        }
    }

    var body: some View {
        let down = deck.pressed.contains(index)
        let hover = deck.hover == index
        let name = Keys.names[index]
        let accent = Finish.accents[index]
        Button(action: { deck.strike(index) }) {
            GeometryReader { proxy in
                let capHeight = max(30, proxy.size.height - 10)
                let shoulder = RoundedRectangle(cornerRadius: 11, style: .continuous)
                ZStack(alignment: .top) {
                    shoulder.fill(palette.side.gradient)
                    shoulder.strokeBorder(Color.black.opacity(0.25), lineWidth: 1)
                    face(width: proxy.size.width, capHeight: capHeight, down: down)
                        .foregroundStyle(palette.ink)
                        .padding(.horizontal, proxy.size.width < 202 ? 14 : 19)
                        .padding(.vertical, min(15, capHeight * 0.12))
                        .frame(height: capHeight)
                        .background(
                            shoulder.fill(
                                LinearGradient(
                                    colors: [palette.key, palette.key.opacity(0.9)],
                                    startPoint: .top, endPoint: .bottom))
                        )
                        .background(shoulder.fill(accent.opacity(down ? 0.55 : 0)))
                        .overlay(shoulder.fill(accent.opacity(down ? 0.15 : hover ? 0.085 : 0)))
                        .overlay(
                            shoulder.strokeBorder(
                                down || hover ? accent : palette.edge, lineWidth: down || hover ? 2 : 1)
                        )
                        .padding(.horizontal, 3)
                        .padding(.top, 1)
                        .offset(y: down && !reduced ? 7 : 0)
                        .animation(reduced || down ? nil : .spring(duration: 0.18, bounce: 0.24), value: down)
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .triggerOnPress(deck: deck, key: index)
        .onHover { over in
            if over && deck.window?.isKeyWindow == true {
                deck.hover = index
            } else if deck.hover == index {
                deck.hover = nil
            }
        }
        .accessibilityLabel("Play movement \(name)")
        .accessibilityValue(spokenCue)
        .help(
            "Play movement \(name)  (\(name))\n\(cue == "No cue" ? "Held still in this take" : "First cue at " + cue)")
    }
}

/// The ink follows the actual local time of each movement. The trace is the measured
/// change in the region, never an audio track. It rewinds immediately on a retrigger.
private struct Trace: View {
    let deck: Deck
    let area: Movement
    let index: Int
    let data: [Float]
    let palette: Finish
    let reduced: Bool

    var body: some View {
        let age = deck.age(of: index, movement: area)
        let active = (0..<area.length).contains(age)
        let amount = min(1, max(0, Double(age + 1) / Double(area.length)))
        let ink = palette.transient(index)
        Canvas { context, size in
            let pitch = size.width / CGFloat(max(data.count, 1))
            let width = max(1, pitch * 0.52)
            let until = reduced ? (active ? 1.0 : 0.0) : amount
            var plain = Path()
            var struck = Path()
            for (i, value) in data.enumerated() {
                let height = max(width, size.height * CGFloat(value))
                let x = (CGFloat(i) + 0.5) * pitch
                let stick = CGRect(x: x - width / 2, y: (size.height - height) / 2, width: width, height: height)
                let corners = CGSize(width: width / 2, height: width / 2)
                if x < size.width * until {
                    struck.addRoundedRect(in: stick, cornerSize: corners)
                } else {
                    plain.addRoundedRect(in: stick, cornerSize: corners)
                }
            }
            context.fill(plain, with: .color(palette.ink))
            context.fill(struck, with: .color(ink))
            if active && !reduced {
                let x = min(size.width - 1, size.width * amount)
                let tick = CGRect(x: x - 1.6, y: -2, width: 3.2, height: size.height + 4)
                context.fill(Path(roundedRect: tick, cornerRadius: 1.6), with: .color(ink))
            }
        }
        .accessibilityHidden(true)
    }
}

struct GuideTag: View {
    let deck: Deck
    let key: Int
    let area: Movement

    var body: some View {
        let active = deck.pressed.contains(key) || (0..<area.length).contains(deck.age(of: key, movement: area))
        let tint = Finish.accents[key]
        Text(Keys.names[key])
            .font(.system(size: 15, weight: .bold, design: .monospaced))
            .foregroundStyle(active ? Color.black : (key == 0 ? Color(hex: 0xFF8367) : tint))
            .frame(width: 30, height: 24)
            .background(active ? tint : Color(hex: 0x151719), in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(tint.opacity(active ? 1 : 0.76)))
            .shadow(color: Color.black.opacity(0.18), radius: 1.5, y: 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

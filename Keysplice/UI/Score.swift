import SwiftUI

/// The lanes are a time ruler, with one row per area. The trackpad can scrub
/// across all movements without hitting any of the performance keys.
struct Score: View {
    let deck: Deck
    let palette: Finish
    @FocusState private var focused: Bool

    private var segments: [(Int, Int, Int)] {
        if deck.editor != nil {
            return deck.draftMovements.enumerated().compactMap { key, region in
                region.map { (key, $0.first, $0.last + 1) }
            }
        }
        if deck.channel == .source {
            return deck.areas.enumerated().map { ($0.offset, $0.element.first, $0.element.last + 1) }
        }
        return deck.take.hits.map { hit in
            let end = min(
                hit.frame + deck.areas[hit.area].length,
                deck.take.hits.first { $0.area == hit.area && $0.frame > hit.frame }?.frame ?? Int.max)
            return (hit.area, hit.frame, end)
        }
    }

    var body: some View {
        if let clip = deck.clip {
            HStack(spacing: 21) {
                ScoreLegend(deck: deck, clip: clip, palette: palette)
                let total = max(1, deck.total)
                let scale = RulerScale(frames: total)
                let frame = deck.head.frame
                let bars = segments
                let rowCount = deck.editor?.boxes.count ?? deck.areas.count
                GeometryReader { proxy in
                    Canvas { ctx, size in
                        let width = max(1, size.width - 8)
                        let guide = palette.ink.opacity(palette.dark ? 0.18 : 0.13)
                        let lane = max(1, min(6.0, (size.height - 12) / CGFloat(max(1, rowCount))))
                        let top = (size.height - lane * CGFloat(rowCount)) / 2
                        for row in 0..<rowCount {
                            let y = top + lane * (CGFloat(row) + 0.5)
                            ctx.fill(Path(CGRect(x: 4, y: round(y), width: width, height: 1)), with: .color(guide))
                        }
                        for i in 0...20 {
                            let x = CGFloat(i) * width / 20 + 4
                            ctx.fill(
                                Path(CGRect(x: x, y: 0, width: 1, height: i % 5 == 0 ? 5 : 2)),
                                with: .color(palette.muted.opacity(0.55)))
                        }
                        for (k, start, end) in bars {
                            let x = 4 + width * scale.boundary(start)
                            let endX = 4 + width * scale.boundary(end)
                            let y = top + lane * CGFloat(k) + 1
                            let rect = CGRect(
                                x: x, y: y, width: max(1.0, endX - x), height: lane - 1.5)
                            ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(palette.transient(k)))
                            ctx.stroke(
                                Path(roundedRect: rect, cornerRadius: 1.5), with: .color(.black.opacity(0.15)),
                                lineWidth: 0.5)
                            ctx.fill(Path(CGRect(x: x, y: y, width: 1, height: rect.height)), with: .color(palette.ink))
                        }
                        let x = 4 + width * scale.center(frame)
                        var needle = Path()
                        needle.move(to: CGPoint(x: x - 4, y: 0))
                        needle.addLine(to: CGPoint(x: x + 4, y: 0))
                        needle.addLine(to: CGPoint(x: x, y: 5))
                        needle.closeSubpath()
                        needle.addRect(CGRect(x: x - 0.75, y: 3, width: 1.5, height: size.height - 3))
                        ctx.fill(needle, with: .color(palette.ink))
                    }
                    .contentShape(Rectangle())
                    .overlay {
                        if deck.activity != .live {
                            PointerSurface(cursor: .resizeLeftRight) { value in
                                let frac = max(0, min(1, (value.location.x - 4) / max(1, proxy.size.width - 8)))
                                deck.seek(scale.frame(at: frac))
                            }
                        }
                    }
                }
                .frame(height: 36)
                .focusable((deck.ready || deck.editor != nil) && deck.activity != .live)
                .focused($focused)
                .overlay(RoundedRectangle(cornerRadius: 5).inset(by: -2).stroke(focused ? Color.accentColor : .clear))
                .accessibilityRepresentation {
                    Slider(
                        value: Binding(get: { Double(frame) }, set: { deck.seek(Int($0)) }),
                        in: 0...Double(max(1, total - 1)), step: 1
                    ) {
                        Text(deck.channel == .source ? "Original playhead" : "Take playhead")
                    }
                    .accessibilityValue("Frame \(frame). Last frame \(total-1).")
                    .disabled(deck.activity == .live)
                }
                .help(scrubHelp)
                Readout(deck: deck, palette: palette, frame: frame, total: total)
            }
            .disabled(!deck.ready && deck.editor == nil)
            .padding(.horizontal, 8)
        }
    }
}

extension Score {
    fileprivate var scrubHelp: String {
        if deck.editor != nil { return "Drag to see the original. Use the arrow keys to move the selected box." }
        if deck.activity == .live { return "Finish recording before you drag the playhead." }
        return "Drag to scrub. Use ← or → for one frame, or ⌥← and ⌥→ to jump between cues."
    }
}

/// Keep the readout still when the number of digits or simultaneous cues changes.
/// Only name a cue when the user stops on it. A one-frame flash is hard to read.
private struct Readout: View {
    let deck: Deck
    let palette: Finish
    let frame: Int
    let total: Int

    private var starts: [Hit] {
        guard deck.activity == .idle, deck.editor == nil else { return [] }
        return deck.cues.filter { $0.frame == frame }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                Text(timeLabel(frame, rate: deck.rate))
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                Text("/  " + timeLabel(total, rate: deck.rate))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(palette.muted)
            }
            HStack(spacing: 6) {
                Text("FRAME " + String(frame)).foregroundStyle(palette.muted)
                Spacer(minLength: 5)
                let hits = starts
                if !hits.isEmpty {
                    Text("CUE").foregroundStyle(palette.muted)
                    ForEach(hits, id: \.area) { hit in
                        Text(Keys.names[hit.area]).fontWeight(.bold).foregroundStyle(palette.cueInk(hit.area))
                    }
                }
            }
            .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
        .fixedSize()
        .help("The first frame is 0, just like on the timing sheet.")
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel("Elapsed and total time")
        .accessibilityValue(spokenTime)
    }

    private var spokenTime: String {
        let names = starts.map { Keys.names[$0.area] }.joined(separator: ", ")
        let timing = timeLabel(frame, rate: deck.rate) + " of " + timeLabel(total, rate: deck.rate)
        return timing + ". Frame \(frame)." + (names.isEmpty ? "" : " Cue " + names)
    }
}

private struct ScoreLegend: View {
    let deck: Deck
    let clip: Clip
    let palette: Finish

    var body: some View {
        let scaled = clip.original != clip.size
        VStack(alignment: .leading, spacing: 3) {
            let name = deck.channelLabel.uppercased()
            if deck.permits(.compare) {
                Button {
                    deck.compare()
                } label: {
                    HStack(spacing: 6) {
                        Text(name).tracking(0.8)
                        Image(systemName: "arrow.left.arrow.right")
                    }
                    .frame(minWidth: 96, minHeight: 28, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .padding(.vertical, -5)
                .buttonStyle(.plain)
                .accessibilityLabel("Compare at current time")
                .accessibilityValue(deck.channelLabel)
                .help("See the other version at this point in the clip  (B)")
            } else {
                Text(name).tracking(0.8)
                    .frame(minHeight: 18, alignment: .leading)
            }
            Text((scaled ? "Scaled  " : "") + clip.size.label + "  /  \(clip.rate) FPS")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.muted)
                .help("The original is \(clip.original.label) pixels. Preview and export use \(clip.size.label) pixels.")
        }
        .font(.system(size: 12, weight: .bold))
        .lineLimit(1)
        .fixedSize()
    }
}

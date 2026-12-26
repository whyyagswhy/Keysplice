import SwiftUI

struct Console: View {
    let deck: Deck
    @Environment(\.colorScheme) private var scheme

    var palette: Finish { Finish(scheme) }

    var body: some View {
        GeometryReader { proxy in
            let edge = min(32, max(18, proxy.size.width * 0.024))
            let keys = min(164, max(107, proxy.size.height * 0.194))
            VStack(spacing: 0) {
                HStack(spacing: 11) {
                    Mark()
                    Text("Keysplice")
                        .font(.system(size: 21, weight: .bold)).tracking(-0.6)
                    Spacer()
                    if let clip = deck.clip {
                        Text(clip.name).lineLimit(1).truncationMode(.middle)
                            .font(.system(size: 14, weight: .semibold))
                        if clip.url.deletingLastPathComponent().path == Bundle.main.resourceURL?.path {
                            Text("DEMO").font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(palette.ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 4))
                        }
                    }
                }
                .padding(.leading, 76)
                .frame(height: 65)

                ZStack {
                    if deck.loading {
                        VStack(spacing: 16) {
                            ProgressView().controlSize(.small)
                            Text("Separating movements…").font(.title3.weight(.medium))
                            Button("Cancel") { deck.cancelOpen() }
                        }.foregroundStyle(.white)
                    } else if let error = deck.problem {
                        VStack(spacing: 14) {
                            Text("Couldn’t open the clip").font(.title2.weight(.semibold))
                            Text(error).foregroundStyle(.white.opacity(0.8))
                            Button("Dismiss") { deck.problem = nil }
                        }.foregroundStyle(.white)
                    } else if let clip = deck.clip {
                        Screen(deck: deck, clip: clip)
                    } else {
                        Button("Play the example") { deck.openDemo() }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.screen)
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .padding(4)
                .background(Color(hex: 0x101011), in: RoundedRectangle(cornerRadius: 17))
                .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(.black.opacity(0.52)))
                .shadow(color: palette.edge, radius: 0, y: 1)

                HStack(spacing: 8) {
                    Circle().fill(deck.activity == .live ? Color.red : Finish.accents[0]).frame(width: 11, height: 11)
                    Text(status)
                        .font(.system(size: proxy.size.width < 900 ? 17 : 20, weight: .semibold)).tracking(-0.35)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    Button { deck.play(.source) } label: {
                        Label("Original", systemImage: deck.activity == .original ? "stop.fill" : "play.fill")
                    }.help("Play original  (O)")
                    Button { deck.space() } label: {
                        Label(deck.activity == .live ? "Finish" : "Take",
                              systemImage: [.live, .replay].contains(deck.activity) ? "stop.fill" : "play.fill")
                    }.disabled(!deck.hasTake).help("Play or stop take  (Space)")
                    Button { deck.reset() } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                    }.disabled(!deck.hasTake).help("Clear take  (R)")
                }
                .buttonStyle(SmallControl())
                .disabled(!deck.ready)
                .padding(.leading, 9)
                .frame(height: min(74, max(58, proxy.size.height * 0.097)))

                KeyBank(deck: deck, palette: palette)
                    .disabled(!deck.ready)
                    .frame(height: keys)

                Counter(deck: deck, palette: palette)
                    .frame(height: 66)
            }
            .padding(.horizontal, edge)
            .foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(palette.shell)
        .ignoresSafeArea()
    }

    var status: String {
        if deck.loading { return "Reading clip" }
        if deck.clip == nil { return "Your stage is empty" }
        switch deck.activity {
        case .live: return "Recording your taps"
        case .original: return "Playing the original"
        case .replay: return "Playing your take"
        case .idle: return deck.hasTake ? "Tap to start a new take" : "Tap the keys in any order"
        }
    }
}

private struct Counter: View {
    let deck: Deck
    let palette: Finish
    var body: some View {
        HStack(spacing: 18) {
            if let clip = deck.clip {
                Text("\(clip.size.label)  /  \(clip.rate) FPS")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(palette.muted)
                Spacer()
                ForEach(Array(deck.take.hits.suffix(8).enumerated()), id: \.offset) { _, hit in
                    Text(Keys.names[hit.area]).font(.system(.body, design: .monospaced, weight: .bold))
                }
                Text(timeLabel(deck.head.frame, rate: deck.rate))
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                    .accessibilityLabel("Position")
                    .accessibilityValue(timeLabel(deck.head.frame, rate: deck.rate))
            }
        }.padding(.horizontal, 8)
    }
}

private struct Screen: View {
    let deck: Deck
    let clip: Clip

    private func guideBase(_ key: Int, canvas: CGRect) -> CGFloat {
        let target = deck.areas[key].box
        let row = deck.areas.filter { abs($0.box.midY - target.midY) < max(1, clip.size.height / 10) }
        return row.map { $0.box.displayed(in: canvas, canvas: clip.size).maxY }.max() ?? canvas.maxY
    }

    var body: some View {
        GeometryReader { proxy in
            let canvas = clip.size.fit(in: CGRect(origin: .zero, size: proxy.size))
            ZStack(alignment: .topLeading) {
                Stage(deck: deck, clip: clip)
                ForEach(deck.areas.indices, id: \.self) { key in
                    let rect = deck.areas[key].box.displayed(in: canvas, canvas: clip.size)
                    let active = deck.pressed.contains(key)
                    let hover = deck.hover == key
                    let tint = Finish.accents[key]
                    Button { deck.strike(key) } label: {
                        RoundedRectangle(cornerRadius: 7).strokeBorder(tint.opacity(hover ? 0.78 : 0), lineWidth: 1.5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .positioned(in: rect)
                    .accessibilityHidden(true)
                    .onHover { over in
                        if over { deck.hover = key } else if deck.hover == key { deck.hover = nil }
                    }
                    if deck.showGuides {
                        Text(Keys.names[key])
                            .font(.system(size: 14, weight: .semibold, design: .monospaced))
                            .foregroundStyle(active ? Color.black : tint)
                            .frame(width: 28, height: 23)
                            .background(active ? tint : Color(hex: 0x181A1C), in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(tint.opacity(0.38)))
                            .position(x: min(max(16, rect.midX), proxy.size.width-16),
                                      y: min(guideBase(key, canvas: canvas) + 19, proxy.size.height-16))
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }
}

private extension View {
    func positioned(in rect: CGRect) -> some View {
        frame(width: rect.width, height: rect.height).position(x: rect.midX, y: rect.midY)
    }
}

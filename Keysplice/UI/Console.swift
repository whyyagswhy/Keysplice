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
                Header(deck: deck, palette: palette, compact: proxy.size.width < 815)
                ZStack {
                    if let clip = deck.clip, deck.editor != nil {
                        AreaEditor(deck: deck, clip: clip)
                    } else if let clip = deck.clip, deck.ready {
                        Screen(deck: deck, clip: clip)
                    } else {
                        Panel(deck: deck)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.screen)
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .padding(4)
                .background(Color(hex: 0x101011), in: RoundedRectangle(cornerRadius: 17))
                .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(.black.opacity(0.52)))
                .shadow(color: palette.edge, radius: 0, y: 1)

                if let draft = deck.editor {
                    AreaControls(deck: deck, palette: palette, draft: draft)
                } else if deck.ready && !deck.areas.isEmpty {
                HStack(spacing: 8) {
                    Circle().fill(deck.activity == .live ? Color.red : Finish.accents[0]).frame(width: 11, height: 11)
                    Text(status)
                        .font(.system(size: proxy.size.width < 900 ? 17 : 20, weight: .semibold)).tracking(-0.35)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    if proxy.size.width >= 940, deck.activity == .idle && deck.banner == nil {
                        Text(deck.hasTake ? "Tap a key for a new take" : "Or drop a screen recording")
                            .font(.system(size: 14))
                            .foregroundStyle(palette.muted)
                            .padding(.leading, 8)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    Button { deck.play(.source) } label: {
                        Label("Original", systemImage: deck.activity == .original ? "stop.fill" : "play.fill")
                    }.help("Play original  (O)")
                    Button {
                        if deck.activity == .live { deck.stop() } else { deck.play(.take) }
                    } label: {
                        Label(deck.activity == .live ? "Finish" : "Take",
                              systemImage: [.live, .replay].contains(deck.activity) ? "stop.fill" : "play.fill")
                    }.disabled(!deck.hasTake).help(deck.activity == .live ? "Finish take  (Space)" : "Play or stop take  (Space)")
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

                } else if deck.ready {
                    HStack(spacing: 18) {
                        Text("No distinct motion found").font(.headline)
                        Spacer()
                        Button("Draw Areas") { deck.beginEditing() }
                        Button("Open Another Clip…") { deck.chooseClip() }
                    }.buttonStyle(SmallControl()).frame(height: 70)
                }
                if deck.ready || deck.editor != nil {
                    Score(deck: deck, palette: palette).frame(height: 67)
                } else {
                    Spacer().frame(height: edge)
                }
            }
            .padding(.horizontal, edge)
            .foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 730, minHeight: 526)
        .background(palette.shell)
        .overlay {
            if deck.draggedOver {
                RoundedRectangle(cornerRadius: 13)
                    .fill(.black.opacity(0.78))
                    .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Finish.accents[1], style: StrokeStyle(lineWidth: 3, dash: [8,6])))
                    .overlay(Label("Drop one short recording", systemImage: "film")
                        .font(.title2.weight(.semibold)).foregroundStyle(.white))
                    .padding(12)
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }

    var status: String {
        if let banner = deck.banner { return banner }
        if deck.loading { return "Reading clip" }
        if deck.clip == nil { return "Your stage is empty" }
        switch deck.activity {
        case .live: return "Recording your taps"
        case .original: return "Playing the original"
        case .replay: return "Playing your take"
        case .idle: return deck.hasTake ? "Space to replay your take" : "Tap the keys in any order"
        }
    }
}

private struct Screen: View {
    let deck: Deck
    let clip: Clip

    private func guideBase(_ key: Int, canvas: CGRect) -> CGFloat {
        let target = deck.areas[key].box
        let row = deck.areas.filter {
            max($0.box.y, target.y) < min($0.box.bottom, target.bottom)
        }
        return row.map { $0.box.displayed(in: canvas, canvas: clip.size).maxY }.max() ?? canvas.maxY
    }

    var body: some View {
        GeometryReader { proxy in
            let canvas = clip.size.fit(in: CGRect(origin: .zero, size: proxy.size))
            ZStack(alignment: .topLeading) {
                Stage(deck: deck, clip: clip)
                ForEach(deck.areas.indices, id: \.self) { key in
                    let rect = deck.areas[key].box.displayed(in: canvas, canvas: clip.size)
                    let hover = deck.hover == key
                    let tint = Finish.accents[key]
                    Button { deck.strike(key) } label: {
                        RoundedRectangle(cornerRadius: 7).strokeBorder(tint.opacity(hover ? 0.78 : 0), lineWidth: 1.5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .triggerOnPress(deck: deck, key: key)
                    .positioned(in: rect)
                    .accessibilityHidden(true)
                    .onHover { over in
                        if over && deck.window?.isKeyWindow == true { deck.hover = key } else if deck.hover == key { deck.hover = nil }
                    }
                    if deck.showGuides {
                        GuideTag(deck: deck, key: key, area: deck.areas[key])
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

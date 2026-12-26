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
                Header(deck: deck, palette: palette, width: proxy.size.width)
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
                        Image(systemName: signal)
                            .font(.system(size: deck.activity == .live ? 12 : 16, weight: .semibold))
                            .foregroundStyle(deck.activity == .live ? palette.transient(0) : palette.muted)
                            .frame(width: 23)
                            .accessibilityHidden(true)
                        Text(status)
                            .font(.system(size: proxy.size.width < 900 ? 17 : 20, weight: .semibold)).tracking(-0.35)
                            .lineLimit(1).minimumScaleFactor(0.8)
                        if proxy.size.width >= 940 || deck.comparison != nil || deck.activity == .live,
                            deck.banner == nil, let hint
                        {
                            Text(hint)
                                .font(.system(size: 14))
                                .foregroundStyle(palette.muted)
                                .padding(.leading, 8)
                                .lineLimit(1)
                                .minimumScaleFactor(0.9)
                        }
                        Spacer(minLength: 2)
                        Button {
                            deck.play(.source)
                        } label: {
                            Label("Original", systemImage: deck.activity == .original ? "stop.fill" : "play.fill")
                        }
                        .accessibilityValue(
                            deck.activity == .original ? "Playing. Press to stop." : "Play from the start."
                        )
                        .help(deck.activity == .original ? "Stop original  (O)" : "Play original  (O)")
                        Button {
                            if deck.activity == .live { deck.stop() } else { deck.play(.take) }
                        } label: {
                            Label(
                                deck.activity == .live ? "Finish" : "Take",
                                systemImage: [.live, .replay].contains(deck.activity) ? "stop.fill" : "play.fill")
                        }
                        .accessibilityValue(takeAction)
                        .disabled(!deck.hasTake).help(
                            deck.activity == .live
                                ? "Finish take  (Space)"
                                : deck.activity == .replay ? "Stop take  (Space)" : "Play take  (Space)")
                        Button {
                            deck.reset()
                        } label: {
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
                        VStack(alignment: .leading, spacing: 3) {
                            Text("No distinct motion found").font(.headline)
                            Text("Draw around a change or try a steadier clip.")
                                .font(.system(size: 13)).foregroundStyle(palette.muted)
                        }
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
                RoundedRectangle(cornerRadius: 14)
                    .fill(palette.screen)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14).strokeBorder(
                            Finish.accents[1], style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                    )
                    .overlay {
                        VStack(spacing: 12) {
                            Image(systemName: "film").font(.system(size: 34)).foregroundStyle(Finish.accents[1])
                            Text("Drop a screen recording").font(.system(size: 24, weight: .semibold))
                            Text("One MOV, MP4 or M4V  ·  Up to 8 seconds")
                                .font(.system(size: 15)).foregroundStyle(.white.opacity(0.85))
                        }
                        .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 64)
                    .padding(.bottom, 20)
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }

    private var takeAction: String {
        switch deck.activity {
        case .live: "Finish recording your taps."
        case .replay: "Playing. Press to stop."
        default: deck.hasTake ? "Play from the start." : "No take yet."
        }
    }

    private var signal: String {
        if deck.banner != nil { return deck.notice.rawValue }
        if deck.comparison != nil { return "arrow.left.arrow.right" }
        switch deck.activity {
        case .live: return "circle.fill"
        case .original, .replay: return "play.fill"
        case .idle: return deck.hasTake ? "play.circle" : "keyboard"
        }
    }

    private var hint: String? {
        if let point = deck.comparison {
            return deck.showingEnd
                ? "B to return to " + timeLabel(point.requested, rate: deck.rate)
                : (deck.channel == .source ? "B to see your take" : "B to see the original")
        }
        switch deck.activity {
        case .idle: return deck.hasTake ? "B to compare this frame" : "Or drop a screen recording up to 8s"
        case .live: return "Space to finish"
        case .original, .replay: return deck.hasTake ? "B to compare this frame" : nil
        }
    }

    var status: String {
        if let banner = deck.banner { return banner }
        if deck.comparison != nil {
            if deck.showingEnd { return "End of " + deck.channelLabel.lowercased() }
            return deck.channel == .source ? "Original frame" : "Your take"
        }
        switch deck.activity {
        case .live: return "Recording your taps"
        case .original: return "Playing the original"
        case .replay: return "Playing your take"
        case .idle:
            if deck.hasTake { return "Space to replay your take" }
            return deck.areas.count == 1 ? "Tap A to play this movement" : "Tap a key to play one movement"
        }
    }
}

private struct Screen: View {
    let deck: Deck
    let clip: Clip

    var body: some View {
        GeometryReader { proxy in
            let canvas = clip.size.fit(in: CGRect(origin: .zero, size: proxy.size))
            let boxes = deck.areas.map { $0.box.displayed(in: canvas, canvas: clip.size) }
            let tags = GuidePlacement.centers(boxes, in: proxy.size, image: canvas)
            ZStack(alignment: .topLeading) {
                Stage(deck: deck, clip: clip)
                ForEach(deck.areas.indices, id: \.self) { key in
                    let rect = boxes[key]
                    let hover = deck.showGuides && deck.hover == key
                    let tint = Finish.accents[key]
                    Button {
                        deck.strike(key)
                    } label: {
                        RoundedRectangle(cornerRadius: 7).strokeBorder(tint.opacity(hover ? 0.78 : 0), lineWidth: 1.5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .triggerOnPress(deck: deck, key: key)
                    .positioned(in: rect)
                    .accessibilityHidden(true)
                    if deck.showGuides {
                        GuideTag(deck: deck, key: key, area: deck.areas[key])
                            .frame(width: 34, height: 28)
                            .contentShape(Rectangle())
                            .triggerOnPress(deck: deck, key: key)
                            .position(tags[key])
                            .zIndex(2)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isImage)
        .accessibilityLabel("Screen recording")
        .accessibilityValue(
            "\(clip.name), \(deck.channelLabel). \(deck.areas.count) playable \(deck.areas.count == 1 ? "area" : "areas")."
        )
    }
}

extension View {
    fileprivate func positioned(in rect: CGRect) -> some View {
        frame(width: rect.width, height: rect.height).position(x: rect.midX, y: rect.midY)
    }
}

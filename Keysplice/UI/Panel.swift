import SwiftUI

struct Panel: View {
    let deck: Deck

    var body: some View {
        VStack(spacing: 15) {
            if deck.loading || deck.exporting {
                Mark().scaleEffect(1.25).padding(.bottom, 4)
                Text(deck.loading ? "Separating movements" : "Rendering your take")
                    .font(.system(size: 23, weight: .semibold))
                ProgressView(value: max(0, min(1, deck.loading ? deck.progress : deck.exportProgress)))
                    .tint(Color(hex: 0xff673c)).frame(width: 250)
                    .accessibilityLabel(deck.loading ? "Separating movements" : "Rendering silent video")
                Button("Cancel") { if deck.loading { deck.cancelOpen() } else { deck.cancelExport() } }
            } else if let error = deck.problem {
                Image(systemName: "film.stack").font(.system(size: 30))
                Text(deck.problemTitle).font(.system(size: 24, weight: .semibold))
                if let filename = deck.failedFilename {
                    Text(verbatim: filename)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.9))
                        .truncationMode(.middle)
                        .lineLimit(1)
                        .frame(maxWidth: 445)
                }
                Text(error).foregroundStyle(.white.opacity(0.82))
                Button("Dismiss") { deck.problem = nil }
            } else if let request = deck.pending {
                Image(systemName: "rectangle.stack.badge.minus").font(.system(size: 29))
                Text("Discard this take?").font(.system(size: 24, weight: .semibold))
                Text("The current timing hasn’t been exported. Your original clip will stay untouched.")
                    .foregroundStyle(.white.opacity(0.82))
                HStack(spacing: 15) {
                    Button("Keep Take") { deck.pending = nil }
                        .help("Keep this take and cancel  (Return or Esc)")
                    Button("Discard Take", role: .destructive) { deck.fulfill(request) }
                        .help("Discard this take  (⌘D)")
                }
            } else if deck.showGuide {
                Guide(deck: deck)
            } else if deck.clip == nil {
                HStack(spacing: 5) {
                    ForEach(Keys.names.indices, id: \.self) { i in
                        Text(Keys.names[i])
                            .font(.system(size: 19, weight: .semibold, design: .monospaced))
                            .frame(width: 46, height: 48)
                            .background(Finish.accents[i], in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(.black)
                            .rotationEffect(.degrees(Double(i) * 6 - 9))
                            .offset(y: CGFloat(abs(Double(i) - 1.5)) * 4)
                    }
                }.padding(.bottom, 8)
                Text("Play a screen recording by hand")
                    .font(.system(size: 27, weight: .bold)).tracking(-0.55)
                Text(
                    "Drop a MOV, MP4 or M4V up to 8 seconds long. Choose a steady view with space between the moving parts."
                )
                .foregroundStyle(.white.opacity(0.8))
                HStack(spacing: 14) {
                    Button("Open Clip…") { deck.chooseClip() }
                    Button("Try the Demo") { deck.openDemo() }
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 560)
        .foregroundStyle(.white)
        .font(.system(size: 15))
        .buttonStyle(SmallControl(prominent: true))
        .environment(\.colorScheme, .dark)
        .padding()
    }
}

private struct Guide: View {
    let deck: Deck
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Play the timing yourself").font(.system(size: 22, weight: .semibold))
            Text("Drop a short, steady recording. Each key plays one area. Everything else holds still.")
                .foregroundStyle(.white.opacity(0.86))
            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 5) {
                row("A  S  D  F", "Tap in any order. Repeating a key restarts it.")
                row("Space", "Finish a take or play it back. Esc cancels a live take.")
                row("B", "Compare original and take at the same time.")
                row("O   ←   →", "Play the original or step through frames.")
                row("⌥←   ⌥→", "Jump to the previous or next cue.")
                row("G", "Hide or show the letters over the movie.")
                row("⌘1  ⌘2", "Try the kinetic objects or the file copy demo.")
                row("⌘R", "Draw up to four separate areas.")
                row("⌘Z", "Get your previous take back.")
                row("⌘C   ⌘E", "Copy timing details or export a silent MP4.")
            }
            Button("Got It") { deck.showGuide = false }.frame(maxWidth: .infinity)
        }
        .font(.system(size: 14))
        .multilineTextAlignment(.leading)
        .padding(.vertical, 12)
    }
    private func row(_ key: String, _ text: String) -> some View {
        GridRow {
            Text(key).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(Color(hex: 0xFFC561))
            Text(text)
        }
    }
}

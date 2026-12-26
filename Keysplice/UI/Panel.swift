import SwiftUI

struct Panel: View {
    let deck: Deck

    var body: some View {
        VStack(spacing: 15) {
            if deck.loading || deck.exporting {
                Mark().scaleEffect(1.25).padding(.bottom, 4)
                Text(deck.loading ? "Finding moving parts" : "Exporting your take")
                    .font(.system(size: 23, weight: .semibold))
                ProgressView(value: max(0, min(1, deck.loading ? deck.progress : deck.exportProgress)))
                    .tint(Color(hex: 0xff673c)).frame(width: 250)
                    .accessibilityLabel(deck.loading ? "Finding moving parts" : "Exporting a silent MP4")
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
                Text("You haven't exported this take. Your original clip won't change.")
                    .foregroundStyle(.white.opacity(0.82))
                HStack(spacing: 15) {
                    Button("Keep Take") { deck.pending = nil }
                        .help("Go back to this take  (Return or Esc)")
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
                Text("Play a screen recording")
                    .font(.system(size: 27, weight: .bold)).tracking(-0.55)
                Text(
                    "Drop a MOV, MP4 or M4V here. Pick a steady clip up to 8 seconds long with space between the moving parts."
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

    private var firstStep: String {
        guard let clip = deck.clip else { return "Press ⌘1 to try the Kinetic demo or ⌘O to open your own clip." }
        if deck.hasTake {
            return "Use the arrows to pick a frame. Press B to compare both versions."
        }
        guard !deck.areas.isEmpty else { return "Press ⌘R to draw a box, or ⌘O to open a clip with more motion." }
        // A custom layout can give the demo keys completely different jobs.
        if clip.url.deletingLastPathComponent().path == Bundle.main.resourceURL?.path,
            deck.areas == clip.suggestions {
            if clip.name == "Kinetic", deck.areas.count == 4 {
                return "Tap D to twist the plates. Try A and F together for the fan and gear."
            }
            if clip.name == "Delivery", deck.areas.count == 3 {
                return "Tap D. When the checkmark appears, tap S to start the progress bar."
            }
        }
        if deck.areas.count == 1 { return "Tap A to play this area. Press Space to finish your take." }
        return "Each key plays one part of the clip. Press two together to start both at once."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("How to play").font(.system(size: 22, weight: .semibold))
            Text(firstStep)
                .foregroundStyle(.white.opacity(0.86))
            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 5) {
                if deck.areas.isEmpty {
                    row(Keys.names.joined(separator: "  "), "Each box gets a key, starting with A.")
                } else {
                    row(Keys.names.prefix(deck.areas.count).joined(separator: "  "), "Tap a key again to restart just that part.")
                }
                row("Space", "Play, stop or finish a take. Esc cancels a recording.")
                row("B", "Switch between your take and the original at this frame.")
                row("O   ←   →", "O plays the original. Arrows step one frame at a time.")
                row("⌥←   ⌥→", "Jump to the previous or next cue.")
                row("G", "Show or hide the letters on the clip.")
                row("⌘1  ⌘2", "Open Kinetic or File Copy.")
                row("⌘R", "Draw or adjust up to four areas.")
                row("⌘Z", "Undo the last take or area change.")
                row("⌘C   ⌘E", "Copy the timing sheet or export a silent MP4.")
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

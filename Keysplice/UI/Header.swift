import SwiftUI

struct Header: View {
    let deck: Deck
    let palette: Finish
    let width: CGFloat
    private var compact: Bool { width < 940 }

    var body: some View {
        HStack(spacing: 10) {
            if width >= 790 { Mark() }
            Text("Keysplice")
                .font(.system(size: 21, weight: .bold)).tracking(-0.6).fixedSize()
            if let clip = deck.clip {
                Divider().frame(height: 19).padding(.horizontal, 5)
                if clip.url.deletingLastPathComponent().path == Bundle.main.resourceURL?.path {
                    if width >= 1010 {
                        Text("DEMOS").tracking(0.7)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.muted).fixedSize()
                    }
                    DemoSwitch(deck: deck, palette: palette, kinetic: clip.name == "Kinetic")
                } else {
                    Text(clip.name).lineLimit(1).truncationMode(.middle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(palette.muted)
                        .help(clip.url.lastPathComponent)
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 3) {
                Button {
                    deck.chooseClip()
                } label: {
                    Label(compact ? "Open" : "Open Clip", systemImage: "folder")
                }
                .accessibilityLabel("Open Clip")
                .help("Open a screen recording  (⌘O)")
                Button {
                    deck.beginEditing()
                } label: {
                    Label("Areas", systemImage: "viewfinder")
                }
                .help("Adjust playable areas  (⌘R)")
                .disabled(!deck.ready)
                Button {
                    deck.copyTiming()
                } label: {
                    if compact {
                        Image(systemName: "doc.on.doc")
                    } else {
                        Label("Copy Timing", systemImage: "doc.on.doc")
                    }
                }
                .accessibilityLabel("Copy timing sheet")
                .help("Copy area bounds, start times and changes  (⌘C)")
                .disabled(!deck.hasTake)
                Divider().frame(height: 19).padding(.horizontal, 6)
                Button {
                    deck.exportPanel()
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(SmallControl(prominent: true))
                .help("Export a silent movie  (⌘E)")
                .disabled(!deck.hasTake)
            }
            .fixedSize()
            .buttonStyle(SmallControl())
            .disabled(!deck.available)
        }
        .padding(.leading, deck.fullScreen ? 5 : 75)
        .frame(height: 64)
    }
}

/// Only appears for a bundled study. The inactive side goes through the
/// same take protection as opening the other study from the File menu.
private struct DemoSwitch: View {
    let deck: Deck
    let palette: Finish
    let kinetic: Bool

    var body: some View {
        HStack(spacing: 1) {
            choice("Kinetic", selected: kinetic, command: .demo, shortcut: "⌘1")
            choice("File Copy", selected: !kinetic, command: .delivery, shortcut: "⌘2")
        }
        .padding(3)
        .background(palette.slot.opacity(palette.dark ? 0.56 : 0.12), in: RoundedRectangle(cornerRadius: 9))
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Example movies")
    }

    @ViewBuilder
    private func choice(_ label: String, selected: Bool, command: Command, shortcut: String) -> some View {
        let title = Text(label)
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 10)
            .frame(height: 26)
            .contentShape(Rectangle())
        if selected {
            title
                .background(palette.key, in: RoundedRectangle(cornerRadius: 6))
                .accessibilityAddTraits(.isSelected)
                .help("Current demo  (\(shortcut))")
        } else {
            Button {
                deck.perform(command)
            } label: {
                title
            }
            .buttonStyle(.plain)
            .disabled(!deck.available)
            .help("Open the \(label) demo  (\(shortcut))")
        }
    }
}

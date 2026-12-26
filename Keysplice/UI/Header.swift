import SwiftUI

struct Header: View {
    let deck: Deck
    let palette: Finish
    let width: CGFloat
    private var compact: Bool { width < 900 }

    var body: some View {
        HStack(spacing: 10) {
            if width >= 790 { Mark() }
            Text("Keysplice")
                .font(.system(size: 21, weight: .bold)).tracking(-0.6).fixedSize()
            if let clip = deck.clip {
                Divider().frame(height: 19).padding(.horizontal, 5)
                Text(clip.name).lineLimit(1).truncationMode(.middle)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.muted)
                    .help(clip.url.lastPathComponent)
                if clip.url.deletingLastPathComponent().path == Bundle.main.resourceURL?.path {
                    Text("DEMO").font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(palette.ink.opacity(0.085), in: RoundedRectangle(cornerRadius: 4))
                        .fixedSize()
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
        .padding(.leading, 75)
        .frame(height: 64)
    }
}

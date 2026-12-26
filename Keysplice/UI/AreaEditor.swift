import SwiftUI

struct AreaEditor: View {
    let deck: Deck
    let clip: Clip

    private enum GestureMode {
        case create
        case move(Int)
        case resize(Int)
    }
    // Use the SwiftUI.State property wrapper explicitly. The standalone Swift 6.4
    // toolchain ships the wrapper but can lack the newer @State macro plug-in.
    private typealias EditorState<Value> = SwiftUI.State<Value>
    @EditorState private var mode: GestureMode?
    @EditorState private var candidate: PixelBox?

    var body: some View {
        GeometryReader { proxy in
            let canvas = clip.size.fit(in: CGRect(origin: .zero, size: proxy.size))
            ZStack(alignment: .topLeading) {
                Stage(deck: deck, clip: clip)
                if let draft = deck.editor {
                    ForEach(draft.boxes.indices, id: \.self) { i in
                        let original = draft.boxes[i]
                        let box = i == editingKey ? candidate ?? original : original
                        outline(
                            box.displayed(in: canvas, canvas: clip.size),
                            key: i, selected: i == draft.selected || i == editingKey)
                    }
                    if let candidate, case .create = mode {
                        outline(
                            candidate.displayed(in: canvas, canvas: clip.size),
                            key: min(draft.boxes.count, Keys.names.count - 1), selected: true)
                    }
                }
            }
            .contentShape(Rectangle())
            .overlay {
                PointerSurface(cursor: .crosshair) { sample in
                    drag(sample, on: canvas)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel("Draw or adjust areas")
            .accessibilityHint("Press A, S, D or F to select an area. Use the arrow keys to move it or hold Option to resize it. Press N to add an area.")
            .accessibilityValue(deck.editorDescription)
            .accessibilityAction(named: "Add area") { deck.editor?.add() }
            .accessibilityAction(named: "Remove area") { deck.editor?.removeSelected() }
        }
    }

    private var editingKey: Int? {
        switch mode {
        case .move(let key), .resize(let key): key
        default: nil
        }
    }

    private func outline(_ rect: CGRect, key: Int, selected: Bool) -> some View {
        let tint = Finish.accents[key]
        return Rectangle()
            .fill(tint.opacity(selected ? 0.14 : 0.04))
            .overlay(Rectangle().strokeBorder(.black.opacity(0.58), lineWidth: selected ? 4 : 3))
            .overlay(Rectangle().strokeBorder(tint, lineWidth: selected ? 2.5 : 1.5))
            .overlay(alignment: .topLeading) {
                Text(Keys.names[key])
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(.black)
                    .frame(width: 26, height: 22)
                    .background(tint)
            }
            .overlay(alignment: .bottomTrailing) {
                Circle().fill(tint).overlay(Circle().stroke(.black, lineWidth: 1.5))
                    .frame(width: selected ? 13 : 10, height: selected ? 13 : 10)
                    .offset(x: 2, y: 2)
            }
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }

    private func drag(_ value: PointerSurface.Sample, on canvas: CGRect) {
        if value.phase == .began {
            candidate = nil
            mode = nil
        }
        guard let draft = deck.editor, canvas.width > 0, canvas.height > 0 else { return }
        let start = value.startLocation
        if mode == nil {
            let rects = draft.boxes.map { $0.displayed(in: canvas, canvas: clip.size) }
            if let index = rects.lastIndex(where: { hypot($0.maxX - start.x, $0.maxY - start.y) < 15 }) {
                mode = .resize(index)
            } else if let index = rects.lastIndex(where: { $0.contains(start) }) {
                mode = .move(index)
            } else if canvas.contains(start) {
                mode = .create
            }
        }
        let sx = CGFloat(clip.size.width) / canvas.width
        let sy = CGFloat(clip.size.height) / canvas.height
        let dx = Int((value.translation.width * sx).rounded())
        let dy = Int((value.translation.height * sy).rounded())
        switch mode {
        case .create:
            let x = Int((start.x - canvas.minX) * sx)
            let y = Int((start.y - canvas.minY) * sy)
            let endX = min(clip.size.width, max(0, x + dx))
            let endY = min(clip.size.height, max(0, y + dy))
            candidate = PixelBox(
                x: min(x, endX), y: min(y, endY),
                width: abs(x - endX), height: abs(y - endY))
        case .move(let index) where draft.boxes.indices.contains(index):
            var box = draft.boxes[index]
            box.x = min(max(0, box.x + dx), clip.size.width - box.width)
            box.y = min(max(0, box.y + dy), clip.size.height - box.height)
            candidate = box
        case .resize(let index) where draft.boxes.indices.contains(index):
            var box = draft.boxes[index]
            box.width = max(8, min(box.width + dx, clip.size.width - box.x))
            box.height = max(8, min(box.height + dy, clip.size.height - box.y))
            candidate = box
        default: break
        }
        if value.phase == .ended {
            if let candidate { deck.editor?.propose(candidate, replacing: editingKey) }
            candidate = nil
            mode = nil
        }
    }
}

struct AreaControls: View {
    let deck: Deck
    let palette: Finish
    let draft: AreaDraft

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(draft.message ?? "Drag to draw or move a box. Pull the dot to resize it.")
                    .font(.system(size: 16, weight: .semibold)).lineLimit(2)
                Spacer()
                Button("Cancel") { deck.endEditing(apply: false) }
                    .buttonStyle(SmallControl())
                    .help("Discard changes to these areas  (Esc)")
                Button("Done") { deck.endEditing(apply: true) }
                    .buttonStyle(SmallControl(prominent: true))
                    .disabled(draft.boxes.isEmpty)
                    .help("Use these areas  (Return)")
            }
            HStack(spacing: 8) {
                ForEach(draft.boxes.indices, id: \.self) { i in
                    Button {
                        deck.editor?.select(i)
                    } label: {
                        Text(Keys.names[i]).font(.system(size: 17, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .frame(width: 39, height: 34)
                            .background(Finish.accents[i], in: RoundedRectangle(cornerRadius: 7))
                            .overlay(
                                RoundedRectangle(cornerRadius: 9).inset(by: -3)
                                    .stroke(draft.selected == i ? palette.ink : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Select area \(Keys.names[i])")
                    .accessibilityAddTraits(draft.selected == i ? .isSelected : [])
                }
                Button {
                    deck.editor?.add()
                } label: {
                    Label("Add", systemImage: "plus")
                }
                .disabled(draft.boxes.count == 4)
                .help("Add an area  (N)")
                Button {
                    deck.editor?.removeSelected()
                } label: {
                    Label("Remove", systemImage: "minus")
                }
                .disabled(draft.selected == nil)
                .help("Remove the selected area  (Delete)")
                Spacer()
                Button("Clear All") { deck.clearAreas() }.disabled(draft.boxes.isEmpty)
                Button("Auto Detect") { deck.autoAreas() }
            }
            .buttonStyle(SmallControl())
            HStack {
                Text(deck.editorDescription)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                Spacer()
                Text("Arrows move  ·  ⌥ + arrows resize")
                    .font(.system(size: 12))
                    .fixedSize()
                    .accessibilityLabel("Use the arrow keys to move the box. Hold Option to resize it or Shift for ten pixels at a time.")
                    .help("Hold Shift to move or resize by 10 pixels.")
                if deck.hasTake {
                    Spacer()
                    Text("Edits clear your take. ⌘Z brings it back.")
                        .font(.system(size: 12))
                        .lineLimit(1)
                        .minimumScaleFactor(0.88)
                }
            }.foregroundStyle(palette.muted)
        }
        .padding(.horizontal, 8)
        .padding(.top, 19)
    }
}

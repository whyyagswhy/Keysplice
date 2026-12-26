import Foundation

/// Mouse, keyboard and accessibility actions share the same draft until the user chooses Done.
struct AreaDraft: Equatable {
    let size: PixelSize
    var boxes: [PixelBox]
    var selected: Int?
    var message: String?

    init(size: PixelSize, boxes: [PixelBox]) {
        self.size = size
        self.boxes = boxes
        selected = boxes.isEmpty ? nil : 0
    }

    var selectedBox: PixelBox? {
        guard let i = selected, boxes.indices.contains(i) else { return nil }
        return boxes[i]
    }

    mutating func select(_ index: Int) {
        guard boxes.indices.contains(index) else { return }
        selected = index
        message = nil
    }

    mutating func removeSelected() {
        guard let i = selected, boxes.indices.contains(i) else { return }
        boxes.remove(at: i)
        selected = boxes.isEmpty ? nil : min(i, boxes.count - 1)
        message = nil
    }

    mutating func propose(_ box: PixelBox, replacing index: Int? = nil) {
        guard box.isInside(size), box.width >= 8, box.height >= 8 else {
            message = "Boxes must fit inside the clip and be at least 8 × 8 pixels."
            return
        }
        guard !boxes.enumerated().contains(where: { i, b in i != index && b.intersects(box) }) else {
            message = "Boxes can touch, but they can't overlap."
            return
        }
        if let index, boxes.indices.contains(index) {
            boxes[index] = box
            selected = index
        } else if boxes.count < Keys.names.count {
            boxes.append(box)
            selected = boxes.count - 1
        } else {
            message = "All four keys are in use. Remove a box to draw another."
            return
        }
        message = nil
    }

    mutating func nudge(dx: Int, dy: Int, resize: Bool) {
        guard var box = selectedBox else { return }
        if resize {
            box.width = min(size.width - box.x, max(8, box.width + dx))
            box.height = min(size.height - box.y, max(8, box.height + dy))
        } else {
            box.x = min(max(0, box.x + dx), size.width - box.width)
            box.y = min(max(0, box.y + dy), size.height - box.height)
        }
        propose(box, replacing: selected)
    }

    mutating func add() {
        guard boxes.count < Keys.names.count else { return }
        // Find a large empty rectangle by trying corners defined by the current boundaries.
        let xs = ([0, size.width] + boxes.flatMap { [$0.x, $0.right] }).sorted()
        let ys = ([0, size.height] + boxes.flatMap { [$0.y, $0.bottom] }).sorted()
        var largest: PixelBox?
        for left in xs {
            for right in xs where right - left >= 8 {
                for top in ys {
                    for bottom in ys where bottom - top >= 8 {
                        let candidate = PixelBox(x: left, y: top, width: right - left, height: bottom - top)
                        if candidate.area > (largest?.area ?? 0), !boxes.contains(where: { $0.intersects(candidate) }) {
                            largest = candidate
                        }
                    }
                }
            }
        }
        guard let region = largest else {
            message = "Shrink a nearby box to make room."
            return
        }
        let width = min(region.width, max(8, size.width / 4))
        let height = min(region.height, max(8, size.height / 2))
        propose(
            PixelBox(
                x: region.midX - width / 2, y: region.midY - height / 2,
                width: width, height: height))
    }
}

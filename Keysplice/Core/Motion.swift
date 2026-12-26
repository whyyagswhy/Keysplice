import Accelerate
import Foundation

struct Movement: Equatable, Sendable {
    let box: PixelBox
    let first: Int
    let last: Int
    let energy: [Float]

    var length: Int { last - first + 1 }

    func frame(at age: Int) -> Int {
        age < 0 ? 0 : min(first + age, last)
    }

    func trace(columns: Int) -> [Float] {
        guard columns > 0, length > 0 else { return [] }
        return (0..<columns).map { i in
            let left = first + i * length / columns
            let right = max(left + 1, first + (i + 1) * length / columns)
            return energy[left..<right].max() ?? 0
        }
    }
}

/// Decode once. A small grid of local change energies can be queried again for any hand-drawn area.
struct MotionField: Sendable {
    let size: PixelSize
    let columns: Int
    let rows: Int
    private var previous: [UInt8] = []
    private(set) var changes: [[UInt16]] = []
    private var peaks: [UInt16]

    init(size: PixelSize) {
        self.size = size
        let pitch = max(4, (max(size.width, size.height) + 119) / 120)
        columns = max(1, size.width / pitch)
        rows = max(1, size.height / pitch)
        peaks = [UInt16](repeating: 0, count: columns * rows)
    }

    mutating func append(_ bytes: UnsafeMutableRawPointer, rowBytes: Int) throws {
        let w = columns * 3
        let h = rows * 3
        var current = [UInt8](repeating: 0, count: w * h * 4)
        var source = vImage_Buffer(
            data: bytes, height: vImagePixelCount(size.height),
            width: vImagePixelCount(size.width), rowBytes: rowBytes)
        let result = current.withUnsafeMutableBytes { data -> vImage_Error in
            var reduced = vImage_Buffer(
                data: data.baseAddress, height: vImagePixelCount(h),
                width: vImagePixelCount(w), rowBytes: w * 4)
            return vImageScale_ARGB8888(&source, &reduced, nil, vImage_Flags(kvImageDoNotTile))
        }
        guard result == kvImageNoError else { throw ClipError.unreadable }
        var delta = [UInt16](repeating: 0, count: columns * rows)
        if !previous.isEmpty {
            for y in 0..<h {
                let start = y / 3 * columns
                for x in 0..<w {
                    let offset = (y * w + x) * 4
                    let b = abs(Int(current[offset]) - Int(previous[offset]))
                    let g = abs(Int(current[offset + 1]) - Int(previous[offset + 1]))
                    let r = abs(Int(current[offset + 2]) - Int(previous[offset + 2]))
                    let magnitude = max(b, g, r)
                    if magnitude > 8 {
                        delta[start + x / 3] += UInt16(magnitude - 8)
                    }
                }
            }
            for i in delta.indices { peaks[i] = max(peaks[i], delta[i]) }
        }
        previous = current
        changes.append(delta)
    }

    mutating func repeatPrevious() {
        changes.append([UInt16](repeating: 0, count: columns * rows))
    }

    private struct Group {
        var box: PixelBox
        var count: Int
    }

    /// Link nearby cells, then combine interlocking footprints. Rectangles may never overlap.
    func suggestions(maximum: Int = 4) -> [Movement] {
        guard !changes.isEmpty else { return [] }
        var visited = peaks.map { $0 < 32 }
        var groups = [Group]()
        for start in peaks.indices where !visited[start] {
            var queue = [start]
            visited[start] = true
            var left = columns
            var right = 0
            var top = rows
            var bottom = 0
            var head = 0
            while head < queue.count {
                let i = queue[head]
                head += 1
                let x = i % columns
                let y = i / columns
                left = min(left, x)
                top = min(top, y)
                right = max(right, x + 1)
                bottom = max(bottom, y + 1)
                for row in max(0, y - 2)...min(rows - 1, y + 2) {
                    for col in max(0, x - 2)...min(columns - 1, x + 2) {
                        let other = row * columns + col
                        if !visited[other] {
                            visited[other] = true
                            queue.append(other)
                        }
                    }
                }
            }
            guard queue.count >= 3 else { continue }
            let x0 = left * size.width / columns
            let y0 = top * size.height / rows
            let box = PixelBox(
                x: x0, y: y0, width: right * size.width / columns - x0,
                height: bottom * size.height / rows - y0)
            let pad = max(2, size.width / columns)
            var group = Group(box: box.expanded(by: pad, in: size), count: queue.count)
            while let index = groups.firstIndex(where: { $0.box.intersects(group.box) }) {
                let other = groups.remove(at: index)
                group.box = group.box.union(other.box)
                group.count += other.count
            }
            groups.append(group)
        }
        let candidates = groups.sorted { $0.count > $1.count }.compactMap { movement(in: $0.box) }
        // Assign by rows, so a few extra motion pixels above a neighbor never reorder the keys.
        var remaining = Array(candidates.prefix(maximum))
        var ordered: [Movement] = []
        while let top = remaining.min(by: { $0.box.midY < $1.box.midY }) {
            let cutoff = top.box.midY + max(top.box.height / 2, size.height / 12)
            ordered += remaining.filter { $0.box.midY <= cutoff }.sorted { $0.box.midX < $1.box.midX }
            remaining.removeAll { $0.box.midY <= cutoff }
        }
        return ordered
    }

    func movement(in box: PixelBox) -> Movement? {
        guard box.isInside(size) else { return nil }
        let x0 = box.x * columns / size.width
        let x1 = (box.right * columns + size.width - 1) / size.width
        let y0 = box.y * rows / size.height
        let y1 = (box.bottom * rows + size.height - 1) / size.height
        let series = changes.map { frame -> Int in
            var total = 0
            for y in y0..<y1 {
                let start = y * columns
                for x in x0..<x1 {
                    total += Int(frame[start + x])
                }
            }
            return total
        }
        guard let peak = series.max(), peak >= 55 else { return nil }
        // Ignore isolated encoding noise but retain tails below the main attack.
        let floor = max(28, min(peak / 65, (x1 - x0) * (y1 - y0) * 2))
        guard let onset = series.firstIndex(where: { $0 >= floor }),
            let release = series.lastIndex(where: { $0 >= floor })
        else { return nil }
        return Movement(
            box: box, first: max(0, onset - 1), last: min(series.count - 1, release + 1),
            energy: series.map { (Float($0) / Float(peak)).squareRoot() })
    }
}

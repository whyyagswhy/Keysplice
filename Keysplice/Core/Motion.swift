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
    private var changes: [MotionGrid?] = []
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
        if previous.isEmpty {
            changes.append(nil)
        } else {
            var delta = [UInt16](repeating: 0, count: columns * rows)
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
            changes.append(MotionGrid(delta, columns: columns, peaks: &peaks))
        }
        previous = current
    }

    mutating func repeatPrevious() {
        changes.append(nil)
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
        let series = changes.map { $0?.sum(x0: x0, y0: y0, x1: x1, y1: y1) ?? 0 }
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

/// A summed-area table over the nonzero part of one frame. Empty frames need only a nil slot.
/// Totals are exact. The table uses the same 16 bits per cell as the original motion grid.
struct MotionGrid: Sendable {
    private let left: Int
    private let top: Int
    private let right: Int
    private let bottom: Int
    private let total: Int
    private let sums: [UInt16]
    private let bandWidth: Int
    private let bandHeight: Int

    init?(_ cells: [UInt16], columns: Int, peaks: inout [UInt16]) {
        var minX = columns
        var minY = cells.count / columns
        var maxX = 0
        var maxY = 0
        var peak = 0
        var energy = 0
        // Even faint changes below the suggestion threshold contribute to a manual selection.
        for i in cells.indices where cells[i] != 0 {
            peaks[i] = max(peaks[i], cells[i])
            peak = max(peak, Int(cells[i]))
            energy += Int(cells[i])
            let x = i % columns
            let y = i / columns
            minX = min(minX, x)
            minY = min(minY, y)
            maxX = max(maxX, x + 1)
            maxY = y + 1
        }
        guard peak > 0 else { return nil }
        left = minX
        top = minY
        right = maxX
        bottom = maxY
        total = energy

        // Prefixes may wrap modulo 65,536. A four-corner difference gives the exact
        // result whenever the queried sum fits in UInt16, even across a wrap.
        let stride = maxX - minX
        var table = [UInt16](repeating: 0, count: stride * (maxY - minY))
        var largestRow = 0
        for y in minY..<maxY {
            var row = 0
            let start = (y - minY) * stride
            for x in minX..<maxX {
                row += Int(cells[y * columns + x])
                let i = start + x - minX
                let above = y == minY ? 0 : table[i - stride]
                table[i] = UInt16(truncatingIfNeeded: row) &+ above
            }
            largestRow = max(largestRow, row)
        }
        sums = table

        // Use whole rows when possible. If a single row could overflow, split that
        // row into shorter pieces whose size times the largest cell is at most 65,535.
        let limit = Int(UInt16.max)
        bandWidth = largestRow > limit ? limit / peak : maxX - minX
        bandHeight = energy <= limit ? maxY - minY : max(1, limit / largestRow)
    }

    func sum(x0: Int, y0: Int, x1: Int, y1: Int) -> Int {
        if x0 <= left, x1 >= right, y0 <= top, y1 >= bottom { return total }
        let xStart = max(x0, left) - left
        let xEnd = min(x1, right) - left
        let yStart = max(y0, top) - top
        let yEnd = min(y1, bottom) - top
        guard xStart < xEnd, yStart < yEnd else { return 0 }
        // Keep the zero border implicit so even a full-screen change uses at most
        // columns × rows elements. Coordinates describe half-open cell ranges.
        let stride = right - left
        func prefix(_ x: Int, _ y: Int) -> UInt16 {
            guard x > 0, y > 0 else { return 0 }
            return sums[(y - 1) * stride + x - 1]
        }

        var result = 0
        var y = yStart
        while y < yEnd {
            let nextY = min(y + bandHeight, yEnd)
            var x = xStart
            while x < xEnd {
                let nextX = min(x + bandWidth, xEnd)
                let lower = prefix(nextX, nextY) &- prefix(x, nextY)
                let upper = prefix(nextX, y) &- prefix(x, y)
                result += Int(lower &- upper)
                x = nextX
            }
            y = nextY
        }
        return result
    }
}

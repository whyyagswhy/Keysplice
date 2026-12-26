import Foundation

enum Keys {
    static let names = ["A", "S", "D", "F"]
}

struct Hit: Equatable, Sendable, Hashable {
    let area: Int
    let frame: Int
}

struct Take: Equatable, Sendable {
    static let maxCount = 128
    static let timeLimit = 10
    private(set) var hits: [Hit] = []
    var isEmpty: Bool { hits.isEmpty }

    /// Quantize once against the source cadence. Simultaneous keys stay simultaneous.
    mutating func strike(_ index: Int, frame: Int, rate: Int) {
        guard Keys.names.indices.contains(index), hits.count < Self.maxCount,
            frame >= 0, frame < rate * Self.timeLimit
        else { return }
        let moment = hits.isEmpty ? 0 : max(frame, hits.last?.frame ?? 0)
        let hit = Hit(area: index, frame: moment)
        if !hits.suffix(4).contains(hit) { hits.append(hit) }
    }

    func lastEvent(for index: Int, at frame: Int) -> Int? {
        hits.last { $0.frame <= frame && $0.area == index }?.frame
    }

    func end(_ areas: [Movement], rate: Int) -> Int {
        var last = 0
        for (key, region) in areas.enumerated() {
            if let start = lastEvent(for: key, at: .max) {
                last = max(last, start + region.length)
            }
        }
        // A brief final hold makes a one-frame state change perceptible.
        return isEmpty ? 0 : last + max(1, rate / 5)
    }

    func sources(at frame: Int, in areas: [Movement]) -> [Int] {
        areas.enumerated().map { key, region in
            guard let start = lastEvent(for: key, at: frame) else { return 0 }
            return region.frame(at: frame - start)
        }
    }
}

/// Preserve the requested time when stepping between unequal source and take lengths.
struct Comparison: Equatable, Sendable {
    let requested: Int
    init(_ frame: Int) { requested = max(0, frame) }
    func frame(in count: Int) -> Int { min(requested, max(0, count - 1)) }
}

struct Arrangement: Equatable, Sendable {
    var areas: [Movement]
    var take = Take()
}

/// One complete take or area edit is a single undo step, independent of the number of taps.
struct History {
    private(set) var value: Arrangement
    private var earlier: [Arrangement] = []
    private var later: [Arrangement] = []

    init(areas: [Movement]) {
        value = Arrangement(areas: areas)
    }

    var canUndo: Bool { !earlier.isEmpty }
    var canRedo: Bool { !later.isEmpty }

    mutating func replace(_ next: Arrangement) {
        guard value != next else { return }
        earlier.append(value)
        if earlier.count > 32 { earlier.removeFirst() }
        later.removeAll()
        value = next
    }

    mutating func undo() {
        guard let prior = earlier.popLast() else { return }
        later.append(value)
        value = prior
    }

    mutating func redo() {
        guard let next = later.popLast() else { return }
        earlier.append(value)
        value = next
    }
}

func timeLabel(_ frame: Int, rate: Int) -> String {
    let ms = Int((Double(frame) * 1_000 / Double(max(rate, 1))).rounded())
    return String(format: "%02d:%02d.%03d", ms / 60_000, (ms / 1000) % 60, ms % 1000)
}

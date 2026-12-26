import CoreGraphics
import Darwin
import Foundation

/// Build with a renamed Painter from a trusted baseline commit.
private protocol Preview {
    init(_ clip: Clip)
    func source(at frame: Int) -> CGImage?
    func composite(_ state: Arrangement, at frame: Int) -> CGImage?
}
extension Painter: Preview {}
extension ReferencePainter: Preview {}

private struct Sample {
    let cpu: Double
    let wall: Double
    let reused: Int
}

private func memory<R: Preview>(_ clip: Clip, _ painter: R, _ label: String) {
    func heap() -> Int {
        var info = malloc_statistics_t()
        malloc_zone_statistics(nil, &info)
        return Int(info.size_in_use)
    }
    let n = clip.frames.count
    var held = [CGImage]()
    let initial = heap()
    for i in 0..<4 { held.append(painter.source(at: 1 + (i * 37 + 7) % (n - 1))!) }
    for i in 0..<48 { _ = painter.source(at: (i * 23 + 7) % n)! }
    let loaded = heap() - initial
    for (i, image) in held.enumerated() {
        let frame = 1 + (i * 37 + 7) % (n - 1)
        let direct = clip.frames[frame].makeImage(clip.size)!
        precondition(CFEqual(image.dataProvider!.data!, direct.dataProvider!.data!))
    }
    held.removeAll()
    let released = heap() - initial
    _ = painter.source(at: 0)!
    let rewound = heap() - initial
    withExtendedLifetime(painter) {}
    print("HEAP", clip.name, label, "fourHeld", loaded, "released", released, "rewound", rewound)
}

private struct Path {
    let name: String
    let start: Int
    let frames: [Int]

    init(_ name: String, _ first: Int, _ frames: [Int]) {
        self.name = name
        self.start = first
        self.frames = frames
    }

    static func routes(_ n: Int) -> [Self] {
        precondition(n >= 12)
        let m = n / 2
        return [
            Path("sweep", 0, Array(0..<n)),
            Path("reverse", n - 1, Array((0..<n).reversed())),
            Path("seek", 0, (0..<96).map { m - 5 + $0 / 10 }),
            Path("step", m + 4, (0..<96).map { m + $0 % 2 }),
            Path("scrub", m + 1, (0..<96).map { ($0 * 23 + 7) % n }),
        ]
    }

    func countTiles(_ clip: Clip) {
        var previous = start
        var held = 0
        var changed = 0
        for frame in frames {
            let a = clip.frames[previous].tiles
            let b = clip.frames[frame].tiles
            let dirty = zip(a, b).reduce(0) { $0 + ($1.0 === $1.1 ? 0 : 1) }
            if dirty == 0 { held += 1 }
            changed += dirty
            previous = frame
        }
        let total = frames.count * clip.frames[0].tiles.count
        print("TILES", clip.name, name, "requests", frames.count, "unchanged", total - changed, "of", total, "holds", held)
    }

    func measure<R: Preview>(_ painter: R, _ clip: Clip, _ label: String, _ trial: Int) -> Sample {
        var displayed = painter.source(at: start)!
        var sum = 0
        var repeats = 0
        let t = clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
        let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        for frame in frames {
            let next = painter.source(at: frame)!
            if next === displayed { repeats += 1 }
            displayed = next
            sum &+= next.width
        }
        let cpu = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - c
        let elapsed = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - t
        withExtendedLifetime(displayed) {}
        precondition(sum == clip.size.width * frames.count)
        let divisor = Double(frames.count) * 1e3
        print("TIME", clip.name, name, label, trial, "cpuUS", Double(cpu) / divisor,
              "wallUS", Double(elapsed) / divisor, "reuses", repeats)
        return Sample(cpu: Double(cpu) / divisor, wall: Double(elapsed) / divisor, reused: repeats)
    }

    func verify(_ clip: Clip) {
        let a = ReferencePainter(clip)
        let b = Painter(clip)
        var state = Arrangement(areas: clip.suggestions)
        for (offset, key) in state.areas.indices.reversed().enumerated() {
            state.take.strike(key, frame: offset * 26, rate: clip.rate)
        }
        var n = 0
        var direct = 0
        func equal(_ x: CGImage?, _ y: CGImage?) {
            guard let x, let y, x.width == y.width, x.height == y.height,
                x.bytesPerRow == y.bytesPerRow, CFEqual(x.dataProvider!.data!, y.dataProvider!.data!)
            else { fatalError("Mismatch in \(clip.name), \(name), after \(n) images") }
            n += 1
        }
        let prior = b.source(at: start)
        equal(a.source(at: start), prior)
        for (index, frame) in frames.enumerated() {
            if index.isMultiple(of: 17) {
                equal(a.composite(state, at: frame), b.composite(state, at: frame))
            }
            let result = b.source(at: frame)
            equal(a.source(at: frame), result)
            guard let directImage = clip.frames[frame].makeImage(clip.size), let result,
                CFEqual(directImage.dataProvider!.data!, result.dataProvider!.data!)
            else { fatalError("Uncached picture mismatch for frame \(frame)") }
            direct += 1
        }
        equal(clip.frames[start].makeImage(clip.size), prior)
        print("MATCH", clip.name, name, n, "direct", direct)
    }
}

@main enum SourceDeltaProbe {
    static func main() async throws {
        let repeats = 4
        for file in CommandLine.arguments.dropFirst() {
            let clip = try await Decoder.read(URL(fileURLWithPath: file))
            guard clip.frames.count >= 12 else { throw ClipError.tooShort }
            memory(clip, ReferencePainter(clip), "base")
            memory(clip, Painter(clip), "test")
            let transitions = zip(clip.frames, clip.frames.dropFirst())
            let stable = transitions.reduce(0) { sum, pair in
                sum + zip(pair.0.tiles, pair.1.tiles).filter { $0 === $1 }.count
            }
            print("ADJACENT", clip.name, "unchanged", stable, "of", (clip.frames.count - 1) * clip.frames[0].tiles.count)
            for item in Path.routes(clip.frames.count) {
                item.countTiles(clip)
                item.verify(clip)
                var base = [Sample]()
                var test = [Sample]()
                for trial in 1...repeats {
                    for baseline in trial.isMultiple(of: 2) ? [false, true] : [true, false] {
                        if baseline {
                            base.append(item.measure(ReferencePainter(clip), clip, "base", trial))
                        } else {
                            test.append(item.measure(Painter(clip), clip, "test", trial))
                        }
                    }
                }
                precondition(base.map(\.reused) == test.map(\.reused))
                for (unit, key) in [("CPU", \Sample.cpu), ("elapsed", \Sample.wall)] {
                    func median(_ samples: [Sample]) -> Double {
                        let s = samples.map { $0[keyPath: key] }.sorted()
                        return (s[(s.count - 1) / 2] + s[s.count / 2]) / 2
                    }
                    let a = median(base)
                    let b = median(test)
                    print("MEDIAN", clip.name, item.name, unit, String(format: "%.3f → %.3f µs (%.2f×)", a, b, a / b))
                }
            }
        }
    }
}

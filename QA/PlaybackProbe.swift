import CoreGraphics
import Darwin
import Foundation

// Compile both painters with the same optimizer. Give each one the identical decoded pictures.
private protocol Rendering {
    init(_ clip: Clip)
    func source(at frame: Int) -> CGImage?
    func composite(_ state: Arrangement, at frame: Int) -> CGImage?
}

extension ReferencePainter: Rendering {}
extension Painter: Rendering {}

private enum Request {
    case source(Int)
    case take(Int)

    func render<R: Rendering>(_ painter: R, _ state: Arrangement) -> CGImage {
        switch self {
        case .source(let index): return painter.source(at: index)!
        case .take(let index): return painter.composite(state, at: index)!
        }
    }
}

private struct Sample {
    let wallMS: Double
    let cpuMS: Double
}

@main private enum PlaybackProbe {
    static func main() async {
        for path in CommandLine.arguments.dropFirst() {
            let url = URL(fileURLWithPath: path)
            do {
                let clip = try await Decoder.read(url)
                autoreleasepool { run(clip) }
            } catch {
                print("Could not read \(url.lastPathComponent). \(error.localizedDescription)")
                exit(1)
            }
        }
    }

    static func run(_ clip: Clip) {
        let n = clip.frames.count
        let same = zip(clip.frames, clip.frames.dropFirst()).filter { a, b in
            a.tiles.elementsEqual(b.tiles, by: ===)
        }.count
        print("\(clip.name) \(clip.size.label), \(same) identical adjacent pictures of \(n - 1) transitions")
        var state = Arrangement(areas: clip.suggestions)
        for (hit, index) in state.areas.indices.reversed().enumerated() {
            state.take.strike(index, frame: hit * clip.rate / 4, rate: clip.rate)
        }
        let mid = min(n, state.take.end(state.areas, rate: clip.rate)) / 2
        var workloads: [(String, [Request])] = [
            ("sweep", (0..<n).map(Request.source)),
            ("seeks", (0..<80).map { .source(($0 * 23 + 11) % n) }),
            ("scrub", (0..<80).map { .source((n / 2 + $0 / 8) % n) }),
        ]
        if mid > 0 {
            workloads.append(("compare", (0..<80).map { $0.isMultiple(of: 2) ? .source(mid) : .take(mid) }))
        }
        for (name, requests) in workloads {
            // Exercise both paths once and compare all bytes before taking timings.
            let reference = ReferencePainter(clip)
            let candidate = Painter(clip)
            var reused = 0
            var lastSource: CGImage?
            for request in requests {
                autoreleasepool {
                    let a = request.render(reference, state)
                    let b = request.render(candidate, state)
                    precondition(a.width == b.width && a.height == b.height && a.bytesPerRow == b.bytesPerRow)
                    precondition(CFEqual(a.dataProvider!.data!, b.dataProvider!.data!), "Picture mismatch")
                    if case .source = request {
                        if lastSource === b { reused += 1 }
                        lastSource = b
                    }
                }
            }

            func measure<R: Rendering>(_ painter: R) -> Sample {
                var sum = 0
                var current: CGImage?
                let startCPU = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                let start = DispatchTime.now().uptimeNanoseconds
                for request in requests {
                    autoreleasepool {
                        current = request.render(painter, state)
                        sum += current!.width
                    }
                }
                let wall = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
                let cpu = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - startCPU) / 1e6
                precondition(sum == clip.size.width * requests.count)
                withExtendedLifetime(current) {}
                return Sample(wallMS: wall, cpuMS: cpu)
            }
            var base: [Sample] = []
            var next: [Sample] = []
            for _ in 0..<2 {
                base.append(measure(ReferencePainter(clip)))
                next.append(measure(Painter(clip)))
                next.append(measure(Painter(clip)))
                base.append(measure(ReferencePainter(clip)))
            }
            print("\(name) \(requests.count) byte comparisons passed, \(reused) source image reuses")
            for (unit, path) in [("wall", \Sample.wallMS), ("CPU", \Sample.cpuMS)] {
                func median(_ samples: [Sample]) -> Double {
                    let values = samples.map { $0[keyPath: path] }.sorted()
                    return (values[1] + values[2]) / 2
                }
                let a = median(base)
                let b = median(next)
                print(String(format: "  %@ ms %.4f -> %.4f  %.2fx", unit, a, b, a / b))
            }
            fflush(nil)
        }
    }
}

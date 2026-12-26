import AVFoundation
import Darwin
import Foundation

/// Compare the same take in both compositors without counting decode, display or writing.
@main enum TakeProbe {
    typealias Draw = (Arrangement, Int) -> CGImage?

    static func main() async throws {
        for file in CommandLine.arguments.dropFirst() {
            let clip = try await Decoder.read(URL(fileURLWithPath: file))
            guard !clip.suggestions.isEmpty else {
                print("No playable areas in", clip.name)
                continue
            }
            var state = Arrangement(areas: clip.suggestions)
            for (offset, key) in state.areas.indices.reversed().enumerated() {
                state.take.strike(key, frame: offset * 26, rate: clip.rate)
            }
            let count = state.take.end(state.areas, rate: clip.rate)
            print("INPUT", clip.name, clip.frames.count, "source frames", count, "take frames")
            for trial in 0...6 {
                for original in trial.isMultiple(of: 2) ? [true, false] : [false, true] {
                    let render: Draw = original ? BeforePainter(clip).composite : Painter(clip).composite
                    let label = original ? "before" : "after"
                    measure(state, count: count, label: label, trial: trial, render: render)
                }
            }
            verify(state, clip: clip, count: count)
            if ProcessInfo.processInfo.environment["EXPORTS"] == "1" {
                try await exports(state, clip: clip, count: count)
            }
        }
    }

    static func measure(_ state: Arrangement, count: Int, label: String, trial: Int, render: Draw) {
        var latest: CGImage?
        var repeats = 0
        let start = clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
        let cpu = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        for i in 0..<count {
            guard let image = render(state, i) else { fatalError("Failed at \(i)") }
            if image === latest { repeats += 1 }
            latest = image
        }
        let used = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - cpu
        let elapsed = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - start
        if trial > 0 {
            print("TAKE", label, trial, "reused", repeats, "wallMS", Double(elapsed) / 1e6, "cpuMS", Double(used) / 1e6)
        }
    }

    /// Compare every byte outside the timing loop. Jump backwards and across retriggers too.
    static func verify(_ state: Arrangement, clip: Clip, count: Int) {
        let before = BeforePainter(clip)
        let after = Painter(clip)
        var checked = 0
        func compare(_ score: Arrangement, frame: Int) {
            guard let a = before.composite(score, at: frame)?.dataProvider?.data,
                let b = after.composite(score, at: frame)?.dataProvider?.data,
                CFDataGetLength(a) == clip.size.pixels * 4, CFEqual(a, b)
            else { fatalError("Frame mismatch at \(frame) of \(clip.name)") }
            checked += 1
        }
        for frame in 0..<count { compare(state, frame: frame) }
        var mixed = Arrangement(areas: state.areas.reversed())
        for key in mixed.areas.indices { mixed.take.strike(key, frame: 0, rate: clip.rate) }
        for i in 1...8 { mixed.take.strike(i % mixed.areas.count, frame: i * 7, rate: clip.rate) }
        var sequence: UInt32 = 1328
        for i in 0..<128 {
            sequence = sequence &* 1_664_525 &+ 1_013_904_223
            compare(i % 5 == 0 ? state : mixed, frame: Int(sequence) % count)
        }
        print("MATCH", clip.name, checked, "complete image buffers")
    }

    static func exports(_ state: Arrangement, clip: Clip, count: Int) async throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        for trial in 1...4 {
            for original in trial.isMultiple(of: 2) ? [true, false] : [false, true] {
                let url = folder.appendingPathComponent(UUID().uuidString + ".mp4")
                let start = clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
                let cpu = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
                if original {
                    try await BeforeMovieExport.write(state, clip: clip, to: url)
                } else {
                    try await MovieExport.write(state, clip: clip, to: url)
                }
                let used = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - cpu
                let elapsed = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - start
                let duration = try await AVURLAsset(url: url).load(.duration)
                precondition(abs(duration.seconds * Double(clip.rate) - Double(count)) < 0.5)
                try FileManager.default.removeItem(at: url)
                print("EXPORT", original ? "before" : "after", trial,
                      "wallMS", Double(elapsed) / 1e6, "cpuMS", Double(used) / 1e6)
            }
        }
    }
}

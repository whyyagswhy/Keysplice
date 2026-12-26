import Darwin
import Foundation

/// Compile alongside the actual release Core and Media sources. See MotionProbe.md.
@main enum MotionProbe {
    static func now() -> UInt64 { clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) }
    static func cpu() -> UInt64 { clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) }

    static func heap() -> Int {
        var s = malloc_statistics_t()
        malloc_zone_statistics(nil, &s)
        return Int(s.size_in_use)
    }

    @inline(never) static func query(_ clip: Clip, _ box: PixelBox) -> Movement? {
        clip.field.movement(in: box)
    }

    static func run(_ clip: Clip, extent: Int) {
        let w = max(1, clip.size.width * extent / 100)
        let h = max(1, clip.size.height * extent / 100)
        var times = [UInt64]()
        var checksum = 0
        for i in -4..<85 {
            let box = PixelBox(
                x: abs((i * 3 + 1) % (clip.size.width - w)),
                y: abs((i * 5 + 1) % (clip.size.height - h)), width: w, height: h)
            let start = now()
            let movement = query(clip, box)
            let elapsed = now() - start
            if i >= 0 { times.append(elapsed) }
            // Consume the full trace outside the timed section. Compare with the other build.
            if let movement {
                checksum = checksum &* 31 &+ movement.first &+ 31 &* movement.last
                for value in movement.energy { checksum = checksum &* 31 &+ Int(value.bitPattern) }
            } else {
                checksum = checksum &* 31 &- 1
            }
        }
        times.sort()
        print(
            "AREA", clip.name, extent, "medianUs", Double(times[42]) / 1000, "p95Us", Double(times[80]) / 1000,
            "check", checksum)
    }

    @inline(never) static func open(_ url: URL, sample: Bool) async throws {
        let before = heap()
        let start = now()
        let used = cpu()
        let clip = try await Decoder.read(url)
        let elapsed = now() - start
        let work = cpu() - used
        let retained = heap() - before
        if sample {
            print(
                "LOAD", clip.name, clip.frames.count, "wallMs", Double(elapsed) / 1e6,
                "cpuMs", Double(work) / 1e6, "heapDelta", retained)
            for extent in [88, 40, 9] { run(clip, extent: extent) }
        }
        withExtendedLifetime(clip) {}
    }

    static func main() async {
        for name in CommandLine.arguments.dropFirst() {
            let url = URL(fileURLWithPath: name)
            do {
                for trial in 0...3 { try await open(url, sample: trial > 0) }
            } catch {
                print("Probe failed for", url.lastPathComponent, error.localizedDescription)
                exit(1)
            }
        }
    }
}

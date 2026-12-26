#if KEYSPLICE_AUDIT
import AppKit
import Darwin

/// Count the frames that reach draw(), not just the frames the controller asks for.
/// Retain a small sample of immutable images and encode only after the run ends.
@MainActor final class FrameProbe {
    var ticks: [Double] = []
    var draws: [(index: Int, time: Double)] = []
    var pictures: [(Int, CGImage)] = []
    var sampleEvery = 0
    private var next = 0

    func observe(_ image: CGImage, frame: Int) {
        draws.append((frame, ProcessInfo.processInfo.systemUptime))
        guard sampleEvery > 0, frame >= next, pictures.count < 12 else { return }
        pictures.append((frame, image))
        next += sampleEvery
    }

    func describe(_ name: String, expected: Int, rate: Int) {
        let dt = zip(ticks.dropFirst(), ticks).map { 1000 * ($0 - $1) }.sorted()
        let periods = zip(draws.dropFirst(), draws).map { ($0.time - $1.time) * 1000 }.sorted()
        let unique = Set(draws.map(\.index))
        let missing = (0..<expected).filter { !unique.contains($0) }
        let stalls = zip(ticks.dropFirst(), ticks).enumerated().compactMap { pair -> String? in
            let interval = (pair.element.0 - pair.element.1) * 1000
            return interval > 1_500 / Double(rate) ? "\(pair.offset+1)=" + String(format: "%.2f", interval) : nil
        }
        if !missing.isEmpty || !stalls.isEmpty { print("GAPS", name, "missing", missing, "late tick", stalls) }
        let late = dt.filter { $0 > 1.5 * 1000 / Double(rate) }.count
        func p(_ a: [Double], _ q: Double) -> Double {
            guard !a.isEmpty else { return -1 }
            return a[Int(Double(a.count - 1) * q)]
        }
        print(
            String(
                format:
                    "PACING %@ frames=%d/%d ticks=%d late=%d tickMedian=%.2f tick95=%.2f tickMax=%.2f draw95=%.2f drawMax=%.2f",
                name, unique.count, expected, ticks.count, late, p(dt, 0.5), p(dt, 0.95), p(dt, 1), p(periods, 0.95),
                p(periods, 1)))
    }

    func write(in parent: URL, name: String) throws {
        let out = parent.appendingPathComponent("Frames", isDirectory: true)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        for (time, frame) in pictures {
            try autoreleasepool {
                let rep = NSBitmapImageRep(cgImage: frame)
                let file = out.appendingPathComponent(name + String(format: "-%03d.png", time))
                guard let data = rep.representation(using: .png, properties: [:]) else {
                    throw CheckFailure("picture sample")
                }
                try data.write(to: file)
            }
        }
    }
}

private final class TileReference {
    weak var tile: Picture.Tile?
    init(_ tile: Picture.Tile?) { self.tile = tile }
}

extension Audit {
    func footprint(_ label: String) -> Double {
        var info = task_vm_info()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info>.size / MemoryLayout<integer_t>.size)
        let status = withUnsafeMutablePointer(to: &info) { raw in
            raw.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        let physical = status == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
        print(
            String(
                format: "MEMORY %@ physical=%.1f MiB resident=%.1f MiB", label, physical,
                Double(info.resident_size) / 1_048_576))
        return physical
    }

    func idle(_ label: String) async throws {
        guard let view = deck.output as? StageView else { throw CheckFailure("stage missing") }
        try expect(deck.activity == .idle && !view.ticking, "display link stopped " + label)
        try await pause(350)
        let start = ProcessInfo.processInfo.systemUptime
        let cpu = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
        try await pause(1600)
        let used = Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - cpu) / 1_000_000_000
        let elapsed = ProcessInfo.processInfo.systemUptime - start
        print(String(format: "IDLE %@ percentOfOneCore=%.3f duration=%.2f", label, 100 * used / elapsed, elapsed))
    }

    func instrumentedReplay(_ name: String, channel: Deck.Channel, stride: Int) async throws {
        guard let view = deck.output as? StageView else { throw CheckFailure("no active surface") }
        let probe = FrameProbe()
        probe.sampleEvery = stride
        view.probe = probe
        deck.play(channel)
        let expected = deck.total
        let rate = deck.rate
        let start = ProcessInfo.processInfo.systemUptime
        let cpu = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
        for _ in 0..<500 {
            if deck.activity == .idle { break }
            try await pause(20)
        }
        let used = Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - cpu) / 1_000_000_000
        let elapsed = ProcessInfo.processInfo.systemUptime - start
        print(String(format: "PLAY %@ percentOfOneCore=%.2f duration=%.3f", name, 100 * used / elapsed, elapsed))
        try await pause(130)
        view.probe = nil
        probe.describe(name, expected: expected, rate: rate)
        try expect(deck.activity == .idle && !view.ticking, "playback ends " + name)
        try expect(deck.head.frame == expected - 1, "last frame " + name)
        if stride > 0 {
            try expect(probe.pictures.count >= 5, "captured sequence " + name)
            try probe.write(in: root, name: name)
        }
    }

    func benchmark() async throws {
        try await ready()
        let baseline = footprint("settled")
        try await idle("initial")
        try await instrumentedReplay("source", channel: .source, stride: 15)
        _ = footprint("postSource")
        key("d", 2)
        try await pause(180)
        key("s", 1)
        key("f", 3)
        try await pause(215)
        key("a", 0)
        try await pause(160)
        key("d", 2)
        try await pause(110)
        key(" ", 49)
        try expect(deck.take.hits.count == 5, "five cues recorded")
        try await pause(180)
        try await instrumentedReplay("take", channel: .take, stride: 10)
        try await idle("postPlayback")
        _ = footprint("postTake")
        key("r", 15)
        var samples: [Double] = []
        for i in 0..<5 {
            deck.openDemo("Delivery")
            try await ready()
            try expect(deck.areas.count == 3, "Delivery restored")
            key("a")
            try await pause(35)
            key("r", 15)
            deck.openDemo()
            try await ready()
            try expect(deck.areas.count == 4, "Kinetic restored")
            samples.append(footprint("pair\(i)"))
        }
        if let last = samples.last, let first = samples.first {
            print(String(format: "GROWTH afterWarmup=%.1f fromFresh=%.1f MiB", last - first, last - baseline))
        }
        try await instrumentedReplay("warmed", channel: .source, stride: 0)
        try await idle("final")
        let firstFrame = TileReference(deck.clip?.frames.first?.tiles.first)
        let lastFrame = TileReference(deck.clip?.frames.last?.tiles.last)
        deck.closeClip()
        try await pause(650)
        _ = footprint("unloaded")
        try expect(
            firstFrame.tile == nil && lastFrame.tile == nil && deck.output == nil, "released output and clip tiles")
    }
}
#endif

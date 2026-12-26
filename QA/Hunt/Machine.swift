import AppKit
import Darwin

@MainActor final class FrameProbe {
    var ticks = [Double]()
    var seen = Set<Int>()
    var times = [UInt64]()
    func observe(_ image: CGImage, frame: Int) {
        seen.insert(frame)
        times.append(clockNS())
    }
}
func clockNS() -> UInt64 { clock_gettime_nsec_np(CLOCK_UPTIME_RAW) }
func cpu() -> UInt64 { clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) }
func thread() -> UInt64 { clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) }

// pair.sh adds the timer to both temporary copies of Score.segments for the score run only.
@MainActor enum BarCounter {
    static var calls = 0
    static var nanoseconds: UInt64 = 0

    static func record(since start: UInt64) {
        nanoseconds += thread() - start
        calls += 1
    }
}

func f(_ t: Double) -> String { String(format: "%.3f", t) }
func ms(_ t: UInt64) -> String { f(Double(t) / 1e6) }
func logSeries(_ key: String, _ v: [Double]) {
    let times = v.sorted()
    guard times.count > 0 else { return }
    print(
        key, "n", times.count, "p50", f(times[(times.count - 1) / 2]), "p95",
        f(times[Int(Double(times.count - 1) * 0.95)]), "mean", f(v.reduce(0, +) / Double(v.count)))
}
@MainActor final class Audit {
    let app: KeyspliceApp
    var deck: Deck { app.deck }
    let root: URL
    let env = ProcessInfo.processInfo.environment
    static func run(_ app: KeyspliceApp, path: String) {
        let test = Audit(app, path)
        Task { @MainActor in
            do {
                try await test.go()
                print("PASS")
                app.deck.quitting = true
                NSApp.terminate(nil)
            } catch {
                print("ERROR", error)
                exit(1)
            }
        }
    }
    init(_ app: KeyspliceApp, _ path: String) {
        self.app = app
        root = URL(fileURLWithPath: path, isDirectory: true)
    }
    func pause(_ t: Int) async throws { try await Task.sleep(for: .milliseconds(t)) }
    func ready(_ name: String) async throws {
        let before = clockNS()
        while (deck.loading || deck.output == nil) && deck.problem == nil && clockNS() - before < UInt64(40e9) {
            try await pause(2)
        }
        guard deck.ready, deck.clip?.name == name, deck.output != nil else {
            print("No stage", deck.problem ?? "-", deck.clip?.name ?? "-")
            throw CocoaError(.fileReadUnknown)
        }
    }
    func measure(_ name: String, _ n: Int, _ op: (Int) -> Int) {
        var ns = [Double]()
        var sum = 0
        let a = thread()
        let b = clockNS()
        for i in 0..<n {
            let t = clockNS()
            sum &+= op(i)
            ns.append(Double(clockNS() - t) / 1e3)
        }
        let wall = clockNS() - b
        let used = thread() - a
        print(
            "HANDLER", name, "units us", "avgCPU", f(Double(used) / 1e3 / Double(n)), "totalWallMs", ms(wall),
            "checksum", sum)
        logSeries("p", ns)
    }
    func footprint(_ item: String) {
        var info = task_vm_info_data_t()
        let count = MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.size
        var amount = mach_msg_type_number_t(count)
        let ret = withUnsafeMutablePointer(to: &info) { p in
            p.withMemoryRebound(to: integer_t.self, capacity: count) { q in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), q, &amount)
            }
        }
        if ret == KERN_SUCCESS { print("MEMORY", item, "MiB", f(Double(info.phys_footprint) / 1_048_576)) }
    }

    func edit(_ tag: String) async throws {
        guard let clip = deck.clip else { throw CocoaError(.fileReadUnknown) }
        deck.beginEditing()
        deck.clearAreas()
        try await pause(100)
        let s = clip.size
        guard s.width >= 360, s.height >= 128 else { throw CocoaError(.fileReadUnknown) }
        let n = 150
        var series = [(String, [PixelBox])]()
        if let b = clip.suggestions.max(by: { $0.box.area < $1.box.area })?.box, b.width + 48 < s.width {
            series.append(
                (
                    "largest",
                    (0..<n).map { i in PixelBox(x: i % (s.width - b.width), y: b.y, width: b.width, height: b.height) }
                ))
        }
        series.append(
            (
                "small",
                (0..<n).map { i in
                    PixelBox(
                        x: i * 7 % (s.width / 2), y: i * 5 % (s.height / 2), width: s.width / 4, height: s.height / 3)
                }
            ))
        series.append(
            (
                "draw",
                (0..<n).map { i in
                    PixelBox(
                        x: 10, y: 10, width: max(8, (s.width - 20) * (i + 1) / n),
                        height: max(8, (s.height - 20) * (i + 1) / n))
                }
            ))
        series.append(
            ("large", (0..<n).map { i in PixelBox(x: i, y: i % 20, width: s.width - 158, height: s.height - 24) }))
        for (name, boxes) in series {
            for step in 0..<3 {
                let mark = tag + "-" + name + String(step)
                measure(mark, n) { i in
                    deck.editor?.propose(boxes[i], replacing: 0)
                    guard let b = deck.editor?.selectedBox, b == boxes[i] else { preconditionFailure("edit mismatch") }
                    if let m = deck.draftMovements.first ?? nil {
                        return m.first &+ m.last &+ m.box.x &+ m.box.width &+ m.energy.count
                            &+ Int(m.energy[m.energy.count / 2].bitPattern)
                    }
                    return b.x
                }
                try await pause(70)
            }
        }
        deck.endEditing(apply: false)
    }
    func paint(_ tag: String) async throws {
        let n = 96
        guard let clip = deck.clip, !clip.suggestions.isEmpty else { return }
        let mid = clip.frames.count / 2
        measure(tag + "-seek", n) { i in
            deck.seek(mid - 5 + i / 10)
            return deck.head.frame
        }
        measure(tag + "-step", n) { i in
            deck.seek(mid + (i % 2))
            return deck.head.frame
        }
        measure(tag + "-scrub", n) { i in
            deck.seek((i * 23 + 7) % clip.frames.count)
            return deck.head.frame
        }
        let start = ProcessInfo.processInfo.systemUptime
        for k in deck.areas.indices.reversed() { deck.strike(k, at: start + 0.17 * Double(deck.areas.count - k - 1)) }
        deck.stop()
        deck.seek(min(deck.total - 1, mid))
        measure(tag + "-compare", n) { _ in
            deck.compare()
            return deck.head.frame
        }
        deck.reset()
        try await pause(120)
    }

    func score() async throws {
        guard deck.areas.count == 4 else { throw CocoaError(.fileReadUnknown) }
        for count in [4, 32, 128, 128, 32, 4] {
            deck.reset()
            let start = ProcessInfo.processInfo.systemUptime
            for index in 0..<count {
                deck.strike(index % 4, at: start + Double(index) * 3 / Double(count))
            }
            deck.stop()
            guard deck.take.hits.count == count else { throw CocoaError(.fileReadUnknown) }
            try await pause(160)
            BarCounter.calls = 0
            BarCounter.nanoseconds = 0
            let before = cpu()
            deck.play(.take)
            guard deck.activity == .replay else { throw CocoaError(.fileReadUnknown) }
            for _ in 0..<750 where deck.activity != .idle { try await pause(18) }
            try await pause(95)
            let used = cpu() - before
            guard deck.activity == .idle, deck.head.frame == deck.total - 1, BarCounter.calls > 0 else {
                print("Incomplete timeline replay", count, deck.head.frame, deck.total, BarCounter.calls)
                throw CocoaError(.fileReadUnknown)
            }
            print(
                "SCORE", "hits-\(count)", "calls", BarCounter.calls, "frames", deck.total,
                "threadUS", f(Double(BarCounter.nanoseconds) / 1_000), "cpuMS", ms(used))
        }
    }

    // Memory can stay with the allocator after a movie closes. Check the actual view
    // and a tile from the last movie independently of the process footprint.
    private func closeAndCheck(_ cycle: Int) async throws {
        final class Watch {
            weak var view: StageView?
            weak var tile: Picture.Tile?
        }
        let watch = Watch()
        watch.view = deck.output as? StageView
        watch.tile = deck.clip?.frames.last?.tiles.last
        guard watch.view != nil, watch.tile != nil else { throw CocoaError(.fileReadUnknown) }
        footprint("opened")
        deck.closeClip()
        for (delay, label) in [(360, "360ms"), (2140, "2500ms")] {
            try await pause(delay)
            footprint("closed-" + label)
            var stats = malloc_statistics_t()
            malloc_zone_statistics(nil, &stats)
            print("HEAP", "closed-" + label, "MiB", f(Double(stats.size_in_use) / 1_048_576))
            print("RELEASE", cycle, label, "view", watch.view == nil, "tile", watch.tile == nil)
        }
        guard watch.view == nil, watch.tile == nil, deck.output == nil, deck.clip == nil else {
            throw CocoaError(.fileReadUnknown)
        }
    }

    private func lifetime(_ paths: [String]) async throws {
        let cycles = env["KS_LONG_LIFETIME"] == "1" ? 8 : 3
        for cycle in 1...cycles {
            for path in paths {
                let url = URL(fileURLWithPath: path)
                let name = url.deletingPathExtension().lastPathComponent
                if deck.clip?.name != name {
                    deck.open(url)
                    try await ready(name)
                    try await pause(90)
                }
                deck.play(.source)
                guard deck.activity != .idle else { throw CocoaError(.fileReadUnknown) }
                let expected = deck.total
                for _ in 0..<750 where deck.activity != .idle { try await pause(18) }
                guard deck.activity == .idle, deck.head.frame == expected - 1 else {
                    throw CocoaError(.fileReadUnknown)
                }
                try await pause(100)
            }
            try await closeAndCheck(cycle)
        }
    }

    func go() async throws {
        let pick = env["KS_TASK"] ?? "all"
        let label = env["KS_LABEL"] ?? "base"
        print("BEGIN", label, pick, "pid", getpid())
        try await ready("Kinetic")
        print("READY", label, "processCPUms", ms(cpu()))
        footprint("initial")
        try await pause(260)
        if pick == "score" {
            try await score()
            return
        }
        if pick == "snapshots" {
            try await checkpoints()
            return
        }
        if pick == "idle" {
            for phase in ["idle", "source", "after"] {
                let start = clockNS()
                let c = cpu()
                if phase == "source" { deck.play(.source) }
                try await pause(phase == "source" ? 3200 : 2050)
                let delta = cpu() - c
                let dt = clockNS() - start
                print(
                    "UTIL", phase, "core%", f(100 * Double(delta) / Double(dt)), "windowMS", ms(dt), "cpuMS", ms(delta))
                footprint(phase)
            }
            return
        }
        if pick == "swaps" {
            let count = 5
            for n in 0..<count {
                for name in ["Delivery", "Kinetic"] {
                    let mark = clockNS()
                    let c = cpu()
                    deck.openDemo(name)
                    try await ready(name)
                    print("LOADED", name, n, "wallMS", ms(clockNS() - mark), "cpuMS", ms(cpu() - c))
                    footprint("after-" + name)
                    try await pause(120)
                }
            }
            deck.closeClip()
            try await pause(360)
            footprint("closed")
            return
        }

        let paths = (env["KS_PATHS"] ?? "Keysplice/Resources/Kinetic.mp4").split(separator: "|").map(String.init)
        if pick == "lifetime" {
            try await lifetime(paths)
            return
        }
        for path in paths {
            let url = URL(fileURLWithPath: path)
            let name = url.deletingPathExtension().lastPathComponent
            if deck.clip?.name != name {
                let t = clockNS()
                let u = cpu()
                deck.open(url)
                try await ready(name)
                print("LOADED", name, "wallMS", ms(clockNS() - t), "cpuMS", ms(cpu() - u))
                try await pause(90)
            }
            footprint("ready-" + name)
            if pick == "all" || pick == "paint" { try await paint(name) }
            if pick == "all" || pick == "edit" { try await edit(name) }

            if pick == "source" || pick == "take" || pick == "all" {
                let retimed = pick == "take"
                if retimed {
                    guard let movie = deck.clip, !deck.areas.isEmpty else { throw CocoaError(.fileReadUnknown) }
                    let origin = ProcessInfo.processInfo.systemUptime
                    for (offset, key) in deck.areas.indices.reversed().enumerated() {
                        deck.strike(key, at: origin + Double(offset * 26) / Double(movie.rate))
                    }
                    deck.stop()
                    precondition(deck.take.hits.count == deck.areas.count)
                    try await pause(160)
                }
                guard let view = deck.output as? StageView else { throw CocoaError(.fileReadUnknown) }
                let probe = FrameProbe()
                view.probe = probe
                let c = cpu()
                let before = clockNS()
                deck.play(retimed ? .take : .source)
                precondition(deck.activity != .idle)
                let expected = deck.total
                for _ in 0..<750 where deck.activity != .idle { try await pause(18) }
                guard deck.activity == .idle, deck.head.frame == expected - 1, !probe.ticks.isEmpty else {
                    print("Incomplete playback", name, deck.head.frame, expected, probe.ticks.count)
                    throw CocoaError(.userCancelled)
                }
                try await pause(100)
                print(
                    retimed ? "REPLAY" : "PLAY", name, "indices", probe.seen.count, "of", expected,
                    "elapsedMS", ms(clockNS() - before),
                    "cpuMS", ms(cpu() - c), "ticks", probe.ticks.count)
                logSeries("DRAWms", zip(probe.times.dropFirst(), probe.times).map { Double($0 - $1) / 1e6 })
                view.probe = nil
                if retimed { deck.reset() }
            }
        }
        deck.closeClip()
        try await pause(360)
        footprint("closed")
    }
}

extension Audit {
    static func provideDrop() -> Never { fatalError("This benchmark takes no external inputs.") }
}

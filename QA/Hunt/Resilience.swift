import AVFoundation
import Darwin
import Foundation

func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e6 }
func cpu() -> Double { Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)) / 1e6 }
func f(_ d: Double) -> String { String(format: "%.4f", d) }
func offline() -> Bool {
    let fd = Darwin.socket(AF_INET, SOCK_STREAM, IPPROTO_TCP)
    if fd == -1 { return errno == EPERM }
    defer { Darwin.close(fd) }
    var addr = sockaddr_in()
    addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    addr.sin_family = sa_family_t(AF_INET)
    addr.sin_addr.s_addr = INADDR_LOOPBACK.bigEndian
    let size = socklen_t(addr.sin_len)
    return withUnsafePointer(to: &addr) { p in
        p.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, size) == -1 && errno == EPERM }
    }
}
final class Delay: @unchecked Sendable {
    var count = 0
    var pauseMs = 0.0
    var triggered = 0.0
    // Accessed synchronously on the sole Decoder or Writer operation, inspected after it completes.
    func onTick(_ mode: String, scratch: URL? = nil) {
        count += 1
        switch mode {
        case "stall":
            let t = now()
            usleep(15_000)
            pauseMs += now() - t
        case "cancel":
            if count == 2 {
                triggered = now()
                withUnsafeCurrentTask { $0?.cancel() }
            }
        case "truncate":
            if count == 2, let url = scratch {
                let h = try! FileHandle(forWritingTo: url)
                try! h.truncate(atOffset: 0)
                try! h.close()
                triggered = now()
            }
        default: break
        }
    }
}

@main struct Offline {
    static func main() async throws {
        let here = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        let dir = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let fixtures = URL(fileURLWithPath: CommandLine.arguments[3], isDirectory: true)
        let out = dir.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: false)
        print("Offline dir", out.lastPathComponent)
        let networkBlocked = offline()
        print("offlineBlocked", networkBlocked)
        precondition(networkBlocked)
        let mode = CommandLine.arguments[1]
        let source = here.appendingPathComponent("Keysplice/Resources/Delivery.mp4")
        let bad = URL(string: "https://example.invalid/video.mp4")!
        if mode == "gates" {
            let tooLarge = out.appendingPathComponent("oversize.mp4")
            try Data().write(to: tooLarge, options: .withoutOverwriting)
            let handle = try FileHandle(forWritingTo: tooLarge)
            try handle.truncate(atOffset: 800_000_001)
            try handle.close()
            defer { try? FileManager.default.removeItem(at: tooLarge) }
            let missing = out.appendingPathComponent("absent.mov")
            let partial = out.appendingPathComponent("interrupted.mp4")
            let movie = try Data(contentsOf: source)
            try movie.prefix(64).write(to: partial, options: .withoutOverwriting)
            let long = here.appendingPathComponent("Tests/Fixtures/Long.mp4")
            for (label, url, expected) in [
                ("invalidURL", bad, ClipError.unsupported), ("oversize", tooLarge, .fileLimit),
                ("missing", missing, .cannotRead), ("interrupted", partial, .unreadable), ("long", long, .tooLong),
            ] {
                var wall = [Double]()
                for _ in 0..<11 {
                    let t = now()
                    do {
                        _ = try await Decoder.read(url)
                        fatalError("accepted invalid input")
                    } catch {
                        let elapsed = now() - t
                        // An incomplete header can fail while AVURLAsset is still loading duration.
                        let mediaError = (error as NSError).domain == AVFoundationErrorDomain
                        guard (error as? ClipError) == expected || (label == "interrupted" && mediaError) else {
                            throw error
                        }
                        wall.append(elapsed)
                    }
                }
                let s = wall.sorted()
                print("reject", label, expected, "n", s.count, "p50MS", f(s[s.count / 2]), "maxMS", f(s.last!))
            }
            let clip = try await Decoder.read(source)
            var take = Arrangement(areas: clip.suggestions)
            take.take.strike(0, frame: 0, rate: clip.rate)
            var times = [Double]()
            for _ in 0..<11 {
                let t = now()
                do {
                    try await MovieExport.write(take, clip: clip, to: bad)
                    fatalError("wrote to remote destination")
                } catch MovieExport.Failure.invalid { times.append(now() - t) }
            }
            print(
                "reject", "remoteExport", "invalid", "n", times.count, "p50MS", f(times.sorted()[5]), "maxMS",
                f(times.max()!))
        }
        if mode == "pipeline" {
            for i in 0..<3 {
                let start = now()
                let c = cpu()
                let study = try await Decoder.read(source)
                let read = now() - start
                let cr = cpu() - c
                precondition(study.suggestions.count == 3)
                var take = Arrangement(areas: study.suggestions)
                for (key, t) in [(2, 0), (1, 29), (0, 61)] { take.take.strike(key, frame: t, rate: study.rate) }
                let state = take
                let name = out.appendingPathComponent("round\(i).mp4")
                let cw = cpu()
                let w = now()
                try await MovieExport.write(state, clip: study, to: name)
                let write = now() - w
                let used = cpu() - cw
                let r = now()
                let replay = try await Decoder.read(name)
                let second = now() - r
                let cues = replay.suggestions.map(\.first)
                precondition(replay.frames.count == 116 && replay.size == study.size && cues == [61, 29, 0])
                print(
                    "pipeline", i, "openMS", f(read), "cpuMS", f(cr), "writeMS", f(write), "cpuMS", f(used), "reopenMS",
                    f(second), "frames", replay.frames.count, "cues", cues)
                let cancelURL = out.appendingPathComponent("cancelled\(i).mp4")
                let delay = Delay()
                let task = Task.detached(priority: .userInitiated) {
                    try await MovieExport.write(state, clip: study, to: cancelURL) { _ in delay.onTick("cancel") }
                }
                do {
                    try await task.value
                    fatalError("write ignored cancellation")
                } catch is CancellationError {
                    precondition(!FileManager.default.fileExists(atPath: cancelURL.path))
                    let names = try FileManager.default.contentsOfDirectory(atPath: out.path)
                    precondition(!names.contains(where: { $0.hasPrefix(".keysplice-") }))
                    print("cancelledWrite", i, "afterMS", f(now() - delay.triggered), "artifacts", 0)
                }
            }
        }
        if mode == "loss" {
            let dense = fixtures.appendingPathComponent("dense.mp4")
            let noise = fixtures.appendingPathComponent("noise.mp4")
            for i in 0..<3 {
                let scratch = out.appendingPathComponent("scratch\(i).mp4")
                try FileManager.default.copyItem(at: dense, to: scratch)
                for (behavior, url) in [("cancel", dense), ("truncate", scratch), ("limit", noise)] {
                    let progress = Delay()
                    let start = now()
                    let task = Task.detached(priority: .userInitiated) {
                        try await Decoder.read(url) { _ in progress.onTick(behavior, scratch: scratch) }
                    }
                    do {
                        _ = try await task.value
                        fatalError("Accepted \(behavior) input")
                    } catch {
                        let end = now()
                        let result =
                            error is CancellationError
                            ? "cancelled" : String(describing: (error as? ClipError) ?? .unreadable)
                        let expected = ["cancel": "cancelled", "truncate": "unreadable", "limit": "tooLarge"]
                        precondition(result == expected[behavior], "Unexpected \(behavior) result \(result)")
                        if behavior != "limit" { precondition(progress.triggered > 0) }
                        print(
                            "failed", behavior, result, "n", i, "callbacks", progress.count, "afterMS",
                            progress.triggered == 0 ? "-" : f(end - progress.triggered), "wallMS", f(end - start))
                    }
                }
            }
        }
        if mode == "slow" {
            for i in 0..<4 {
                for behavior in i % 2 == 0 ? ["plain", "stall"] : ["stall", "plain"] {
                    let ticks = Delay()
                    let a = now()
                    let c = cpu()
                    let task = Task.detached(priority: .userInitiated) {
                        try await Decoder.read(source) { _ in ticks.onTick(behavior) }
                    }
                    let clip = try await task.value
                    print(
                        "slow", behavior, "i", i, "wallMS", f(now() - a), "cpuMS", f(cpu() - c), "delayMS",
                        f(ticks.pauseMs), "progress", ticks.count, "frames", clip.frames.count, "cues",
                        clip.suggestions.map(\.first))
                    precondition(clip.frames.count == 158 && clip.suggestions.map(\.first) == [9, 29, 104])
                }
            }
        }
        print("done", mode)
    }
}

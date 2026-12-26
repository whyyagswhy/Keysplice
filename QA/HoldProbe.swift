import CryptoKit
import Darwin
import Foundation

/// Run the same file through both optimized decoders. The clock stops before inspection.
/// See HoldProbe.md for the fixture, build and comparison commands.
@main enum HoldProbe {
    static func main() async throws {
        for path in CommandLine.arguments.dropFirst() {
            try await measure(URL(fileURLWithPath: path))
        }
    }

    static func measure(_ url: URL) async throws {
        let start = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)
        let cpuStart = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)
        let clip = try await Decoder.read(url)
        let cpu = clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID) - cpuStart
        let wall = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) - start

        // All pictures stay alive until the check ends. Count separate tile-list buffers.
        let lists = Set(
            clip.frames.map { frame in
                frame.tiles.withUnsafeBufferPointer { UInt(bitPattern: $0.baseAddress) }
            })
        let payload = clip.frames.reduce(0) { $0 + $1.byteCount }
        let cues = clip.suggestions.map { "\($0.first)-\($0.last)" }.joined(separator: ",")
        let signature = ProcessInfo.processInfo.environment["VERIFY"] == "1" ? digest(clip) : "-"
        print(
            url.lastPathComponent,
            String(format: "wall_ms=%.3f cpu_ms=%.3f", Double(wall) / 1e6, Double(cpu) / 1e6),
            "frames=\(clip.frames.count) lists=\(lists.count) payload=\(payload) cues=\(cues) digest=\(signature)")
    }

    /// Add the complete timeline in order. Number tile objects by first occurrence to
    /// avoid hashing a long run of identical bytes over and over.
    static func digest(_ clip: Clip) -> String {
        var hasher = SHA256()
        var known: [ObjectIdentifier: UInt32] = [:]
        hasher.update(data: Data("\(clip.size.label)@\(clip.rate)".utf8))
        for picture in clip.frames {
            var ids: [UInt32] = []
            for tile in picture.tiles {
                let key = ObjectIdentifier(tile)
                if known[key] == nil {
                    known[key] = UInt32(known.count)
                    hasher.update(data: SHA256.hash(data: tile.bytes).withUnsafeBytes { Data($0) })
                }
                ids.append(known[key]!)
            }
            ids.withUnsafeBytes { hasher.update(bufferPointer: $0) }
        }
        for area in clip.suggestions {
            let b = area.box
            hasher.update(data: Data("\(b.x),\(b.y),\(b.width),\(b.height),\(area.first),\(area.last)".utf8))
            area.energy.withUnsafeBytes { hasher.update(bufferPointer: $0) }
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

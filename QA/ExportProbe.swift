import CoreGraphics
import Foundation

@main enum ExportProbe {
    static func main() async throws {
        let clip = try await Decoder.read(URL(fileURLWithPath: "Keysplice/Resources/Kinetic.mp4"))
        var state = Arrangement(areas: clip.suggestions)
        for (key, f) in [(2, 0), (0, 11), (3, 11), (1, 18), (2, 35)] {
            state.take.strike(key, frame: f, rate: clip.rate)
        }
        let output = URL(fileURLWithPath: ".work/proof-\(UUID().uuidString.prefix(8)).mp4")
        try await MovieExport.write(state, clip: clip, to: output)
        print(output.path)
        print(TimingSheet.text(for: state, clip: clip))
        let result = try await Decoder.read(output)
        let expectedFrames = state.take.end(state.areas, rate: clip.rate)
        precondition(expectedFrames == result.frames.count)
        precondition(result.rate == clip.rate && result.size == clip.size)
        let preview = Painter(clip)
        let written = Painter(result)
        var worst = 0.0
        for i in 0..<expectedFrames {
            autoreleasepool {
                let a = preview.composite(state, at: i)!.dataProvider!.data!
                let b = written.source(at: i)!.dataProvider!.data!
                let p = CFDataGetBytePtr(a)!
                let q = CFDataGetBytePtr(b)!
                var error = 0
                var count = 0
                for j in stride(from: 0, to: CFDataGetLength(a), by: 4 * 17) {
                    error +=
                        abs(Int(p[j]) - Int(q[j])) + abs(Int(p[j + 1]) - Int(q[j + 1]))
                        + abs(Int(p[j + 2]) - Int(q[j + 2]))
                    count += 3
                }
                worst = max(worst, Double(error) / Double(count))
            }
        }
        print("Checked", expectedFrames, "frames. Worst mean absolute RGB channel error", worst)
        precondition(worst < 9)
        do {
            try await MovieExport.write(state, clip: clip, to: output)
            preconditionFailure("The second export overwrote the first movie.")
        } catch MovieExport.Failure.exists { print("Refused to replace an existing file") }
    }
}

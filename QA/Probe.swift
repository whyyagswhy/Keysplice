import Foundation

@main enum Probe {
    static func main() async {
        for file in CommandLine.arguments.dropFirst() {
            do {
                let start = ProcessInfo.processInfo.systemUptime
                let clip = try await Decoder.read(URL(fileURLWithPath: file))
                let size = clip.frames.reduce(0) { $0 + $1.byteCount }
                print(
                    clip.name, clip.size, clip.rate, clip.frames.count, Double(size) / 1_048_576, "MiB, read",
                    ProcessInfo.processInfo.systemUptime - start)
                for t in clip.suggestions { print(t.box, t.first, t.last) }
                let render = ProcessInfo.processInfo.systemUptime
                var count = 0
                for frame in clip.frames {
                    autoreleasepool {
                        if frame.makeImage(clip.size) != nil { count += 1 }
                    }
                }
                print(count, "decompress", ProcessInfo.processInfo.systemUptime - render)
            } catch {
                print(file, error.localizedDescription)
            }
        }
    }
}

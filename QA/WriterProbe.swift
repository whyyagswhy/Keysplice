import AVFoundation
import OSLog

/// Feed one cleared buffer to AVAssetWriter for every frame. This lets us
/// test cancellation without a player, input movie, compositor or Swift task cancellation.
@main enum WriterProbe {
    static func main() async throws {
        let logger = Logger(subsystem: "studio.keysplice.probe", category: "writer")
        print("writer probe", getpid())
        let dir = URL(fileURLWithPath: ".work/writer-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        for (index, limit) in [0, 1, 3, 12, 30, 75, 100, 24, 80, 120, 600].enumerated() {
            let file = dir.appendingPathComponent("\(index).mp4")
            let writer = try AVAssetWriter(outputURL: file, fileType: .mp4)
            let settings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 1536, AVVideoHeightKey: 576,
            ]
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: input,
                sourcePixelBufferAttributes: [
                    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                    kCVPixelBufferWidthKey as String: 1536, kCVPixelBufferHeightKey as String: 576,
                ])
            writer.add(input)
            precondition(writer.startWriting())
            writer.startSession(atSourceTime: .zero)
            var pixel: CVPixelBuffer?
            precondition(CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pixel) == kCVReturnSuccess)
            let buffer = pixel!
            CVPixelBufferLockBaseAddress(buffer, [])
            memset(CVPixelBufferGetBaseAddress(buffer)!, 0, CVPixelBufferGetDataSize(buffer))
            CVPixelBufferUnlockBaseAddress(buffer, [])
            for frame in 0..<limit {
                while !input.isReadyForMoreMediaData {
                    precondition(writer.status == .writing)
                    try await Task.sleep(for: .milliseconds(2))
                }
                precondition(adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(frame), timescale: 60)))
            }
            if limit == 600 {
                logger.notice("Finishing control \(limit)")
                input.markAsFinished()
                writer.endSession(atSourceTime: CMTime(value: Int64(limit), timescale: 60))
                await writer.finishWriting()
                precondition(writer.status == .completed)
                logger.notice("Finished control \(limit)")
            } else {
                logger.notice("Cancelling \(limit)")
                writer.cancelWriting()
                precondition(writer.status == .cancelled)
                logger.notice("Cancelled \(limit)")
            }
            print("OK", limit)
            try await Task.sleep(for: .milliseconds(110))
        }
    }
}

import AVFoundation
import Foundation

/// Write to a temporary file beside the chosen destination. Move it into place only
/// after the movie is complete. The move fails if a file already has that name.
enum MovieExport {
    enum Failure: LocalizedError {
        case exists, invalid, timeout, empty
        var errorDescription: String? {
            switch self {
            case .exists: "A file with that name already exists. Choose a different name."
            case .invalid: "Save the file as an MP4 in a folder on your Mac."
            case .timeout: "The export took too long. Try a shorter clip or a different folder on your Mac."
            case .empty: "Play at least one movement before exporting."
            }
        }
    }

    static func write(
        _ state: Arrangement, clip: Clip, to destination: URL,
        progress: @Sendable (Double) -> Void = { _ in }
    ) async throws {
        try Task.checkCancellation()
        let count = state.take.end(state.areas, rate: clip.rate)
        guard count > 0 else { throw Failure.empty }
        guard destination.isFileURL, destination.pathExtension.lowercased() == "mp4" else { throw Failure.invalid }
        guard !FileManager.default.fileExists(atPath: destination.path) else { throw Failure.exists }
        let permission = destination.startAccessingSecurityScopedResource()
        defer { if permission { destination.stopAccessingSecurityScopedResource() } }
        let temp = destination.deletingLastPathComponent().appendingPathComponent(".keysplice-\(UUID().uuidString).mp4")
        let writer = try AVAssetWriter(outputURL: temp, fileType: .mp4)
        var moved = false
        defer {
            if !moved {
                if writer.status == .writing { writer.cancelWriting() }
                try? FileManager.default.removeItem(at: temp)
            }
        }
        let size = clip.size
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size.width, AVVideoHeightKey: size.height,
            // Avoid an untagged matrix. Some players otherwise switch to SD coefficients
            // for small portrait movies although the encoder used HD coefficients.
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
            ],
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: max(1_200_000, min(20_000_000, size.pixels * clip.rate / 4)),
                AVVideoExpectedSourceFrameRateKey: clip.rate,
                AVVideoMaxKeyFrameIntervalKey: clip.rate,
            ],
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: size.width,
                kCVPixelBufferHeightKey as String: size.height,
            ])
        guard writer.canAdd(input) else { throw ClipError.writing }
        writer.add(input)
        try Task.checkCancellation()
        guard writer.startWriting() else { throw ClipError.writing }
        writer.startSession(atSourceTime: .zero)
        guard let pool = adaptor.pixelBufferPool else { throw ClipError.writing }
        let painter = Painter(clip)
        let until = ProcessInfo.processInfo.systemUptime + 90
        for frame in 0..<count {
            try Task.checkCancellation()
            while !input.isReadyForMoreMediaData {
                guard writer.status == .writing else { throw ClipError.writing }
                if ProcessInfo.processInfo.systemUptime > until { throw Failure.timeout }
                try await Task.sleep(for: .milliseconds(3))
            }
            try Task.checkCancellation()
            try autoreleasepool {
                var buffer: CVPixelBuffer?
                guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer,
                    let image = painter.composite(state, at: frame)
                else { throw ClipError.writing }
                try paint(image, to: buffer, size: size)
                let time = CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(clip.rate))
                guard adaptor.append(buffer, withPresentationTime: time) else { throw ClipError.writing }
            }
            if frame.isMultiple(of: 4) { progress(Double(frame + 1) / Double(count)) }
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(count), timescale: CMTimeScale(clip.rate)))
        await writer.finishWriting()
        try Task.checkCancellation()
        guard writer.status == .completed else { throw ClipError.writing }
        try FileManager.default.moveItem(at: temp, to: destination)
        moved = true
    }

    private static func paint(_ image: CGImage, to buffer: CVPixelBuffer, size: PixelSize) throws {
        guard CVPixelBufferLockBaseAddress(buffer, []) == kCVReturnSuccess else { throw ClipError.writing }
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let dst = CVPixelBufferGetBaseAddress(buffer),
            let source = image.dataProvider?.data,
            let bytes = CFDataGetBytePtr(source),
            CFDataGetLength(source) >= size.pixels * 4
        else { throw ClipError.writing }
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        for line in 0..<size.height {
            memcpy(dst.advanced(by: line * stride), bytes.advanced(by: line * size.width * 4), size.width * 4)
        }
    }
}

enum TimingSheet {
    static func text(for arrangement: Arrangement, clip: Clip) -> String {
        func ms(_ frames: Int) -> String {
            String(Int((Double(frames) * 1000 / Double(clip.rate)).rounded())) + " ms"
        }
        let total = arrangement.take.end(arrangement.areas, rate: clip.rate)
        let name = clip.url.lastPathComponent.components(separatedBy: .newlines).joined(separator: " ")
        var lines = [
            "Keysplice · \(name)",
            "Source \(clip.original.label) px · Preview \(clip.size.label) px at \(clip.rate) fps · Take \(ms(total)) (\(total) frames)",
            "Each box gives x, y, width and height in source pixels, measured from the top left. Frames start at 0.",
            "",
        ]
        for (i, area) in arrangement.areas.enumerated() {
            let b = area.box.scaled(from: clip.size, to: clip.original)
            let name = Keys.names[i]
            let hits = arrangement.take.hits.filter { $0.area == i }
            let proposed = hits.map { ms($0.frame) }.joined(separator: ", ")
            let starts = hits.isEmpty ? "Unplayed. Stays on the first frame." : "Start at " + proposed
            lines.append("\(name)  (\(b.x), \(b.y), \(b.width), \(b.height))")
            lines.append("  Source \(ms(area.first)) to \(ms(area.last + 1)) · \(starts)")
        }
        func column(_ value: String, _ width: Int) -> String {
            String(repeating: " ", count: max(0, width - value.count)) + value
        }
        func row(_ time: String, _ key: String, _ change: String, _ frame: String) -> String {
            column(time, 8) + "   " + key + "   " + column(change, 9) + "   " + column(frame, 5)
        }
        lines += [
            "", "Cue order", "Change compares each tap with that key's first cue in the original. Earlier taps show a minus sign, later ones a plus.",
            row("Time", "Key", "Change", "Frame"),
        ]
        for hit in arrangement.take.hits {
            let relative = hit.frame - arrangement.areas[hit.area].first
            let sign = relative > 0 ? "+" : ""
            lines.append(row(ms(hit.frame), " \(Keys.names[hit.area]) ", sign + ms(relative), String(hit.frame)))
        }
        lines += ["", "Tap the same key again to restart that part. Each part holds its last frame, or its first if you never play it."]
        return lines.joined(separator: "\n")
    }
}

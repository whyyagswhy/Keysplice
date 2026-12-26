import AVFoundation
import Accelerate
import Compression
import CoreImage

/// One worker reads a local movie one pixel buffer at a time. It keeps the URL only for the read.
enum Decoder {
    static let durationLimit = 8.0
    static let payloadLimit = 192 * 1024 * 1024

    static func read(_ url: URL, progress: @Sendable (Double) -> Void = { _ in }) async throws -> Clip {
        try Task.checkCancellation()
        guard url.isFileURL, ["mov", "mp4", "m4v"].contains(url.pathExtension.lowercased()) else {
            throw ClipError.unsupported
        }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard FileManager.default.isReadableFile(atPath: url.path),
            let metadata = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
            metadata.isRegularFile == true
        else { throw ClipError.cannotRead }
        guard (metadata.fileSize ?? 0) <= 800_000_000 else { throw ClipError.fileLimit }
        // Read only self-contained local movies. Never follow a network reference inside a movie.
        let asset = AVURLAsset(
            url: url,
            options: [
                AVURLAssetReferenceRestrictionsKey:
                    AVAssetReferenceRestrictions.forbidAll.rawValue
            ])
        try Task.checkCancellation()
        let duration = try await asset.load(.duration).seconds
        try Task.checkCancellation()
        guard duration.isFinite, duration > 0 else { throw ClipError.unreadable }
        guard duration <= durationLimit + 0.001 else { throw ClipError.tooLong }
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw ClipError.noVideo }
        let (natural, transform, nominal) = try await track.load(.naturalSize, .preferredTransform, .nominalFrameRate)
        let rotated = CGRect(origin: .zero, size: natural).applying(transform).standardized
        for edge in [natural.width, natural.height, rotated.width, rotated.height] {
            guard edge.isFinite, (32...5120).contains(edge) else { throw ClipError.unusableSize }
        }
        try Task.checkCancellation()
        let original = PixelSize(width: Int(rotated.width.rounded()), height: Int(rotated.height.rounded()))
        let size = original.workingSize()
        let rate = nominal.isFinite && nominal >= 10 ? Int(min(60, nominal.rounded())) : 30
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(
            track: track,
            outputSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ])
        output.alwaysCopiesSampleData = false
        guard reader.canAdd(output) else { throw ClipError.unreadable }
        reader.add(output)
        guard reader.startReading() else { throw ClipError.unreadable }
        defer { if reader.status == .reading { reader.cancelReading() } }
        var bank = FrameBank(size: size, transform: transform, rate: rate)
        let start = ProcessInfo.processInfo.systemUptime
        var samples = 0
        while let sample = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            try autoreleasepool {
                samples += 1
                guard samples <= 1920 else { throw ClipError.tooLarge }
                guard ProcessInfo.processInfo.systemUptime - start < 30 else { throw ClipError.timeout }
                if let px = sample.imageBuffer {
                    try bank.ingest(px, time: sample.presentationTimeStamp.seconds)
                }
            }
            if samples.isMultiple(of: 6) { progress(min(0.99, Double(bank.frames.count) / (duration * Double(rate)))) }
        }
        try Task.checkCancellation()
        guard reader.status == .completed else { throw ClipError.unreadable }
        guard bank.frames.count >= 2 else { throw ClipError.tooShort }
        let suggestions = bank.field.suggestions()
        return Clip(
            url: url, size: size, original: original, rate: rate, frames: bank.frames,
            field: bank.field, suggestions: suggestions)
    }
}

private final class Scratch {
    let compression = UnsafeMutableRawPointer.allocate(
        byteCount: max(1, compression_encode_scratch_buffer_size(COMPRESSION_LZ4)),
        alignment: 64)
    let image: UnsafeMutableRawPointer
    let encoder: TileEncoder
    lazy var context = CIContext(options: [.cacheIntermediates: false, .workingColorSpace: NSNull()])

    init(_ size: PixelSize) {
        encoder = TileEncoder(size)
        image = .allocate(byteCount: size.pixels * 4, alignment: 64)
    }

    deinit {
        compression.deallocate()
        image.deallocate()
    }
}

/// Keeps decoded pictures and motion samples on the same timeline, including holds.
struct FrameBank {
    let size: PixelSize
    let transform: CGAffineTransform
    let rate: Int
    private(set) var field: MotionField
    private(set) var frames = [Picture]()
    private var firstTime: Double?
    private var stored = 0
    private let scratch: Scratch

    init(size: PixelSize, transform: CGAffineTransform, rate: Int) {
        self.size = size
        self.transform = transform
        self.rate = rate
        self.field = MotionField(size: size)
        scratch = Scratch(size)
    }

    mutating func ingest(_ pixel: CVPixelBuffer, time: Double) throws {
        guard time.isFinite else { throw ClipError.unreadable }
        if firstTime == nil { firstTime = time }
        let elapsed = time - (firstTime ?? time)
        guard elapsed >= -0.01 && elapsed <= Decoder.durationLimit + 0.05 else { throw ClipError.tooLong }
        let index = Int((elapsed * Double(rate)).rounded())
        guard index >= frames.count, index < Int(Decoder.durationLimit) * rate else { return }
        // Variable-frame-rate screen recordings can have long identical holds.
        while frames.count < index, let previous = frames.last {
            frames.append(previous)
            field.repeatPrevious()
        }
        guard CVPixelBufferGetWidth(pixel) <= 5120, CVPixelBufferGetHeight(pixel) <= 5120 else {
            throw ClipError.unusableSize
        }
        if transform.isIdentity {
            guard CVPixelBufferLockBaseAddress(pixel, .readOnly) == kCVReturnSuccess else { throw ClipError.unreadable }
            defer { CVPixelBufferUnlockBaseAddress(pixel, .readOnly) }
            guard let source = CVPixelBufferGetBaseAddress(pixel) else { throw ClipError.unreadable }
            let stride = CVPixelBufferGetBytesPerRow(pixel)
            if CVPixelBufferGetWidth(pixel) == size.width && CVPixelBufferGetHeight(pixel) == size.height
                && stride == size.width * 4
            {
                try store(source)
                return
            }
            var input = vImage_Buffer(
                data: source, height: vImagePixelCount(CVPixelBufferGetHeight(pixel)),
                width: vImagePixelCount(CVPixelBufferGetWidth(pixel)), rowBytes: stride)
            var output = vImage_Buffer(
                data: scratch.image, height: vImagePixelCount(size.height),
                width: vImagePixelCount(size.width), rowBytes: size.width * 4)
            guard vImageScale_ARGB8888(&input, &output, nil, vImage_Flags(kvImageDoNotTile)) == kvImageNoError
            else { throw ClipError.unreadable }
        } else {
            // The track counts rows from the top and Core Image counts from the bottom.
            // Reflect vertically on both sides of the linear transform. Moving the
            // result to the origin below also handles the offset from a quarter turn.
            let adjusted = CGAffineTransform(
                a: transform.a, b: -transform.b, c: -transform.c,
                d: transform.d, tx: 0, ty: 0)
            let image = CIImage(cvPixelBuffer: pixel, options: [.colorSpace: NSNull()]).transformed(by: adjusted)
            guard image.extent.width.isFinite, image.extent.height.isFinite,
                image.extent.width > 0, image.extent.height > 0
            else { throw ClipError.unusableSize }
            let origin = image.extent.origin
            let normalized = image.transformed(by: .init(translationX: -origin.x, y: -origin.y))
                .transformed(
                    by: .init(
                        scaleX: CGFloat(size.width) / image.extent.width,
                        y: CGFloat(size.height) / image.extent.height))
            scratch.context.render(
                normalized, toBitmap: scratch.image, rowBytes: size.width * 4,
                bounds: size.rect, format: .BGRA8, colorSpace: nil)
        }
        try store(scratch.image)
    }

    private mutating func store(_ data: UnsafeMutableRawPointer) throws {
        let frame = scratch.encoder.store(data, scratch: scratch.compression)
        stored += frame.byteCount
        guard stored <= Decoder.payloadLimit else { throw ClipError.tooLarge }
        if frame.byteCount == 0 {
            // Exact repeat at ingest. Retain a time slot and a zero motion sample.
            field.repeatPrevious()
        } else {
            try field.append(data, rowBytes: size.width * 4)
        }
        frames.append(frame)
    }
}

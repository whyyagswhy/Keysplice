import Compression
import XCTest

final class GeometryTests: XCTestCase {
    let size = PixelSize(width: 120, height: 80)
    let first = PixelBox(x: 10, y: 10, width: 30, height: 40)
    let second = PixelBox(x: 40, y: 10, width: 30, height: 40)

    func testLabelsUseCommonBaselineWithoutLosingStackedAreas() {
        let size = CGSize(width: 725, height: 254)
        let regular = [CGRect(x: 53, y: 35, width: 90, height: 100), CGRect(x: 190, y: 26, width: 84, height: 120)]
        let row = GuidePlacement.centers(regular, in: size)
        XCTAssertEqual(row, [CGPoint(x: 98, y: 165), CGPoint(x: 232, y: 165)])
        let tricky = [
            CGRect(x: 3, y: 4, width: 119, height: 81), CGRect(x: 3, y: 122, width: 119, height: 84),
            CGRect(x: 200, y: 1, width: 100, height: 236), CGRect(x: 457, y: 3, width: 87, height: 76),
        ]
        let labels = GuidePlacement.centers(tricky, in: size)
        XCTAssertEqual(labels.count, 4)
        XCTAssertNotEqual(labels[0], labels[1])
        for point in labels {
            let footprint = CGRect(x: point.x - 15, y: point.y - 12, width: 30, height: 24)
            XCTAssertTrue(CGRect(origin: .zero, size: size).contains(footprint))
            XCTAssertFalse(tricky.contains(where: { $0.intersects(footprint) }))
        }
    }

    func testLabelsRespectPictureMarginsAndThinControls() {
        let stage = CGSize(width: 1000, height: 360)
        let movie = CGRect(x: 410, y: 0, width: 180, height: 360)
        let right = CGRect(x: 500, y: 180, width: 90, height: 180)
        let left = CGRect(x: 410, y: 180, width: 90, height: 180)
        let narrow = GuidePlacement.centers([right, left], in: stage, image: movie)
        XCTAssertEqual(narrow, [CGPoint(x: 614, y: 270), CGPoint(x: 386, y: 270)])
        let objects = [
            CGRect(x: 20, y: 39, width: 160, height: 210), CGRect(x: 210, y: 202, width: 400, height: 10),
            CGRect(x: 750, y: 55, width: 190, height: 168),
        ]
        let row = GuidePlacement.centers(objects, in: stage)
        XCTAssertEqual(row.map(\.y), [268, 268, 268])
    }

    func testConcentratedLabelsDoNotCollideEvenAtCorners() {
        let bounds = CGRect(x: 0, y: 0, width: 660, height: 216)
        for top in [0, 100, 200] {
            for left in [0, 305, 627] {
                let marks = (0..<4).map { i in CGRect(x: left + i * 8, y: top, width: 7, height: 8) }
                let points = GuidePlacement.centers(marks, in: bounds.size)
                XCTAssertEqual(points.count, 4)
                var accepted: [CGRect] = []
                for point in points {
                    let tag = CGRect(x: point.x - 15, y: point.y - 12, width: 30, height: 24)
                    XCTAssertTrue(bounds.contains(tag))
                    XCTAssertFalse(accepted.contains(where: { $0.intersects(tag) }))
                    accepted.append(tag)
                }
            }
        }
    }

    func testSpokenLocationsFollowDisplayOrientation() {
        let size = PixelSize(width: 960, height: 540)
        XCTAssertEqual(PixelBox(x: 500, y: 40, width: 63, height: 70).position(in: size), "top center")
        XCTAssertEqual(PixelBox(x: 760, y: 420, width: 120, height: 50).position(in: size), "bottom right")
        XCTAssertEqual(PixelBox(x: 460, y: 200, width: 130, height: 100).position(in: size), "center")
    }

    func testHalfOpenIntersectionAndClipping() {
        XCTAssertFalse(first.intersects(second))
        XCTAssertTrue(first.expanded(by: 1, in: size).intersects(second))
        XCTAssertEqual(first.union(second), PixelBox(x: 10, y: 10, width: 60, height: 40))
        XCTAssertEqual(first.expanded(by: 130, in: size), PixelBox(x: 0, y: 0, width: 120, height: 80))
        XCTAssertFalse(PixelBox(x: 0, y: 0, width: 0, height: 1).isInside(size))
    }

    func testDisplayAndSourceCoordinates() {
        let window = CGRect(x: 15, y: 50, width: 480, height: 640)
        let fitted = size.fit(in: window)
        XCTAssertEqual(fitted, CGRect(x: 15, y: 210, width: 480, height: 320))
        XCTAssertEqual(first.displayed(in: fitted, canvas: size), CGRect(x: 55, y: 250, width: 120, height: 160))
        let output = PixelSize(width: 317, height: 197)
        XCTAssertEqual(first.scaled(from: size, to: output).right, second.scaled(from: size, to: output).x)
        XCTAssertEqual(PixelBox(x: 0, y: 0, width: 120, height: 80).scaled(from: size, to: output).area, output.pixels)
    }

    func testRasterBoundsForPortraitPanoramicOddAndRetina() {
        for w in stride(from: 32, through: 5120, by: 33) {
            for h in stride(from: 32, through: 5120, by: 107) {
                let original = PixelSize(width: w, height: h)
                let s = original.workingSize()
                XCTAssertTrue(s.width > 0 && s.height > 0)
                XCTAssertLessThanOrEqual(s.width, min(1800, w))
                XCTAssertLessThanOrEqual(s.height, min(1800, h))
                XCTAssertLessThanOrEqual(s.pixels, 1_440_000)
                XCTAssertTrue(s.width.isMultiple(of: 2) && s.height.isMultiple(of: 2))
                XCTAssertEqual(s.workingSize(), s)
            }
        }
    }

    func testEditorSelectionOverlapAndResize() {
        var draft = AreaDraft(size: size, boxes: [first, second])
        draft.nudge(dx: 1, dy: 0, resize: false)
        XCTAssertNotNil(draft.message)
        XCTAssertEqual(draft.boxes, [first, second])
        draft.select(1)
        draft.nudge(dx: 500, dy: 500, resize: false)
        XCTAssertEqual(draft.selectedBox?.right, 120)
        XCTAssertEqual(draft.selectedBox?.bottom, 80)
        draft.nudge(dx: -400, dy: -400, resize: true)
        XCTAssertEqual(draft.selectedBox?.area, 64)
        draft.removeSelected()
        XCTAssertEqual(draft.selected, 0)
        draft.select(9)
        XCTAssertEqual(draft.selectedBox, first)
        draft.removeSelected()
        XCTAssertNil(draft.selected)
        draft.removeSelected()
        XCTAssertTrue(draft.boxes.isEmpty)
    }

    func testEditorAddsDisjointRegionsAndRejectsImpossibleOnes() {
        var draft = AreaDraft(size: size, boxes: [])
        for _ in 0...5 { draft.add() }
        XCTAssertEqual(draft.boxes.count, 4)
        for (i, box) in draft.boxes.enumerated() {
            XCTAssertTrue(box.isInside(size))
            for other in draft.boxes.dropFirst(i + 1) { XCTAssertFalse(other.intersects(box)) }
        }
        let old = draft.boxes
        draft.propose(PixelBox(x: 0, y: 0, width: 3, height: 8))
        XCTAssertEqual(draft.boxes, old)
        XCTAssertNotNil(draft.message)
        draft = AreaDraft(size: size, boxes: [PixelBox(x: 0, y: 0, width: 120, height: 80)])
        draft.add()
        XCTAssertNotNil(draft.message)
        XCTAssertEqual(draft.boxes.count, 1)
    }
}

final class HeldRasterTests: XCTestCase {
    func testOneByteChangeBreaksAHoldIncludingAcrossTileBoundaries() throws {
        let size = PixelSize(width: 131, height: 135)
        let encoder = TileEncoder(size)
        let scratch = UnsafeMutableRawPointer.allocate(
            byteCount: max(1, compression_encode_scratch_buffer_size(COMPRESSION_LZ4)), alignment: 64)
        defer { scratch.deallocate() }
        var pixels = Data(repeating: 0, count: size.pixels * 4)
        func store() -> Picture { pixels.withUnsafeBytes { encoder.store($0.baseAddress!, scratch: scratch) } }
        func checkHold(_ picture: Picture) throws {
            XCTAssertGreaterThan(picture.byteCount, 0)
            let held = store()
            XCTAssertEqual(held.byteCount, 0)
            held.tiles.withUnsafeBufferPointer { current in
                picture.tiles.withUnsafeBufferPointer { prior in
                    XCTAssertEqual(current.baseAddress, prior.baseAddress)
                }
            }
            let bytes = try XCTUnwrap(held.makeImage(size)?.dataProvider?.data) as Data
            XCTAssertEqual(bytes, pixels)
        }
        let original = store()
        try checkHold(original)
        for offset in [0, 64 * 4, 64 * size.width * 4, pixels.count - 1] {
            pixels[offset] ^= 1
            try checkHold(store())
            pixels[offset] ^= 1
            try checkHold(store())
        }
        pixels[0] ^= 1
        pixels[pixels.count - 1] ^= 1
        try checkHold(store())
        pixels.resetBytes(in: 0..<pixels.count)
        XCTAssertEqual(try XCTUnwrap(original.makeImage(size)?.dataProvider?.data) as Data, pixels)
    }

    @MainActor func testRasterHoldsKeepSamplePositionsAndShareTileLists() async throws {
        func fixture(_ name: String) throws -> URL {
            try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "mp4"))
        }
        let clip = try await Decoder.read(fixture("Still"))
        XCTAssertEqual(clip.frames.count, 24)
        XCTAssertTrue(clip.suggestions.isEmpty)
        let first = try XCTUnwrap(clip.frames.first)
        first.tiles.withUnsafeBufferPointer { original in
            for held in clip.frames.dropFirst() {
                XCTAssertEqual(held.byteCount, 0)
                held.tiles.withUnsafeBufferPointer { XCTAssertEqual($0.baseAddress, original.baseAddress) }
            }
        }

        let steps = try await Decoder.read(fixture("Steps"))
        XCTAssertEqual(steps.suggestions.map(\.first), [5, 17, 29, 41])
        for area in steps.suggestions {
            XCTAssertEqual(area.energy.count, steps.frames.count)
            XCTAssertEqual(area.energy.firstIndex(of: 1), area.first + 1)
        }
    }
}

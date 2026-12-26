import XCTest

final class TimingTests: XCTestCase {
    private func movement(_ first: Int, _ last: Int, left: Int) -> Movement {
        var energy = Array(repeating: Float(0), count: last + 1)
        energy[(first + last) / 2] = 1
        return Movement(box: PixelBox(x: left, y: 0, width: 12, height: 10), first: first, last: last, energy: energy)
    }
    private var areas: [Movement] { [movement(4, 12, left: 0), movement(24, 43, left: 12)] }

    func testCueNavigationUsesDistinctStartTimesInEitherDirection() {
        let cues = [
            Hit(area: 0, frame: 63), Hit(area: 1, frame: 30), Hit(area: 2, frame: 0),
            Hit(area: 1, frame: 63), Hit(area: 3, frame: 34),
        ]
        let previous = CueDirection.previous
        let next = CueDirection.next
        XCTAssertNil(previous.target(from: 0, among: cues))
        XCTAssertEqual(next.target(from: 0, among: cues), 30)
        XCTAssertEqual(previous.target(from: 30, among: cues), 0)
        XCTAssertEqual(previous.target(from: 32, among: cues), 30)
        XCTAssertEqual(next.target(from: 32, among: cues), 34)
        XCTAssertEqual(next.target(from: 34, among: cues), 63)
        XCTAssertEqual(previous.target(from: 63, among: cues), 34)
        XCTAssertNil(next.target(from: 63, among: cues))
        XCTAssertEqual(previous.target(from: 87, among: cues), 63)
        XCTAssertNil(next.target(from: 0, among: []))
        XCTAssertNil(previous.target(from: 50, among: []))
    }

    func testDisplayScheduleUsesTargetTimeAndDifferentVideoRates() {
        for rate in [24, 25, 30, 50, 60] {
            var clock = PlaybackCursor()
            let times = (0...600).map { 8472.49 + Double($0) / 60.0 }
            let observed = times.map { clock.frame(for: $0, rate: rate) }
            let expected = (0...600).map { $0 * rate / 60 }
            XCTAssertEqual(observed, expected)
        }
    }

    func testSingleLateCallbackHasOnlyOneFrameOfSlack() {
        var clock = PlaybackCursor()
        let sequence = [0, 1, 2, 4, 5, 6, 6, 7, 8, 10, 12, 14, 24, 25, 24]
        let frames = sequence.map { clock.frame(for: 13.32 + Double($0) / 60, rate: 60) }
        XCTAssertEqual(frames, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 13, 24, 25, 25])
    }

    func testRulerIndexAndPointerAlwaysHitTheSameFrame() {
        for n in [1, 2, 3, 43, 60, 168, 480, 1_092] {
            let ruler = RulerScale(frames: n)
            for i in 0..<n {
                let center = ruler.center(i)
                XCTAssertGreaterThan(center, ruler.boundary(i))
                XCTAssertLessThan(center, ruler.boundary(i + 1))
                XCTAssertEqual(ruler.frame(at: center), i)
            }
            XCTAssertEqual(ruler.frame(at: 1), n - 1)
            XCTAssertEqual(ruler.frame(at: -1), 0)
            XCTAssertEqual(ruler.frame(at: 1.1), n - 1)
        }
    }

    func testRulerBarsMatchNextHitRuleThroughoutRecording() {
        let tracks = areas + [movement(5, 5, left: 24), movement(0, 52, left: 36)]
        var take = Take()
        XCTAssertTrue(take.segments(in: []).isEmpty)

        // A four-key chord, short retriggers and a rest. One area lasts just one frame.
        let phrase = [(2, 0), (0, 0), (3, 0), (1, 0), (1, 1), (1, 2), (3, 3), (0, 4)]
        for i in 0..<Take.maxCount {
            let (key, offset) = phrase[i % phrase.count]
            let frame = i / phrase.count * 36 + offset
            take.strike(key, frame: frame, rate: 60)
            take.strike(key, frame: frame, rate: 60)  // Duplicate press in the same frame.
            let bars = take.segments(in: tracks)
            XCTAssertEqual(bars.count, i + 1)
            for (hit, bar) in zip(take.hits, bars) {
                let next = take.hits.first { $0.area == hit.area && $0.frame > hit.frame }
                XCTAssertEqual(bar.0, hit.area)
                XCTAssertEqual(bar.1, hit.frame)
                XCTAssertEqual(bar.2, min(hit.frame + tracks[hit.area].length, next?.frame ?? Int.max))
            }
        }
    }

    func testComparisonRetainsPositionWhenOtherSideEndsFirst() {
        let point = Comparison(149)
        XCTAssertEqual(point.frame(in: 168), 149)
        XCTAssertEqual(point.frame(in: 83), 82)
        XCTAssertEqual(point.frame(in: 1), 0)
        XCTAssertEqual(point.frame(in: 0), 0)
        XCTAssertEqual(point.frame(in: 168), 149)
        XCTAssertEqual(Comparison(-4).frame(in: 23), 0)
        XCTAssertEqual(Comparison(17).frame(in: 18), 17)
    }

    func testQuantizationChordAndRepeat() {
        var take = Take()
        take.strike(1, frame: 2, rate: 60)
        take.strike(1, frame: 0, rate: 60)
        take.strike(0, frame: 0, rate: 60)
        take.strike(1, frame: 3, rate: 60)
        take.strike(0, frame: 2, rate: 60)
        XCTAssertEqual(
            take.hits,
            [
                Hit(area: 1, frame: 0), Hit(area: 0, frame: 0),
                Hit(area: 1, frame: 3), Hit(area: 0, frame: 3),
            ])
        XCTAssertEqual(take.sources(at: 2, in: areas), [6, 26])
        XCTAssertEqual(take.sources(at: 3, in: areas), [4, 24])
        XCTAssertEqual(take.sources(at: 100, in: areas), [12, 43])
        XCTAssertEqual(take.end(areas, rate: 60), 35)
    }

    func testUnplayedAreaWaitsAndPreviousAreaHolds() {
        var take = Take()
        XCTAssertEqual(take.end(areas, rate: 30), 0)
        take.strike(0, frame: 0, rate: 30)
        take.strike(1, frame: 43, rate: 30)
        XCTAssertEqual(take.sources(at: 22, in: areas), [12, 0])
        XCTAssertEqual(take.sources(at: 43, in: areas), [12, 24])
        XCTAssertEqual(take.lastEvent(for: 1, at: 43), 43)
        XCTAssertNil(take.lastEvent(for: 1, at: 42))
        XCTAssertEqual(take.end(areas, rate: 30), 69)
    }

    func testBoundaryAndCapacity() {
        var take = Take()
        for index in [-1, 4, 72] { take.strike(index, frame: 0, rate: 30) }
        take.strike(0, frame: -1, rate: 30)
        take.strike(0, frame: 300, rate: 30)
        XCTAssertTrue(take.isEmpty)
        take.strike(0, frame: 0, rate: 30)
        take.strike(1, frame: 299, rate: 30)
        take.strike(2, frame: 300, rate: 30)
        XCTAssertEqual(take.hits.last, Hit(area: 1, frame: 299))
        for i in 0...199 { take.strike(i % 2, frame: 300 + i, rate: 60) }
        XCTAssertEqual(take.hits.count, Take.maxCount)
    }

    func testUndoGroupsTapsAndEditing() {
        var history = History(areas: areas)
        let empty = history.value
        var next = empty
        next.take.strike(1, frame: 0, rate: 60)
        next.take.strike(0, frame: 10, rate: 60)
        history.replace(next)
        history.replace(next)
        history.replace(Arrangement(areas: Array(areas.reversed())))
        history.undo()
        XCTAssertEqual(history.value, next)
        history.undo()
        XCTAssertEqual(history.value, empty)
        XCTAssertFalse(history.canUndo)
        history.redo()
        XCTAssertEqual(history.value, next)
        XCTAssertTrue(history.canRedo)
        history.replace(empty)
        XCTAssertFalse(history.canRedo)
        history.redo()
        XCTAssertEqual(history.value, empty)
    }

    func testUndoHistoryIsBounded() {
        var history = History(areas: areas)
        for i in 0..<54 {
            var next = Arrangement(areas: areas)
            next.take.strike(0, frame: 0, rate: 60)
            next.take.strike(1, frame: i, rate: 60)
            history.replace(next)
        }
        for _ in 0..<32 {
            XCTAssertTrue(history.canUndo)
            history.undo()
        }
        XCTAssertFalse(history.canUndo)
        XCTAssertEqual(history.value.take.hits.last?.frame, 21)
    }

    func testTimingFormatsAndRealPeaks() {
        XCTAssertEqual(timeLabel(59, rate: 60), "00:00.983")
        XCTAssertEqual(timeLabel(60, rate: 60), "00:01.000")
        XCTAssertEqual(timeLabel(1818, rate: 30), "01:00.600")
        XCTAssertEqual(areas[0].trace(columns: 0), [])
        XCTAssertEqual(areas[0].trace(columns: 3), [0, 1, 0])
        XCTAssertEqual(areas[0].trace(columns: 128).count, 128)
        XCTAssertEqual(areas[0].trace(columns: 128).max(), 1)
        XCTAssertEqual(areas[0].frame(at: -1), 0)
    }
}

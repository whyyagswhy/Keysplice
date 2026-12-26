import XCTest

final class GeometryTests: XCTestCase {
    let size = PixelSize(width: 120, height: 80)
    let first = PixelBox(x: 10,y: 10,width: 30,height: 40)
    let second = PixelBox(x: 40,y: 10,width: 30,height: 40)

    func testHalfOpenIntersectionAndClipping() {
        XCTAssertFalse(first.intersects(second))
        XCTAssertTrue(first.expanded(by:1,in:size).intersects(second))
        XCTAssertEqual(first.union(second), PixelBox(x:10,y:10,width:60,height:40))
        XCTAssertEqual(first.expanded(by:130,in:size),PixelBox(x:0,y:0,width:120,height:80))
        XCTAssertFalse(PixelBox(x:0,y:0,width:0,height:1).isInside(size))
    }

    func testDisplayAndSourceCoordinates() {
        let window = CGRect(x:15,y:50,width:480,height:640)
        let fitted = size.fit(in:window)
        XCTAssertEqual(fitted,CGRect(x:15,y:210,width:480,height:320))
        XCTAssertEqual(first.displayed(in:fitted,canvas:size),CGRect(x:55,y:250,width:120,height:160))
        let output = PixelSize(width:317,height:197)
        XCTAssertEqual(first.scaled(from:size,to:output).right,second.scaled(from:size,to:output).x)
        XCTAssertEqual(PixelBox(x:0,y:0,width:120,height:80).scaled(from:size,to:output).area,output.pixels)
    }

    func testRasterBoundsForPortraitPanoramicOddAndRetina() {
        for w in stride(from:32,through:5120,by:33) {
            for h in stride(from:32,through:5120,by:107) {
                let original = PixelSize(width:w,height:h)
                let s = original.workingSize()
                XCTAssertTrue(s.width > 0 && s.height > 0)
                XCTAssertLessThanOrEqual(s.width,min(1800,w))
                XCTAssertLessThanOrEqual(s.height,min(1800,h))
                XCTAssertLessThanOrEqual(s.pixels,1_440_000)
                XCTAssertTrue(s.width.isMultiple(of:2) && s.height.isMultiple(of:2))
                XCTAssertEqual(s.workingSize(),s)
            }
        }
    }

    func testEditorSelectionOverlapAndResize() {
        var draft = AreaDraft(size:size,boxes:[first,second])
        draft.nudge(dx:1,dy:0,resize:false)
        XCTAssertNotNil(draft.message)
        XCTAssertEqual(draft.boxes,[first,second])
        draft.select(1)
        draft.nudge(dx:500,dy:500,resize:false)
        XCTAssertEqual(draft.selectedBox?.right,120)
        XCTAssertEqual(draft.selectedBox?.bottom,80)
        draft.nudge(dx:-400,dy:-400,resize:true)
        XCTAssertEqual(draft.selectedBox?.area,64)
        draft.removeSelected()
        XCTAssertEqual(draft.selected,0)
        draft.select(9)
        XCTAssertEqual(draft.selectedBox,first)
        draft.removeSelected()
        XCTAssertNil(draft.selected)
        draft.removeSelected()
        XCTAssertTrue(draft.boxes.isEmpty)
    }

    func testEditorAddsDisjointRegionsAndRejectsImpossibleOnes() {
        var draft = AreaDraft(size:size,boxes:[])
        for _ in 0...5 { draft.add() }
        XCTAssertEqual(draft.boxes.count,4)
        for (i,box) in draft.boxes.enumerated() {
            XCTAssertTrue(box.isInside(size))
            for other in draft.boxes.dropFirst(i+1) { XCTAssertFalse(other.intersects(box)) }
        }
        let old = draft.boxes
        draft.propose(PixelBox(x:0,y:0,width:3,height:8))
        XCTAssertEqual(draft.boxes,old)
        XCTAssertNotNil(draft.message)
        draft = AreaDraft(size:size,boxes:[PixelBox(x:0,y:0,width:120,height:80)])
        draft.add()
        XCTAssertNotNil(draft.message)
        XCTAssertEqual(draft.boxes.count,1)
    }
}

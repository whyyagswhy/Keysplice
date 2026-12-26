#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    func resize(_ width: CGFloat, _ height: CGFloat) async throws {
        let center = window.frame
        let size = CGSize(width: width, height: height)
        let rect = CGRect(x: center.midX - width/2, y: center.midY - height/2, width: size.width, height: size.height)
        window.setFrame(rect, display: true, animate: false)
        try await pause(240)
    }

    func ready() async throws {
        for _ in 0..<450 where deck.loading { try await pause(80) }
        if let issue = deck.problem { throw CheckFailure("Open failed. " + issue) }
        try expect(deck.ready, "opened \(deck.clip?.name ?? "?")")
        try await pause(160)
    }

    func layoutStudy() async throws {
        try await pause(200)
        print("minimum",window.minSize)
        try expect(window.minSize.width >= 730 && window.minSize.height >= 526, "minimum window enforced")
        try await resize(window.minSize.width,window.minSize.height)
        try snapshot("01-tiny")
        let children = window.contentView?.accessibilityChildren() ?? []
        let title = children.compactMap { $0 as? NSAccessibilityElement }.first { element in
            element.accessibilityFrame().midX - window.frame.minX < 173
        }
        if let title { try expect(title.accessibilityFrame().height < 40, "app title fits one line") }
        dumpUI(window.contentView!)
        try menuCommand(.edit)
        try await pause(180)
        try snapshot("02-tiny-editor")
        dumpUI(window.contentView!)
        key("\u{1b}",53)
        try menuCommand(.help)
        try await pause(220)
        try snapshot("03-tiny-help")
        key("\r",36)
        try await resize(1080,710)
        try expect(shortcut("2",19), "Delivery shortcut")
        try await ready()
        try expect(deck.clip?.name == "Delivery" && deck.areas.count == 3, "found three interface movements")
        try snapshot("04-start")
        key("d",2)
        try await pause(330)
        try snapshot("05-confirm-first")
        key("s",1)
        try await pause(470)
        try snapshot("06-progress")
        key("a")
        try await pause(300)
        key(" ",49)
        try await pause(90)
        try snapshot("07-done")
        try expect(deck.take.hits.map(\.area) == [2,1,0], "reversed interface cues")
        try await mouse(837,470)
        try expect(deck.activity == .original, "Original")
        try await mouse(929,470)
        try expect(deck.activity == .replay, "Take while original plays")
        key(" ",49)
        window.appearance = NSAppearance(named: .aqua)
        try await resize(730,526)
        try snapshot("08-tiny-light")
        try await resize(1498,884)
        try snapshot("09-large")
        key("r",15)
        try menuCommand(.demo)
        try await ready()
        try snapshot("10-large")
    }
}
#endif

#if KEYSPLICE_AUDIT
import AppKit

extension Audit {
    func simulateKey(_ name: String, code: UInt16, pressed: Bool, repeating: Bool = false) {
        let kind: NSEvent.EventType = pressed ? .keyDown : .keyUp
        let native = NSEvent.keyEvent(with:kind,location:.zero,modifierFlags:[],
                timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,
                context:nil,characters:name,charactersIgnoringModifiers:name,isARepeat:repeating,keyCode:code)!
        window.sendEvent(native)
    }

    func stressStudy() async throws {
        trace("stress")
        try await ready()
        let keys = ["a","s","d","f"]
        simulateKey("a",code:0,pressed:true)
        try await pause(200)
        for _ in 0..<10 { simulateKey("a",code:0,pressed:true,repeating:true) }
        try expect(deck.take.hits.count==1 && deck.pressed==[0],"held key never autorepeats")
        try snapshot("49-held")
        simulateKey("a",code:0,pressed:false)
        try await pause(90)
        try expect(deck.pressed.isEmpty,"release after hold")
        escape()

        let pad = try target("Play movement A").center
        for i in 0..<32 {
            let x = pad.x+CGFloat(i%4)*255
            try await mouse(x,pad.y,settle:13)
        }
        try await pause(100)
        try expect(deck.take.hits.count==32,"32 rapid click events")
        try snapshot("50-fast-clicks")
        space()
        let previous = deck.state
        let prefix = ProcessInfo.processInfo.systemUptime
        for i in 0..<Take.maxCount {
            deck.strike(i%4,at:prefix+Double(i)/60)
        }
        try expect(deck.take.hits.count==Take.maxCount,"128 bounded taps")
        try snapshot("51-capacity")
        deck.strike(1,at:prefix+2.21)
        try expect(deck.take.hits==[Hit(area:1,frame:0)],"overflow starts fresh take")
        escape()
        try expect(deck.take.hits.count==Take.maxCount,"escape preserves full take")
        deck.undo()
        try expect(deck.state==previous,"undo entire full take")
        deck.reset()
        let clock = ProcessInfo.processInfo.systemUptime
        for i in 0...9 { deck.strike(i%4,at:clock+Double(i)) }
        deck.strike(2,at:clock+9.999)
        try expect(deck.take.hits == [Hit(area:2,frame:0)],"last partial frame wraps to fresh take")
        escape()
        try expect(deck.take.hits.count==10,"previous ten seconds intact")
        deck.reset()
        for i in 0..<12 {
            key(keys[i%4],UInt16(i%4))
            try await pause(5)
            escape()
        }
        try expect(deck.take.isEmpty && deck.activity == .idle,"rapid abort")
        simulateKey("d",code:2,pressed:true)
        try await pause(145)
        let bus = NSWorkspace.shared.notificationCenter
        bus.post(name:NSWorkspace.willSleepNotification,object:NSWorkspace.shared)
        try expect(deck.activity == .idle && deck.hasTake,"process-local sleep stops live take")
        bus.post(name:NSWorkspace.didWakeNotification,object:NSWorkspace.shared)
        try expect(deck.pressed.isEmpty && deck.ready,"process-local wake releases keys")
        try await shot("52-wake")
        try await click("Reset")
        simulateKey("s",code:1,pressed:true)
        app.windowDidResignKey(Notification(name:NSWindow.didResignKeyNotification,object:window))
        try expect(deck.pressed.isEmpty,"key-window loss clears latch")
        escape()
        for _ in 0..<5 {
            deck.openDemo("Delivery")
            escape()
        }
        try await pause(500)
        try expect(deck.clip?.name == "Kinetic" && deck.ready,"cancelled tasks cannot install later")
        deck.auditReduceMotion = true
        simulateKey("f",code:3,pressed:true)
        try await shot("53-reduced",wait:100)
        simulateKey("f",code:3,pressed:false)
        try expect(deck.reduceMotion(false),"motion preference")
        space()
        deck.auditReduceMotion = false
        deck.reset()
    }

    func layoutRound() async throws {
        trace("layouts")
        window.appearance = NSAppearance(named:.aqua)
        try await resize(400,300)
        try expect(window.frame.width >= 730 && window.frame.height >= 526, "tiny window constrained")
        try snapshot("54-min")
        let title = try target("Keysplice")
        try expect(title.frame.height < 32, "one-line title")
        try await click("Areas")
        try snapshot("55-min-edit")
        try await click("Cancel")
        try menuCommand(.help)
        try await shot("56-min-guide")
        escape()
        try await resize(1080,710)
        try snapshot("57-light")
        key("f",3)
        try await pause(130)
        key("s",1)
        try await shot("58-light-hit",wait:190)
        key("d",2)
        try await pause(145)
        space()
        try await shot("59-light-take")
        try await resize(1960,1110)
        try snapshot("60-large")
        window.appearance = NSAppearance(named:.darkAqua)
        try await resize(774,798)
        try snapshot("61-tall")
        try await resize(1436,584)
        try snapshot("62-wide")
        try await resize(1080,710)
        try await click("Reset")
        try expect(deck.take.isEmpty && deck.head.frame==0,"reset after geometry changes")
    }
}
#endif

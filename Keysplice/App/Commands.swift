import AppKit

enum Command: Int, CaseIterable {
    case about, open, demo, delivery, export, closeClip, undo, redo, copy, edit, source, play, reset
    case keyA, keyS, keyD, keyF, guides, compare, help, previousCue, nextCue

    var key: Int? {
        switch self {
        case .keyA, .keyS, .keyD, .keyF: rawValue - Command.keyA.rawValue
        default: nil
        }
    }
}

extension KeyspliceApp: NSMenuItemValidation {
    func installCommands() {
        let menu = NSMenu()
        func category(_ name: String) -> NSMenu {
            let item = NSMenuItem()
            item.title = name
            let section = NSMenu(title: name)
            menu.addItem(item)
            item.submenu = section
            return section
        }

        func command(
            _ section: NSMenu, _ title: String, _ id: Command, _ key: String,
            _ mods: NSEvent.ModifierFlags = .command
        ) {
            let item = section.addItem(withTitle: title, action: #selector(invoke(_:)), keyEquivalent: key)
            item.tag = id.rawValue
            item.keyEquivalentModifierMask = mods
            item.target = self
            item.identifier = NSUserInterfaceItemIdentifier("Action.\(id.rawValue)")
        }

        let app = category("Keysplice")
        command(app, "About Keysplice", .about, "")
        app.addItem(.separator())
        app.addItem(withTitle: "Hide Keysplice", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(.separator())
        app.addItem(withTitle: "Quit Keysplice", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let file = category("File")
        command(file, "Open Clip…", .open, "o")
        command(file, "Open Kinetic Demo", .demo, "1")
        command(file, "Open File Copy Demo", .delivery, "2")
        file.addItem(.separator())
        command(file, "Export Take…", .export, "e")
        file.addItem(.separator())
        command(file, "Close Clip", .closeClip, "w", [.shift, .command])
        file.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        let edit = category("Edit")
        command(edit, "Undo", .undo, "z")
        command(edit, "Redo", .redo, "z", [.command, .shift])
        edit.addItem(.separator())
        command(edit, "Copy Timing Sheet", .copy, "c")
        command(edit, "Adjust Areas…", .edit, "r")

        let play = category("Performance")
        command(play, "Play Original", .source, "o", [])
        command(play, "Play or Stop", .play, " ", [])
        command(play, "Compare at Current Time", .compare, "b", [])
        command(play, "Previous Cue", .previousCue, "\u{f702}", .option)
        command(play, "Next Cue", .nextCue, "\u{f703}", .option)
        command(play, "Reset Take", .reset, "r", [])
        play.addItem(.separator())
        for pair in [Command.keyA, .keyS, .keyD, .keyF] {
            guard let key = pair.key else { continue }
            let name = Keys.names[key]
            command(play, "Play Movement \(name)", pair, name.lowercased(), [])
        }

        let view = category("View")
        command(view, "Show Key Guides", .guides, "g", [])
        view.addItem(.separator())
        let fullScreen = view.addItem(
            withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreen.identifier = NSUserInterfaceItemIdentifier("KeyspliceFullScreen")
        fullScreen.keyEquivalentModifierMask = [.control, .command]
        let windows = category("Window")
        windows.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windows.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")

        let help = category("Help")
        command(help, "How to Play", .help, "/")
        NSApp.mainMenu = menu
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let action = Command(rawValue: menuItem.tag), menuItem.target === self else { return true }
        if action == .guides { menuItem.state = deck.showGuides ? .on : .off }
        if action == .source { menuItem.title = deck.activity == .original ? "Stop Original" : "Play Original" }
        if action == .play {
            switch deck.activity {
            case .original: menuItem.title = "Stop Playback"
            case .replay: menuItem.title = "Stop Take"
            case .live: menuItem.title = "Finish Take"
            case .idle: menuItem.title = deck.hasTake ? "Play Take" : "Play"
            }
        }
        return window.attachedSheet == nil && deck.permits(action)
    }

    @objc private func invoke(_ sender: NSMenuItem) {
        guard let command = Command(rawValue: sender.tag), validateMenuItem(sender) else { return }
        deck.perform(command)
    }
}

extension Deck {
    func permits(_ command: Command) -> Bool {
        switch command {
        case .about: true
        case .open, .demo, .delivery: available
        case .export, .copy, .reset: ready && hasTake
        case .compare: ready && hasTake && activity != .live
        case .previousCue: cue(.previous) != nil
        case .nextCue: cue(.next) != nil
        case .closeClip, .edit, .source, .play: ready
        case .keyA, .keyS, .keyD, .keyF: ready && areas.indices.contains(command.key ?? -1)
        case .undo: ready && (activity == .live || history.canUndo)
        case .redo: ready && activity != .live && history.canRedo
        case .guides: ready && !areas.isEmpty
        case .help: available || showGuide
        }
    }

    func perform(_ command: Command) {
        guard permits(command) else { return }
        switch command {
        case .about:
            NSApp.orderFrontStandardAboutPanel(options: [.applicationIcon: NSApp.applicationIconImage as Any])
        case .open: chooseClip()
        case .demo: openDemo()
        case .delivery: openDemo("Delivery")
        case .export: exportPanel()
        case .copy: copyTiming()
        case .closeClip: request(.close)
        case .edit: beginEditing()
        case .undo: undo()
        case .redo: redo()
        case .source: play(.source)
        case .play: space()
        case .compare: compare()
        case .previousCue: jump(.previous)
        case .nextCue: jump(.next)
        case .reset: reset()
        case .keyA, .keyS, .keyD, .keyF: if let key = command.key { strike(key) }
        case .guides: showGuides.toggle()
        case .help:
            stop()
            showGuide.toggle()
        }
    }

    func escape() {
        if loading {
            cancelOpen()
        } else if exporting {
            cancelExport()
        } else if problem != nil {
            problem = nil
        } else if pending != nil {
            pending = nil
        } else if showGuide {
            showGuide = false
        } else if editor != nil {
            endEditing(apply: false)
        } else if activity != .idle {
            stop(discard: activity == .live)
        }
    }

    func arrow(_ code: UInt16, flags: NSEvent.ModifierFlags) {
        let amount = flags.contains(.shift) ? 10 : 1
        let dx = code == 123 ? -amount : code == 124 ? amount : 0
        let dy = code == 126 ? -amount : code == 125 ? amount : 0
        if editor != nil {
            editor?.nudge(dx: dx, dy: dy, resize: flags.contains(.option))
        } else if ready, dx != 0, activity != .live {
            if flags.contains(.option) {
                jump(dx < 0 ? .previous : .next)
            } else {
                seek(head.frame + dx)
            }
        }
    }

    func handle(_ e: NSEvent) -> Bool {
        let flags = e.modifierFlags
        let modified = !flags.intersection([.command, .control]).isEmpty
        if e.type == .flagsChanged && modified { releaseAll() }
        guard e.type == .keyDown || e.type == .keyUp else { return false }
        let name = e.charactersIgnoringModifiers?.uppercased() ?? ""
        if e.type == .keyUp {
            if let i = Keys.names.firstIndex(of: name), pressed.contains(i) {
                keyUp(i)
                return true
            }
            return false
        }
        guard !modified else { return false }
        if e.keyCode == 53 {
            escape()
            return true
        }
        if (123...126).contains(e.keyCode), editor != nil || (ready && e.keyCode < 125) {
            arrow(e.keyCode, flags: flags)
            return true
        }
        if flags.contains(.option) { return false }
        if e.keyCode == 36 || e.keyCode == 76 {
            if editor != nil {
                endEditing(apply: true)
                return true
            }
            if showGuide || pending != nil || problem != nil {
                escape()
                return true
            }
        }
        if let index = Keys.names.firstIndex(of: name) {
            if e.isARepeat { return true }
            if editor != nil { editor?.select(index) } else { strike(index, at: e.timestamp, fromKeyboard: true) }
            return true
        }
        if editor != nil {
            if name == "N" && !e.isARepeat {
                editor?.add()
                return true
            }
            if e.keyCode == 51 || e.keyCode == 117 {
                editor?.removeSelected()
                return true
            }
        }
        if ready {
            switch name {
            case " ":
                if !e.isARepeat { space() }
                return true
            case "B":
                if !e.isARepeat { perform(.compare) }
                return true
            case "G":
                if !e.isARepeat { perform(.guides) }
                return true
            case "O":
                if !e.isARepeat { play(.source) }
                return true
            case "R":
                if !e.isARepeat { perform(.reset) }
                return true
            default: break
            }
        }
        return false
    }
}

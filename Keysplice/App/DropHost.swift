import SwiftUI

final class DropHost: NSHostingView<Console> {
    required init(rootView: Console) {
        super.init(rootView: rootView)
        registerForDraggedTypes([.fileURL])
    }

    @MainActor required dynamic init?(coder: NSCoder) { nil }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        accepts(sender.draggingPasteboard)
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        accepts(sender.draggingPasteboard)
    }

    func accepts(_ board: NSPasteboard) -> NSDragOperation {
        let deck = rootView.deck
        let allowed = deck.available && window?.attachedSheet == nil && board.types?.contains(.fileURL) == true
        if deck.draggedOver != allowed { deck.draggedOver = allowed }
        return allowed ? .copy : []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        rootView.deck.draggedOver = false
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        rootView.deck.available
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        receive(sender.draggingPasteboard)
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        rootView.deck.draggedOver = false
    }

    func receive(_ board: NSPasteboard) -> Bool {
        let deck = rootView.deck
        deck.draggedOver = false
        guard deck.available else { return false }
        let files = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]
        return deck.receiveFiles(files ?? [])
    }
}

extension Deck {
    @discardableResult
    func receiveFiles(_ files: [URL]) -> Bool {
        guard available else { return false }
        guard files.count == 1, let file = files.first else {
            stop()
            problemTitle = "Open one movie at a time"
            problem = "Choose one MOV, MP4 or M4V file on your Mac."
            return false
        }
        request(.load(file))
        return true
    }
}

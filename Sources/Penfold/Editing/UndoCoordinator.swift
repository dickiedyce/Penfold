// UndoCoordinator.swift
// Penfold — Source-level undo/redo with NSUndoManager integration (§10)

import Foundation

final class UndoCoordinator {
    weak var undoManager: UndoManager?
    weak var document: MMDDocument?

    // Track last insertion for word coalescing
    private var lastInsertionEnd: Int = -1
    private var coalescingGroup: Bool = false

    func record(
        before: String,
        after: String,
        selectionBefore: NSRange,
        selectionAfter: NSRange
    ) {
        guard let um = undoManager, let doc = document else { return }
        um.registerUndo(withTarget: self) { [weak self] coordinator in
            guard let self = self else { return }
            Task { @MainActor in
                doc.setSource(before)
                self.undoManager?.registerUndo(withTarget: self) { coordinator in
                    Task { @MainActor in
                        doc.setSource(after)
                    }
                }
            }
        }
    }

    func beginCoalescingGroup() {
        undoManager?.beginUndoGrouping()
        coalescingGroup = true
    }

    func endCoalescingGroup() {
        guard coalescingGroup else { return }
        undoManager?.endUndoGrouping()
        coalescingGroup = false
    }
}

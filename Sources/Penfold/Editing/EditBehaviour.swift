// EditBehaviour.swift
// Penfold — Node-aware edit rules (§8)

import Foundation

public enum EditKey: Equatable {
    case returnKey
    case deleteBackward
    case tab
    case shiftTab
    case space
}

public struct EditAction: Equatable {
    public let replacement: String
    public let newSelectionOffset: Int
    /// false = swallow the keystroke; do not propagate to text system
    public let shouldPropagate: Bool

    public init(replacement: String, newSelectionOffset: Int, shouldPropagate: Bool) {
        self.replacement = replacement
        self.newSelectionOffset = newSelectionOffset
        self.shouldPropagate = shouldPropagate
    }

    /// Sentinel: let the text system handle the key normally
    public static let propagate = EditAction(replacement: "", newSelectionOffset: -1, shouldPropagate: true)
}

public struct EditBehaviour {
    @MainActor
    public static func handle(
        key: EditKey,
        in document: MMDDocument,
        at selection: SelectionModel
    ) -> EditAction {
        let source = document.source
        let offset = selection.insertionPoint

        switch key {
        case .returnKey:
            return handleReturn(source: source, offset: offset, document: document)
        case .deleteBackward:
            return handleDeleteBackward(source: source, offset: offset)
        case .tab:
            return handleTab(source: source, offset: offset, document: document)
        case .shiftTab:
            return handleShiftTab(source: source, offset: offset, document: document)
        case .space:
            return .propagate
        }
    }

    // MARK: - Return key

    @MainActor
    private static func handleReturn(source: String, offset: Int, document: MMDDocument) -> EditAction {
        guard let node = document.nodeAt(offset: offset) else { return .propagate }

        // Inside fenced code block: literal newline, no formatting
        if case .codeBlock = node.node {
            return EditAction(replacement: "\n", newSelectionOffset: offset + 1, shouldPropagate: false)
        }

        // End of heading: insert plain paragraph newline
        if case .heading = node.node {
            return EditAction(replacement: "\n", newSelectionOffset: offset + 1, shouldPropagate: false)
        }

        // Inside a list item
        if let listInfo = listContext(source: source, offset: offset) {
            if listInfo.isCurrentItemEmpty {
                // Empty list item: remove item markers, exit list
                return EditAction(
                    replacement: "\n",
                    newSelectionOffset: offset + 1,
                    shouldPropagate: false
                )
            } else {
                // Insert new list item at same level
                let newItem = "\n" + listInfo.prefix
                return EditAction(
                    replacement: newItem,
                    newSelectionOffset: offset + newItem.count,
                    shouldPropagate: false
                )
            }
        }

        return .propagate
    }

    // MARK: - Delete backward

    private static func handleDeleteBackward(source: String, offset: Int) -> EditAction {
        guard offset >= 2 else { return .propagate }
        let idx = source.utf16.index(source.utf16.startIndex, offsetBy: offset)
        let twoBack = source.utf16.index(idx, offsetBy: -2)
        let twoChars = String(source.utf16[twoBack..<idx])!
        // Remove both ** markers when cursor is right after **
        if twoChars == "**" {
            return EditAction(replacement: "", newSelectionOffset: offset - 2, shouldPropagate: false)
        }
        return .propagate
    }

    // MARK: - Tab (indent list item)

    private static func handleTab(source: String, offset: Int, document: MMDDocument) -> EditAction {
        guard listContext(source: source, offset: offset) != nil else { return .propagate }
        return EditAction(replacement: "    ", newSelectionOffset: offset + 4, shouldPropagate: false)
    }

    // MARK: - Shift-Tab (dedent list item)

    private static func handleShiftTab(source: String, offset: Int, document: MMDDocument) -> EditAction {
        guard listContext(source: source, offset: offset) != nil else { return .propagate }
        let lineStart = lineStartOffset(source: source, offset: offset)
        _ = lineStart
        // Count leading spaces
        var spaces = 0
        var idx = source.utf16.index(source.utf16.startIndex, offsetBy: lineStart)
        while idx < source.utf16.endIndex, spaces < 4 {
            guard let scalar = Unicode.Scalar(source.utf16[idx]) else { break }
            let c = Character(scalar)
            guard c == " " else { break }
            spaces += 1
            idx = source.utf16.index(after: idx)
        }
        guard spaces > 0 else { return .propagate }
        return EditAction(replacement: "", newSelectionOffset: max(lineStart, offset - spaces), shouldPropagate: false)
    }

    // MARK: - Helpers

    private struct ListContext {
        let prefix: String
        let isCurrentItemEmpty: Bool
    }

    private static func listContext(source: String, offset: Int) -> ListContext? {
        let lineStart = lineStartOffset(source: source, offset: offset)
        let line = lineContent(source: source, from: lineStart)
        // Unordered list
        for marker in ["-", "*", "+"] {
            if line.hasPrefix("\(marker) ") || line.hasPrefix("  \(marker) ") {
                let rest = line.drop(while: { $0 == " " }).dropFirst(2)
                return ListContext(prefix: "\(marker) ", isCurrentItemEmpty: rest.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        // Ordered list
        var digits = ""
        var idx = line.startIndex
        while idx < line.endIndex, line[idx].isNumber {
            digits.append(line[idx]); idx = line.index(after: idx)
        }
        if !digits.isEmpty, idx < line.endIndex, (line[idx] == "." || line[idx] == ")") {
            let delim = String(line[idx])
            let num = (Int(digits) ?? 1) + 1
            let rest = String(line[line.index(after: idx)...])
            return ListContext(prefix: "\(num)\(delim) ", isCurrentItemEmpty: rest.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        return nil
    }

    private static func lineStartOffset(source: String, offset: Int) -> Int {
        let utf16 = source.utf16
        var idx = utf16.index(utf16.startIndex, offsetBy: min(offset, utf16.count))
        while idx > utf16.startIndex {
            let prev = utf16.index(before: idx)
            if Character(UnicodeScalar(utf16[prev])!) == "\n" { break }
            idx = prev
        }
        return utf16.distance(from: utf16.startIndex, to: idx)
    }

    private static func lineContent(source: String, from offset: Int) -> String {
        let utf16 = source.utf16
        var idx = utf16.index(utf16.startIndex, offsetBy: min(offset, utf16.count))
        var result = ""
        while idx < utf16.endIndex, Character(UnicodeScalar(utf16[idx])!) != "\n" {
            result.append(Character(UnicodeScalar(utf16[idx])!))
            idx = utf16.index(after: idx)
        }
        return result
    }
}

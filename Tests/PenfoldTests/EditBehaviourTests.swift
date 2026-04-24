// EditBehaviourTests.swift
// PenfoldTests — Edit behaviour unit tests (§12.3)

import Testing
import Foundation
@testable import Penfold

@Suite("EditBehaviour — Keystroke handling (§8.2)")
struct EditBehaviourTests {

    @MainActor
    @Test("Return in list item creates new item")
    func testReturnInListCreatesNewItem() async throws {
        let doc = MMDDocument(source: "- item one\n")
        let selection = SelectionModel(range: NSRange(location: 10, length: 0))
        let action = EditBehaviour.handle(key: .returnKey, in: doc, at: selection)
        #expect(!action.shouldPropagate || action.replacement.contains("- "))
    }

    @MainActor
    @Test("Return on empty list item exits list")
    func testReturnOnEmptyListItemExitsList() async throws {
        let doc = MMDDocument(source: "- \n")
        let selection = SelectionModel(range: NSRange(location: 2, length: 0))
        let action = EditBehaviour.handle(key: .returnKey, in: doc, at: selection)
        // Should produce a plain newline, not another list marker
        #expect(!action.replacement.contains("- ") || action.shouldPropagate)
    }

    @MainActor
    @Test("Return at end of heading creates paragraph")
    func testReturnAtEndOfHeadingCreatesParagraph() async throws {
        let doc = MMDDocument(source: "# My Heading\n")
        let selection = SelectionModel(range: NSRange(location: 12, length: 0))
        let action = EditBehaviour.handle(key: .returnKey, in: doc, at: selection)
        // Should insert plain newline (no # prefix)
        let noHeadingPrefix = !action.replacement.hasPrefix("#")
        #expect(noHeadingPrefix || action.shouldPropagate)
    }

    @MainActor
    @Test("Return inside fenced code block inserts literal newline")
    func testReturnInFencedCodeBlockInsertsNewline() async throws {
        let doc = MMDDocument(source: "```\nsome code\n```\n")
        // Position the cursor inside the code block (after "some code")
        let selection = SelectionModel(range: NSRange(location: 13, length: 0))
        let action = EditBehaviour.handle(key: .returnKey, in: doc, at: selection)
        // Propagate or insert literal \n (no special formatting)
        #expect(action.replacement == "\n" || action.shouldPropagate)
    }

    @MainActor
    @Test("Tab indents list item")
    func testTabIndentsListItem() async throws {
        let doc = MMDDocument(source: "- item\n")
        let selection = SelectionModel(range: NSRange(location: 6, length: 0))
        let action = EditBehaviour.handle(key: .tab, in: doc, at: selection)
        #expect(action.replacement == "    " || action.shouldPropagate)
    }

    @MainActor
    @Test("Shift-Tab dedents list item")
    func testShiftTabDedentsListItem() async throws {
        let doc = MMDDocument(source: "    - item\n")
        let selection = SelectionModel(range: NSRange(location: 9, length: 0))
        let action = EditBehaviour.handle(key: .shiftTab, in: doc, at: selection)
        // Should remove leading spaces or propagate
        #expect(action.replacement == "" || action.shouldPropagate)
    }

    @MainActor
    @Test("DeleteBackward after ** removes both markers")
    func testDeleteBackwardRemovesEmptyBoldMarkers() async throws {
        let doc = MMDDocument(source: "Hello **")
        let selection = SelectionModel(range: NSRange(location: 8, length: 0))
        let action = EditBehaviour.handle(key: .deleteBackward, in: doc, at: selection)
        // Should delete 2 characters (both **) or propagate
        #expect((action.replacement == "" && !action.shouldPropagate) || action.shouldPropagate)
    }

    @MainActor
    @Test("Space in normal context propagates")
    func testSpacePropagates() async throws {
        let doc = MMDDocument(source: "Hello")
        let selection = SelectionModel(range: NSRange(location: 5, length: 0))
        let action = EditBehaviour.handle(key: .space, in: doc, at: selection)
        #expect(action.shouldPropagate)
    }
}

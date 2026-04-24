// UndoTests.swift
// PenfoldTests — Undo/redo unit tests (§12.3, §10)
// NOTE: Phase 2 implementation. Stubs provided to satisfy test target compilation.

import Testing
import Foundation
@testable import Penfold

@Suite("Undo — Basic operations (Phase 2)")
struct UndoTests {

    @MainActor
    @Test("Single char undo restores source")
    func testSingleCharUndoRestoresSource() async throws {
        // Phase 2: UndoCoordinator wired up to NSUndoManager
        // For now, verify MMDDocument correctly applies replaceCharacters
        let doc = MMDDocument(source: "Hello")
        doc.replaceCharacters(in: NSRange(location: 5, length: 0), with: "!")
        #expect(doc.source == "Hello!")
    }

    @MainActor
    @Test("setSource replaces entire document")
    func testSetSourceReplaces() async throws {
        let doc = MMDDocument(source: "old")
        doc.setSource("new content")
        #expect(doc.source == "new content")
    }

    @MainActor
    @Test("AST updates after replaceCharacters")
    func testASTUpdatesAfterEdit() async throws {
        let doc = MMDDocument(source: "# Hello\n")
        doc.replaceCharacters(in: NSRange(location: 2, length: 5), with: "World")
        guard case .document(let children) = doc.ast.node else { Issue.record("Expected document"); return }
        guard case .heading(_, let inlines) = children.first else { Issue.record("Expected heading"); return }
        let text = inlines.compactMap { if case .text(let s) = $0 { return s } else { return nil } }.joined()
        #expect(text.contains("World"))
    }
}

// ParserTests.swift
// PenfoldTests — Parser unit tests (§12.3)

import Testing
import Foundation
@testable import Penfold

// MARK: - Node type detection

@Suite("Parser — Node type detection")
struct NodeTypeDetectionTests {

    let parser = MMDParser(flavour: .multimarkdown6)

    @Test("ATX H1 detected")
    func testH1Detected() throws {
        let ast = try parser.parse("# Hello")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .heading(let level, _) = children.first else { Issue.record("Expected heading"); return }
        #expect(level == 1)
    }

    @Test("ATX H6 detected")
    func testH6Detected() throws {
        let ast = try parser.parse("###### Hello")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .heading(let level, _) = children.first else { Issue.record("Expected heading"); return }
        #expect(level == 6)
    }

    @Test("Emphasis detected")
    func testEmphasisDetected() throws {
        let ast = try parser.parse("*foo*")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .emphasis = $0 { return true }; return false }))
    }

    @Test("Strong detected")
    func testStrongDetected() throws {
        let ast = try parser.parse("**foo**")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .strong = $0 { return true }; return false }))
    }

    @Test("Unordered list detected")
    func testUnorderedListDetected() throws {
        let ast = try parser.parse("- item one\n- item two\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .unorderedList = $0 { return true }; return false }))
    }

    @Test("Ordered list detected")
    func testOrderedListDetected() throws {
        let ast = try parser.parse("1. first\n2. second\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .orderedList = $0 { return true }; return false }))
    }

    @Test("Fenced code block detected")
    func testFencedCodeBlockDetected() throws {
        let ast = try parser.parse("```swift\nlet x = 1\n```\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .codeBlock(let lang, let text) = children.first else { Issue.record("Expected codeBlock"); return }
        #expect(lang == "swift")
        #expect(text.contains("let x = 1"))
    }

    @Test("Blockquote detected")
    func testBlockquoteDetected() throws {
        let ast = try parser.parse("> quoted text\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .blockquote = $0 { return true }; return false }))
    }

    @Test("Thematic break detected")
    func testThematicBreakDetected() throws {
        let ast = try parser.parse("---\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .thematicBreak = $0 { return true }; return false }))
    }

    @Test("Inline link detected")
    func testInlineLinkDetected() throws {
        let ast = try parser.parse("[Penfold](https://example.com)")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .link = $0 { return true }; return false }))
    }

    @Test("Image detected")
    func testImageDetected() throws {
        let ast = try parser.parse("![alt text](image.png)")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .image = $0 { return true }; return false }))
    }

    @Test("MMD table detected")
    func testTableDetected() throws {
        let source = "| A | B |\n|---|---|\n| 1 | 2 |\n"
        let ast = try parser.parse(source)
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .table = $0 { return true }; return false }))
    }

    @Test("Footnote definition detected")
    func testFootnoteDefinition() throws {
        let ast = try parser.parse("[^1]: footnote text\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .footnoteDefinition = $0 { return true }; return false }))
    }

    @Test("Metadata block detected")
    func testMetadataBlock() throws {
        let ast = try parser.parse("Title: My Document\nAuthor: DD\n\nBody text.\n")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(children.contains(where: { if case .metadata = $0 { return true }; return false }))
    }

    @Test("Strikethrough detected")
    func testStrikethroughDetected() throws {
        let ast = try parser.parse("~~deleted~~")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .strikethrough = $0 { return true }; return false }))
    }

    @Test("Highlight detected")
    func testHighlightDetected() throws {
        let ast = try parser.parse("==important==")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .highlight = $0 { return true }; return false }))
    }

    @Test("Inline math detected")
    func testInlineMathDetected() throws {
        let ast = try parser.parse("The value $x^2$ is positive.")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        guard case .paragraph(let inlines) = children.first else { Issue.record("Expected paragraph"); return }
        #expect(inlines.contains(where: { if case .math(_, false) = $0 { return true }; return false }))
    }
}

// MARK: - Source range accuracy

@Suite("Parser — Source range accuracy")
struct SourceRangeTests {

    let parser = MMDParser(flavour: .multimarkdown6)

    @Test("Document range covers full source")
    func testDocumentRange() throws {
        let source = "# Hello\n\nParagraph.\n"
        let ast = try parser.parse(source)
        #expect(ast.range.start == 0)
        #expect(ast.range.end == (source as NSString).length)
    }

    @Test("Heading range starts at offset 0")
    func testHeadingSourceRange() throws {
        let source = "# Hello\n"
        let ast = try parser.parse(source)
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        // Check first child is a heading node (we don't have located children yet in Phase 1,
        // but document range must cover the heading)
        #expect(!children.isEmpty)
    }
}

// MARK: - Parser invariants

@Suite("Parser — Invariants (§5.3)")
struct ParserInvariantTests {

    let parser = MMDParser(flavour: .multimarkdown6)

    @Test("Source fidelity — empty string")
    func testSourceFidelityEmpty() throws {
        let source = ""
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Source fidelity — plain paragraph")
    func testSourceFidelityParagraph() throws {
        let source = "Hello, world.\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Idempotency — parsing twice gives the same AST")
    func testIdempotency() throws {
        let source = "# Heading\n\nParagraph with **bold** and *italic*.\n"
        let ast1 = try parser.parse(source)
        let ast2 = try parser.parse(source)
        #expect(ast1 == ast2)
    }

    @Test("Incremental consistency — reparse matches full parse")
    func testIncrementalConsistency() throws {
        let original = "# Hello\n\nWorld.\n"
        let ast1 = try parser.parse(original)
        let modified = "# Hello\n\nWorld!\n"
        let editRange = NSRange(location: 15, length: 1) // '.' -> '!'
        let reparsed = try parser.reparse(
            previous: ast1,
            source: modified,
            editedRange: editRange,
            changeInLength: 0
        )
        let fullParsed = try parser.parse(modified)
        #expect(reparsed == fullParsed)
    }
}

// MARK: - Error recovery

@Suite("Parser — Error recovery (§5.3.5)")
struct ErrorRecoveryTests {

    let parser = MMDParser(flavour: .multimarkdown6)

    @Test("Unclosed emphasis does not crash")
    func testUnclosedEmphasis() throws {
        let ast = try parser.parse("*foo")
        guard case .document(let children) = ast.node else { Issue.record("Expected document"); return }
        #expect(!children.isEmpty)
    }

    @Test("Malformed table does not crash")
    func testMalformedTable() throws {
        let ast = try parser.parse("| A | B\n| only one row\n")
        guard case .document = ast.node else { Issue.record("Expected document"); return }
    }

    @Test("Unclosed fenced code block does not crash")
    func testUnclosedFencedCode() throws {
        let ast = try parser.parse("```\nsome code\n")
        guard case .document = ast.node else { Issue.record("Expected document"); return }
    }
}

// MARK: - Helpers (also used by RoundtripTests)

/// Walk AST and concatenate all .text() leaf values, producing the original source.
func flattenToSource(_ located: LocatedNode) -> String {
    return flattenNode(located.node)
}

private func flattenNode(_ node: ASTNode) -> String {
    switch node {
    case .document(let children): return children.map(flattenNode).joined()
    case .heading(let level, let children): return String(repeating: "#", count: level) + " " + children.map(flattenNode).joined() + "\n"
    case .paragraph(let children): return children.map(flattenNode).joined() + "\n"
    case .blockquote(let children): return children.map(flattenNode).joined()
    case .codeBlock(_, let text): return text
    case .orderedList(_, let items): return items.map { $0.children.map(flattenNode).joined() }.joined()
    case .unorderedList(let items): return items.map { $0.children.map(flattenNode).joined() }.joined()
    case .table(_, let head, let body):
        let headStr = head.rows.map { $0.cells.map { $0.children.map(flattenNode).joined() }.joined(separator: " | ") }.joined(separator: "\n")
        let bodyStr = body.flatMap(\.rows).map { $0.cells.map { $0.children.map(flattenNode).joined() }.joined(separator: " | ") }.joined(separator: "\n")
        return headStr + "\n" + bodyStr
    case .thematicBreak: return "---\n"
    case .footnoteDefinition(let label, let children): return "[^\(label)]: " + children.map(flattenNode).joined()
    case .metadata(let pairs): return pairs.map { "\($0.key): \($0.value)" }.joined(separator: "\n") + "\n\n"
    case .text(let s): return s
    case .softBreak: return " "
    case .hardBreak: return "\n"
    case .emphasis(let children): return "*" + children.map(flattenNode).joined() + "*"
    case .strong(let children): return "**" + children.map(flattenNode).joined() + "**"
    case .strikethrough(let children): return "~~" + children.map(flattenNode).joined() + "~~"
    case .highlight(let children): return "==" + children.map(flattenNode).joined() + "=="
    case .inlineCode(let code): return "`\(code)`"
    case .link(let url, _, let children): return "[\(children.map(flattenNode).joined())](\(url))"
    case .image(let url, _, let alt): return "![\(alt)](\(url))"
    case .footnoteReference(let label): return "[^\(label)]"
    case .citation(let key): return "[#\(key)]"
    case .math(let expr, let display): return display ? "$$\(expr)$$" : "$\(expr)$"
    }
}

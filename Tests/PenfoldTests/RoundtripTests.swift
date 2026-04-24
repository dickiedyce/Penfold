// RoundtripTests.swift
// PenfoldTests — Source fidelity and HTML output roundtrip tests (§12.3, Phase 4)

import Testing
import Foundation
@testable import Penfold

@Suite("Roundtrip — Source fidelity")
struct RoundtripTests {

    let parser = MMDParser(flavour: .multimarkdown6)

    @Test("Empty document roundtrips")
    func testEmptyRoundtrip() throws {
        let source = ""
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Plain paragraph roundtrips")
    func testParagraphRoundtrip() throws {
        let source = "Hello, world.\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Heading roundtrip")
    func testHeadingRoundtrip() throws {
        let source = "# Title\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Emphasis roundtrip")
    func testEmphasisRoundtrip() throws {
        let source = "This is *important*.\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Strong roundtrip")
    func testStrongRoundtrip() throws {
        let source = "This is **bold**.\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Inline code roundtrip")
    func testInlineCodeRoundtrip() throws {
        let source = "Use `let` keyword.\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }

    @Test("Link roundtrip")
    func testLinkRoundtrip() throws {
        let source = "[Example](https://example.com)\n"
        let ast = try parser.parse(source)
        #expect(flattenToSource(ast) == source)
    }
}

@Suite("Roundtrip — HTML export (Phase 4)")
struct HTMLRoundtripTests {

    @MainActor
    @Test("H1 exports as <h1>")
    func testH1ExportsAsH1() async throws {
        let doc = MMDDocument(source: "# Hello\n")
        let html = doc.exportHTML()
        #expect(html.contains("<h1 id=\"hello\">Hello</h1>"))
    }

    @MainActor
    @Test("Paragraph exports as <p>")
    func testParagraphExportsAsP() async throws {
        let doc = MMDDocument(source: "A paragraph.\n")
        let html = doc.exportHTML()
        #expect(html.contains("<p>"))
        #expect(html.contains("</p>"))
    }

    @MainActor
    @Test("Strong exports as <strong>")
    func testStrongExportsAsStrong() async throws {
        let doc = MMDDocument(source: "**bold**\n")
        let html = doc.exportHTML()
        #expect(html.contains("<strong>"))
    }

    @MainActor
    @Test("Code block exports as <pre><code>")
    func testCodeBlockExports() async throws {
        let doc = MMDDocument(source: "```\nlet x = 1\n```\n")
        let html = doc.exportHTML()
        #expect(html.contains("<pre>"))
        #expect(html.contains("<code>"))
    }

    @MainActor
    @Test("Unordered list exports as <ul>")
    func testUnorderedListExports() async throws {
        let doc = MMDDocument(source: "- apple\n- banana\n")
        let html = doc.exportHTML()
        #expect(html.contains("<ul>"))
        #expect(html.contains("<li>"))
    }

    @MainActor
    @Test("Thematic break exports as <hr />")
    func testThematicBreakExports() async throws {
        let doc = MMDDocument(source: "---\n")
        let html = doc.exportHTML()
        #expect(html.contains("<hr />"))
    }
}

// MARK: - MMD6 fixture-based tests

@Suite("Roundtrip — MMD6 fixtures")
struct MMD6FixtureTests {

    let parser = MMDParser(flavour: .multimarkdown6)
    let exporter = HTMLExporter()

    // Fixtures compared against real MMD6 CLI output (normalizer strips heading IDs)
    @Test("MMD6 fixture", arguments: [
        "ATXHeadings", "Paragraph", "Emphasis", "Links",
        "Lists", "Code", "Blockquote", "ThematicBreak"
    ])
    func testMMD6Fixture(name: String) throws {
        let fixture = try FixtureLoader.loadFixture(name: name, subdir: "mmd6")
        let ast = try parser.parse(fixture.source)
        let html = exporter.renderFragment(ast.node)
        let normalized = HTMLNormalizer.normalize(html)
        let expected = HTMLNormalizer.normalize(fixture.expectedHTML)
        #expect(normalized == expected)
    }
}

// MARK: - Custom extension fixture tests

@Suite("Roundtrip — Custom extension fixtures")
struct CustomFixtureTests {

    let parser = MMDParser(flavour: .multimarkdown6)
    let exporter = HTMLExporter()

    // Fixtures compared against pre-saved Penfold reference HTML
    @Test("Custom fixture", arguments: ["HelloWorld", "Highlight", "Strikethrough", "Math"])
    func testCustomFixture(name: String) throws {
        let fixture = try FixtureLoader.loadFixture(name: name, subdir: "custom")
        let ast = try parser.parse(fixture.source)
        let html = exporter.renderFragment(ast.node)
        let normalized = HTMLNormalizer.normalize(html)
        let expected = HTMLNormalizer.normalize(fixture.expectedHTML)
        #expect(normalized == expected)
    }
}

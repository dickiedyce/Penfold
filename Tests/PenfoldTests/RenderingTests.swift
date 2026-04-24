// RenderingTests.swift
// PenfoldTests — Renderer unit tests (§12.3)

import Testing
import Foundation
#if canImport(AppKit)
import AppKit
#endif
@testable import Penfold

@Suite("Renderer — Attribute coverage")
struct AttributeCoverageTests {

    let parser = MMDParser(flavour: .multimarkdown6)
    let renderer = AttributedStringRenderer(theme: DefaultTheme())

    @Test("All characters have .mmdASTNode attribute")
    func testAllCharactersHaveASTNodeAttribute() throws {
        let ast = try parser.parse("# Hello\n\nParagraph with **bold**.\n")
        let rendered = renderer.render(ast)
        var allHaveAttribute = true
        rendered.enumerateAttribute(.mmdASTNode, in: NSRange(location: 0, length: rendered.length)) { value, _, _ in
            if value == nil { allHaveAttribute = false }
        }
        #expect(allHaveAttribute)
    }

    @Test("Heading uses bold font")
    func testHeadingFontApplied() throws {
        let ast = try parser.parse("# Heading\n")
        let rendered = renderer.render(ast)
        guard rendered.length > 0 else { Issue.record("Empty render"); return }
        let font = rendered.attribute(.font, at: 0, effectiveRange: nil) as? PlatformFont
        #expect(font != nil)
        #expect(font!.pointSize >= 20)
    }

    @Test("Code block uses monospace font")
    func testCodeBlockFontIsMonospace() throws {
        let ast = try parser.parse("```\nlet x = 1\n```\n")
        let rendered = renderer.render(ast)
        // Find a character in the code block range
        var monoFound = false
        rendered.enumerateAttribute(.font, in: NSRange(location: 0, length: rendered.length)) { value, _, _ in
            if let font = value as? PlatformFont, font.isFixedPitch { monoFound = true }
        }
        #expect(monoFound)
    }

    @Test("Link has foreground color attribute")
    func testLinkColorApplied() throws {
        let ast = try parser.parse("[click here](https://example.com)")
        let rendered = renderer.render(ast)
        var linkColorFound = false
        rendered.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: rendered.length)) { value, _, _ in
            if value != nil { linkColorFound = true }
        }
        #expect(linkColorFound)
    }
}

@Suite("Renderer — Theme compliance")
struct ThemeComplianceTests {

    let parser = MMDParser(flavour: .multimarkdown6)

    @Test("Custom theme body font is applied to paragraphs")
    func testCustomThemeRespected() throws {
        struct BigTheme: MMDTheme {
            var headingFont: (Int) -> PlatformFont = { _ in
                #if canImport(AppKit)
                return NSFont.systemFont(ofSize: 40, weight: .bold)
                #else
                return UIFont.systemFont(ofSize: 40, weight: .bold)
                #endif
            }
            var headingColor: (Int) -> PlatformColor = { _ in .red }
            var bodyFont: PlatformFont = {
                #if canImport(AppKit)
                return NSFont.systemFont(ofSize: 99)
                #else
                return UIFont.systemFont(ofSize: 99)
                #endif
            }()
            var bodyColor: PlatformColor = .red
            var codeFont: PlatformFont = {
                #if canImport(AppKit)
                return NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
                #else
                return UIFont.monospacedSystemFont(ofSize: 13, weight: .regular)
                #endif
            }()
            var codeBackgroundColor: PlatformColor = .blue
            var blockquoteBorderColor: PlatformColor = .blue
            var blockquoteTextColor: PlatformColor = .blue
            var tableHeaderBackgroundColor: PlatformColor = .blue
            var tableBorderColor: PlatformColor = .blue
            var linkColor: PlatformColor = .green
            var inlineCodeFont: PlatformFont = {
                #if canImport(AppKit)
                return NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
                #else
                return UIFont.monospacedSystemFont(ofSize: 13, weight: .regular)
                #endif
            }()
            var inlineCodeBackgroundColor: PlatformColor = .yellow
            var strikethroughColor: PlatformColor = .gray
            var highlightBackgroundColor: PlatformColor = .yellow
            var paragraphSpacingBefore: CGFloat = 0
            var paragraphSpacingAfter: CGFloat = 4
            var headingSpacingAfter: (Int) -> CGFloat = { _ in 4 }
        }

        let renderer = AttributedStringRenderer(theme: BigTheme())
        let ast = try parser.parse("A paragraph.\n")
        let rendered = renderer.render(ast)
        guard rendered.length > 0 else { Issue.record("Empty render"); return }
        let font = rendered.attribute(.font, at: 0, effectiveRange: nil) as? PlatformFont
        #expect(font?.pointSize == 99)
    }
}

@Suite("Renderer — Syntax chrome (§6.4.3)")
struct SyntaxChromeTests {

    @Test("mmdSyntaxChrome attribute can be set and read back")
    func testSyntaxChromeAttributeRoundtrip() {
        let str = NSMutableAttributedString(string: "# Hello")
        str.addAttribute(.mmdSyntaxChrome, value: true, range: NSRange(location: 0, length: 1))
        let val = str.attribute(.mmdSyntaxChrome, at: 0, effectiveRange: nil) as? Bool
        #expect(val == true)
    }
}

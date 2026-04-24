// AttributedStringRenderer.swift
// Penfold — AST → NSAttributedString renderer (§6.2)

import Foundation
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

public struct AttributedStringRenderer {
    public let theme: any MMDTheme

    public init(theme: any MMDTheme = DefaultTheme()) {
        self.theme = theme
    }

    // MARK: Public API

    /// Render entire AST to NSAttributedString.
    public func render(_ located: LocatedNode) -> NSAttributedString {
        let result = NSMutableAttributedString()
        renderNode(located.node, into: result, range: located.range)
        return result
    }

    /// Incremental re-render — updates only the dirty range.
    public func renderIncremental(
        previous: NSAttributedString,
        updatedNodes: [LocatedNode],
        in dirtyRange: NSRange
    ) -> NSAttributedString {
        // Phase 1: full re-render of all updated nodes
        let result = previous.mutableCopy() as! NSMutableAttributedString
        for located in updatedNodes {
            let partial = renderNode(located.node, range: located.range)
            let nsRange = NSRange(location: located.range.start, length: located.range.end - located.range.start)
            if nsRange.location + nsRange.length <= result.length {
                result.replaceCharacters(in: nsRange, with: partial)
            }
        }
        return result
    }

    // MARK: Private rendering

    @discardableResult
    private func renderNode(_ node: ASTNode, into output: NSMutableAttributedString, range: SourceRange) -> NSMutableAttributedString {
        let partial = renderNode(node, range: range)
        output.append(partial)
        return output
    }

    private func renderNode(_ node: ASTNode, range: SourceRange) -> NSAttributedString {
        let result = NSMutableAttributedString()
        switch node {
        case .document(let children):
            for child in children {
                result.append(renderNode(child, range: range))
            }
        case .heading(let level, let children):
            let text = inlineText(children)
            let attrs = headingAttributes(level: level, range: range)
            result.append(NSAttributedString(string: text + "\n", attributes: attrs))
        case .paragraph(let children):
            result.append(renderInlines(children, baseAttributes: paragraphAttributes(range: range)))
            result.append(NSAttributedString(string: "\n", attributes: paragraphAttributes(range: range)))
        case .blockquote(let children):
            let attrs = blockquoteAttributes(range: range)
            for child in children {
                let childStr = renderNode(child, range: range)
                result.append(childStr)
            }
            _ = attrs
        case .codeBlock(_, let text):
            let attrs = codeBlockAttributes(range: range)
            result.append(NSAttributedString(string: text + "\n", attributes: attrs))
        case .orderedList(let start, let items):
            for (i, item) in items.enumerated() {
                let prefix = "\(start + i). "
                let attrs = paragraphAttributes(range: range)
                result.append(NSAttributedString(string: prefix, attributes: attrs))
                for child in item.children {
                    result.append(renderNode(child, range: range))
                }
            }
        case .unorderedList(let items):
            for item in items {
                let attrs = paragraphAttributes(range: range)
                result.append(NSAttributedString(string: "• ", attributes: attrs))
                for child in item.children {
                    result.append(renderNode(child, range: range))
                }
            }
        case .table(_, let head, let body):
            for row in head.rows {
                result.append(renderTableRow(row, isHeader: true, range: range))
            }
            for section in body {
                for row in section.rows {
                    result.append(renderTableRow(row, isHeader: false, range: range))
                }
            }
        case .thematicBreak:
            let attrs = paragraphAttributes(range: range)
            result.append(NSAttributedString(string: "───────────────────\n", attributes: attrs))
        case .footnoteDefinition(let label, let children):
            let attrs = paragraphAttributes(range: range)
            result.append(NSAttributedString(string: "[\(label)]: ", attributes: attrs))
            result.append(renderInlines(children, baseAttributes: attrs))
            result.append(NSAttributedString(string: "\n", attributes: attrs))
        case .metadata:
            break // Metadata is not rendered in the editor body
        case .text(let str):
            result.append(NSAttributedString(string: str, attributes: paragraphAttributes(range: range)))
        case .softBreak:
            result.append(NSAttributedString(string: " ", attributes: paragraphAttributes(range: range)))
        case .hardBreak:
            result.append(NSAttributedString(string: "\n", attributes: paragraphAttributes(range: range)))
        case .emphasis(let children):
            let attrs = emphasisAttributes(range: range)
            result.append(renderInlines(children, baseAttributes: attrs))
        case .strong(let children):
            let attrs = strongAttributes(range: range)
            result.append(renderInlines(children, baseAttributes: attrs))
        case .strikethrough(let children):
            let attrs = strikethroughAttributes(range: range)
            result.append(renderInlines(children, baseAttributes: attrs))
        case .highlight(let children):
            let attrs = highlightAttributes(range: range)
            result.append(renderInlines(children, baseAttributes: attrs))
        case .inlineCode(let code):
            let attrs = inlineCodeAttributes(range: range)
            result.append(NSAttributedString(string: code, attributes: attrs))
        case .link(let url, _, let children):
            var attrs = paragraphAttributes(range: range)
            attrs[.foregroundColor] = theme.linkColor
            attrs[.link] = url
            attrs[.mmdLinkURL] = url
            result.append(renderInlines(children, baseAttributes: attrs))
        case .image(_, _, let alt):
            let attrs = paragraphAttributes(range: range)
            result.append(NSAttributedString(string: "[\(alt)]", attributes: attrs))
        case .footnoteReference(let label):
            let attrs = paragraphAttributes(range: range)
            result.append(NSAttributedString(string: "[\(label)]", attributes: attrs))
        case .citation(let key):
            let attrs = paragraphAttributes(range: range)
            result.append(NSAttributedString(string: "[\(key)]", attributes: attrs))
        case .math(let expr, _):
            let attrs = inlineCodeAttributes(range: range)
            result.append(NSAttributedString(string: expr, attributes: attrs))
        }
        return result
    }

    private func renderInlines(_ nodes: [ASTNode], baseAttributes: [NSAttributedString.Key: Any]) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for node in nodes {
            result.append(renderNode(node, range: SourceRange(start: 0, end: 0)))
        }
        // Apply base attributes where not already set
        result.enumerateAttributes(in: NSRange(location: 0, length: result.length)) { existing, range, _ in
            for (key, value) in baseAttributes where existing[key] == nil {
                result.addAttribute(key, value: value, range: range)
            }
        }
        return result
    }

    private func renderTableRow(_ row: TableRow, isHeader: Bool, range: SourceRange) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for cell in row.cells {
            let attrs = isHeader ? tableHeaderAttributes(range: range) : paragraphAttributes(range: range)
            result.append(renderInlines(cell.children, baseAttributes: attrs))
            result.append(NSAttributedString(string: "\t", attributes: attrs))
        }
        result.append(NSAttributedString(string: "\n", attributes: paragraphAttributes(range: range)))
        return result
    }

    // MARK: - Inline text extraction

    private func inlineText(_ nodes: [ASTNode]) -> String {
        nodes.compactMap { node -> String? in
            if case .text(let s) = node { return s }
            return nil
        }.joined()
    }

    // MARK: - Attribute builders

    private func base(range: SourceRange) -> [NSAttributedString.Key: Any] {
        return [.mmdASTNode: range]  // placeholder; Phase 2 stores LocatedNode
    }

    private func paragraphAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = base(range: range)
        attrs[.font] = theme.bodyFont
        attrs[.foregroundColor] = theme.bodyColor
        let ps = NSMutableParagraphStyle()
        ps.paragraphSpacingBefore = theme.paragraphSpacingBefore
        ps.paragraphSpacing = theme.paragraphSpacingAfter
        attrs[.paragraphStyle] = ps
        return attrs
    }

    private func headingAttributes(level: Int, range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = base(range: range)
        attrs[.font] = theme.headingFont(level)
        attrs[.foregroundColor] = theme.headingColor(level)
        let ps = NSMutableParagraphStyle()
        ps.paragraphSpacing = theme.headingSpacingAfter(level)
        attrs[.paragraphStyle] = ps
        return attrs
    }

    private func codeBlockAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = base(range: range)
        attrs[.font] = theme.codeFont
        attrs[.backgroundColor] = theme.codeBackgroundColor
        return attrs
    }

    private func blockquoteAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = base(range: range)
        attrs[.font] = theme.bodyFont
        attrs[.foregroundColor] = theme.blockquoteTextColor
        return attrs
    }

    private func emphasisAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = paragraphAttributes(range: range)
        #if canImport(AppKit)
        let descriptor = theme.bodyFont.fontDescriptor.withSymbolicTraits(.italic)
        attrs[.font] = NSFont(descriptor: descriptor, size: theme.bodyFont.pointSize) ?? theme.bodyFont
        #elseif canImport(UIKit)
        let descriptor = theme.bodyFont.fontDescriptor.withSymbolicTraits(.traitItalic) ?? theme.bodyFont.fontDescriptor
        attrs[.font] = UIFont(descriptor: descriptor, size: theme.bodyFont.pointSize)
        #endif
        return attrs
    }

    private func strongAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = paragraphAttributes(range: range)
        #if canImport(AppKit)
        let descriptor = theme.bodyFont.fontDescriptor.withSymbolicTraits(.bold)
        attrs[.font] = NSFont(descriptor: descriptor, size: theme.bodyFont.pointSize) ?? theme.bodyFont
        #elseif canImport(UIKit)
        let descriptor = theme.bodyFont.fontDescriptor.withSymbolicTraits(.traitBold) ?? theme.bodyFont.fontDescriptor
        attrs[.font] = UIFont(descriptor: descriptor, size: theme.bodyFont.pointSize)
        #endif
        return attrs
    }

    private func strikethroughAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = paragraphAttributes(range: range)
        attrs[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
        attrs[.strikethroughColor] = theme.strikethroughColor
        return attrs
    }

    private func highlightAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = paragraphAttributes(range: range)
        attrs[.backgroundColor] = theme.highlightBackgroundColor
        return attrs
    }

    private func inlineCodeAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = base(range: range)
        attrs[.font] = theme.inlineCodeFont
        attrs[.backgroundColor] = theme.inlineCodeBackgroundColor
        return attrs
    }

    private func tableHeaderAttributes(range: SourceRange) -> [NSAttributedString.Key: Any] {
        var attrs = paragraphAttributes(range: range)
        #if canImport(AppKit)
        let descriptor = theme.bodyFont.fontDescriptor.withSymbolicTraits(.bold)
        attrs[.font] = NSFont(descriptor: descriptor, size: theme.bodyFont.pointSize) ?? theme.bodyFont
        #elseif canImport(UIKit)
        let descriptor = theme.bodyFont.fontDescriptor.withSymbolicTraits(.traitBold) ?? theme.bodyFont.fontDescriptor
        attrs[.font] = UIFont(descriptor: descriptor, size: theme.bodyFont.pointSize)
        #endif
        attrs[.backgroundColor] = theme.tableHeaderBackgroundColor
        return attrs
    }
}



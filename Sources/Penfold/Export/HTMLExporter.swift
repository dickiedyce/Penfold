// HTMLExporter.swift
// Penfold — Pure-Swift AST → HTML exporter (§11, Phase 4)

import Foundation

public struct HTMLExporter {
    public init() {}

    /// Produce a standalone HTML document.
    @MainActor
    public func export(_ document: MMDDocument) -> String {
        let fragment = exportFragment(document)
        return """
        <!DOCTYPE html>
        <html>
        <head><meta charset="utf-8"><title>Document</title></head>
        <body>
        \(fragment)
        </body>
        </html>
        """
    }

    /// Produce an HTML fragment (no <html>/<body> wrapper).
    @MainActor
    public func exportFragment(_ document: MMDDocument) -> String {
        return renderNode(document.ast.node)
    }

    // MARK: - Node rendering

    private func renderNode(_ node: ASTNode) -> String {
        switch node {
        case .document(let children):
            return children.map(renderNode).joined()
        case .heading(let level, let children):
            return "<h\(level)>\(renderInlines(children))</h\(level)>\n"
        case .paragraph(let children):
            return "<p>\(renderInlines(children))</p>\n"
        case .blockquote(let children):
            return "<blockquote>\n\(children.map(renderNode).joined())</blockquote>\n"
        case .codeBlock(let lang, let text):
            let langAttr = lang.map { " class=\"language-\($0)\"" } ?? ""
            return "<pre><code\(langAttr)>\(escape(text))</code></pre>\n"
        case .orderedList(let start, let items):
            let attr = start != 1 ? " start=\"\(start)\"" : ""
            let lis = items.map { "<li>\(renderListItem($0))</li>" }.joined(separator: "\n")
            return "<ol\(attr)>\n\(lis)\n</ol>\n"
        case .unorderedList(let items):
            let lis = items.map { item -> String in
                var content = renderListItem(item)
                if let checked = item.checked {
                    let box = checked ? "&#9745;" : "&#9744;"
                    content = "\(box) \(content)"
                }
                return "<li>\(content)</li>"
            }.joined(separator: "\n")
            return "<ul>\n\(lis)\n</ul>\n"
        case .table(let caption, let head, let body):
            var html = "<table>\n"
            if let caption { html += "<caption>\(escape(caption))</caption>\n" }
            html += "<thead>\n"
            for row in head.rows { html += renderTableRow(row, isHeader: true) }
            html += "</thead>\n<tbody>\n"
            for section in body { for row in section.rows { html += renderTableRow(row, isHeader: false) } }
            html += "</tbody>\n</table>\n"
            return html
        case .thematicBreak:
            return "<hr>\n"
        case .footnoteDefinition(let label, let children):
            return "<div id=\"fn:\(escape(label))\" class=\"footnote\">\(renderInlines(children))</div>\n"
        case .metadata:
            return "" // Metadata is not rendered in HTML body
        case .text, .softBreak, .hardBreak, .emphasis, .strong, .strikethrough, .highlight,
             .inlineCode, .link, .image, .footnoteReference, .citation, .math:
            return renderInline(node)
        }
    }

    private func renderInlines(_ nodes: [ASTNode]) -> String {
        nodes.map(renderInline).joined()
    }

    private func renderInline(_ node: ASTNode) -> String {
        switch node {
        case .text(let s): return escape(s)
        case .softBreak: return " "
        case .hardBreak: return "<br>\n"
        case .emphasis(let children): return "<em>\(renderInlines(children))</em>"
        case .strong(let children): return "<strong>\(renderInlines(children))</strong>"
        case .strikethrough(let children): return "<del>\(renderInlines(children))</del>"
        case .highlight(let children): return "<mark>\(renderInlines(children))</mark>"
        case .inlineCode(let code): return "<code>\(escape(code))</code>"
        case .link(let url, let title, let children):
            let titleAttr = title.map { " title=\"\(escape($0))\"" } ?? ""
            return "<a href=\"\(escape(url))\"\(titleAttr)>\(renderInlines(children))</a>"
        case .image(let url, let title, let alt):
            let titleAttr = title.map { " title=\"\(escape($0))\"" } ?? ""
            return "<img src=\"\(escape(url))\" alt=\"\(escape(alt))\"\(titleAttr)>"
        case .footnoteReference(let label):
            return "<sup><a href=\"#fn:\(escape(label))\">\(escape(label))</a></sup>"
        case .citation(let key):
            return "<span class=\"citation\">\(escape(key))</span>"
        case .math(let expr, let display):
            return display ? "<p>\\[\(expr)\\]</p>" : "\\(\(expr)\\)"
        default:
            return renderNode(node)
        }
    }

    private func renderListItem(_ item: ListItem) -> String {
        item.children.map(renderNode).joined()
    }

    private func renderTableRow(_ row: TableRow, isHeader: Bool) -> String {
        let tag = isHeader ? "th" : "td"
        let cells = row.cells.map { cell -> String in
            let align = cell.alignment != .none ? " style=\"text-align:\(alignmentCSS(cell.alignment))\"" : ""
            return "<\(tag)\(align)>\(renderInlines(cell.children))</\(tag)>"
        }.joined()
        return "<tr>\(cells)</tr>\n"
    }

    // MARK: - Helpers

    private func escape(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func alignmentCSS(_ alignment: TableCell.TextAlignment) -> String {
        switch alignment {
        case .left: return "left"
        case .center: return "center"
        case .right: return "right"
        case .none: return "left"
        }
    }
}

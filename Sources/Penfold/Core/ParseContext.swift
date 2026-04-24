// ParseContext.swift
// Penfold — Internal recursive-descent parse context (§5)
// All index arithmetic uses UTF-16 offsets to match NSRange conventions.

import Foundation

struct ParseContext {
    let source: String
    let flavour: MMDFlavour
    private let utf16: String.UTF16View
    private var pos: String.UTF16View.Index
    var diagnostics: [ParseError] = []

    init(source: String, flavour: MMDFlavour) {
        self.source = source
        self.flavour = flavour
        self.utf16 = source.utf16
        self.pos = source.utf16.startIndex
    }

    // MARK: - UTF-16 offset helpers

    private var utf16Offset: Int {
        utf16.distance(from: utf16.startIndex, to: pos)
    }

    private func offset(of index: String.UTF16View.Index) -> Int {
        utf16.distance(from: utf16.startIndex, to: index)
    }

    private var isAtEnd: Bool { pos == utf16.endIndex }

    // MARK: - Document entry point

    mutating func parseDocument() -> LocatedNode {
        let start = pos
        var children: [LocatedNode] = []

        // Phase 1: metadata block — try YAML front matter (---) first, then MMD key:value
        if flavour.contains(.metadata) {
            if let meta = parseYAMLFrontMatter() {
                children.append(meta)
            } else if let meta = parseMetadataBlock() {
                children.append(meta)
            }
        }

        while !isAtEnd {
            skipBlankLines()
            guard !isAtEnd else { break }
            let block = parseBlock()
            children.append(block)
        }

        let end = utf16.endIndex
        let range = SourceRange(start: offset(of: start), end: offset(of: end))
        return LocatedNode(node: .document(children: children.map(\.node)), range: range)
    }

    // MARK: - Block parsers

    private mutating func parseBlock() -> LocatedNode {
        // ATX heading
        if let heading = parseATXHeading() { return heading }
        // Setext heading (requires look-ahead — handled inside parseParagraph)
        // Thematic break
        if let br = parseThematicBreak() { return br }
        // Fenced code block
        if let code = parseFencedCodeBlock() { return code }
        // Blockquote
        if let bq = parseBlockquote() { return bq }
        // Unordered list
        if let ul = parseUnorderedList() { return ul }
        // Ordered list
        if let ol = parseOrderedList() { return ol }
        // Table (MMD)
        if flavour.contains(.tables), let table = parseTable() { return table }
        // Footnote definition
        if flavour.contains(.footnotes), let fn = parseFootnoteDefinition() { return fn }
        // Fallback: paragraph (may be setext heading)
        return parseParagraph()
    }

    // MARK: ATX Headings

    private mutating func parseATXHeading() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        var level = 0
        while !isAtEnd, currentChar() == Character("#"), level < 6 {
            advance()
            level += 1
        }
        guard level > 0 else { pos = saved; return nil }
        // Must be followed by space or end-of-line
        if !isAtEnd, currentChar() != " ", currentChar() != "\t", currentChar() != "\n" {
            pos = saved; return nil
        }
        skipSpaces()
        let contentStart = utf16Offset
        var line = consumeLine()
        // Strip optional trailing #+ and spaces
        while line.hasSuffix("#") { line = String(line.dropLast()) }
        line = line.trimmingCharacters(in: .init(charactersIn: " \t"))
        let inlines = parseInlines(line, baseOffset: contentStart)
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .heading(level: level, children: inlines.map(\.node)), range: range)
    }

    // MARK: Thematic break

    private mutating func parseThematicBreak() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        skipSpaces(max: 3)
        guard !isAtEnd else { pos = saved; return nil }
        let ch = currentChar()
        guard ch == "-" || ch == "*" || ch == "_" else { pos = saved; return nil }
        var count = 0
        while !isAtEnd, currentChar() == ch || currentChar() == " " || currentChar() == "\t" {
            if currentChar() == ch { count += 1 }
            advance()
        }
        guard count >= 3, isAtEnd || currentChar() == "\n" else { pos = saved; return nil }
        if !isAtEnd { advance() } // consume \n
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .thematicBreak, range: range)
    }

    // MARK: Fenced code block

    private mutating func parseFencedCodeBlock() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        skipSpaces(max: 3)
        guard !isAtEnd else { pos = saved; return nil }
        let fence = currentChar()
        guard fence == "`" || fence == "~" else { pos = saved; return nil }
        var fenceLen = 0
        while !isAtEnd, currentChar() == fence { advance(); fenceLen += 1 }
        guard fenceLen >= 3 else { pos = saved; return nil }
        skipSpaces()
        let lang = consumeLine().trimmingCharacters(in: .whitespaces)
        var content = ""
        while !isAtEnd {
            let savedLine = pos
            skipSpaces(max: 3)
            var closingFenceLen = 0
            while !isAtEnd, currentChar() == fence { advance(); closingFenceLen += 1 }
            if closingFenceLen >= fenceLen {
                skipSpaces()
                if isAtEnd || currentChar() == "\n" {
                    if !isAtEnd { advance() }
                    break
                }
            }
            pos = savedLine
            content += consumeLine() + "\n"
        }
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .codeBlock(language: lang.isEmpty ? nil : lang, text: content), range: range)
    }

    // MARK: Blockquote

    private mutating func parseBlockquote() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        guard !isAtEnd, currentChar() == ">" else { pos = saved; return nil }
        var raw = ""
        while !isAtEnd, currentChar() == ">" {
            advance() // consume >
            if !isAtEnd, currentChar() == " " { advance() }
            raw += consumeLine() + "\n"
            skipBlankLines()
        }
        var inner = ParseContext(source: raw, flavour: flavour)
        let innerDoc = inner.parseDocument()
        let children: [ASTNode]
        if case .document(let ch) = innerDoc.node { children = ch } else { children = [] }
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .blockquote(children: children), range: range)
    }

    // MARK: Lists

    private mutating func parseUnorderedList() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        guard !isAtEnd else { return nil }
        let marker = currentChar()
        guard marker == "-" || marker == "*" || marker == "+" else { pos = saved; return nil }
        // Must be followed by space
        let next = peekChar(offset: 1)
        guard next == " " || next == "\t" else { pos = saved; return nil }
        var items: [ListItem] = []
        while !isAtEnd, currentChar() == marker {
            guard peekChar(offset: 1) == " " || peekChar(offset: 1) == "\t" else { break }
            advance() // marker
            advance() // space
            let itemContent = consumeListItemContent()
            let checked = parseTaskListCheck(itemContent)
            let cleanContent = checked != nil ? stripTaskListPrefix(itemContent) : itemContent
            var ctx = ParseContext(source: cleanContent, flavour: flavour)
            let doc = ctx.parseDocument()
            let children: [ASTNode] = {
                if case .document(let ch) = doc.node { return ch }
                return []
            }()
            items.append(ListItem(checked: checked, children: children))
            skipBlankLines()
        }
        guard !items.isEmpty else { pos = saved; return nil }
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .unorderedList(items: items), range: range)
    }

    private mutating func parseOrderedList() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        guard !isAtEnd else { return nil }
        // Match digits followed by . or )
        var digits = ""
        var lookahead = pos
        while lookahead < utf16.endIndex {
            let u = utf16[lookahead]
            let c = Character(UnicodeScalar(u)!)
            guard c.isNumber else { break }
            digits.append(c)
            lookahead = utf16.index(after: lookahead)
        }
        guard !digits.isEmpty, lookahead < utf16.endIndex else { pos = saved; return nil }
        let delimChar = Character(UnicodeScalar(utf16[lookahead])!)
        guard delimChar == "." || delimChar == ")" else { pos = saved; return nil }
        let afterDelim = utf16.index(after: lookahead)
        guard afterDelim < utf16.endIndex else { pos = saved; return nil }
        let spaceChar = Character(UnicodeScalar(utf16[afterDelim])!)
        guard spaceChar == " " || spaceChar == "\t" else { pos = saved; return nil }
        let startNum = Int(digits) ?? 1
        var items: [ListItem] = []
        while !isAtEnd {
            // Check for ordered list marker
            var d = ""
            var lh = pos
            while lh < utf16.endIndex {
                let u = utf16[lh]
                let c = Character(UnicodeScalar(u)!)
                guard c.isNumber else { break }
                d.append(c); lh = utf16.index(after: lh)
            }
            guard !d.isEmpty, lh < utf16.endIndex else { break }
            let dc = Character(UnicodeScalar(utf16[lh])!)
            guard dc == delimChar else { break }
            let al = utf16.index(after: lh)
            guard al < utf16.endIndex else { break }
            let sc = Character(UnicodeScalar(utf16[al])!)
            guard sc == " " || sc == "\t" else { break }
            pos = utf16.index(after: al) // skip marker + delimiter + space
            let itemContent = consumeListItemContent()
            var ctx = ParseContext(source: itemContent, flavour: flavour)
            let doc = ctx.parseDocument()
            let children: [ASTNode] = {
                if case .document(let ch) = doc.node { return ch }
                return []
            }()
            items.append(ListItem(checked: nil, children: children))
            skipBlankLines()
        }
        guard !items.isEmpty else { pos = saved; return nil }
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .orderedList(start: startNum, items: items), range: range)
    }

    // MARK: Table (MMD pipe tables)

    private mutating func parseTable() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        // Collect lines that look like table rows
        var rawLines: [String] = []
        while !isAtEnd {
            let line = peekLine()
            if line.contains("|") || line.hasPrefix("|") {
                _ = consumeLine()
                rawLines.append(line)
            } else if line.allSatisfy({ $0 == "-" || $0 == "|" || $0 == ":" || $0 == " " }) && !line.isEmpty {
                _ = consumeLine()
                rawLines.append(line)
            } else {
                break
            }
        }
        guard rawLines.count >= 2 else { pos = saved; return nil }
        // Find separator row (contains only -, |, :, spaces)
        guard let sepIdx = rawLines.firstIndex(where: { isSeparatorRow($0) }) else {
            pos = saved; return nil
        }
        let headLines = Array(rawLines[0..<sepIdx])
        let bodyLines = Array(rawLines[(sepIdx + 1)...])
        let alignments = parseAlignments(rawLines[sepIdx])
        let head = TableSection(rows: headLines.map { parseTableRow($0, alignments: alignments) })
        let body = [TableSection(rows: bodyLines.map { parseTableRow($0, alignments: alignments) })]
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .table(caption: nil, head: head, body: body), range: range)
    }

    // MARK: Footnote definition

    private mutating func parseFootnoteDefinition() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        guard peekChar(offset: 0) == "[", peekChar(offset: 1) == "^" else { pos = saved; return nil }
        advance(); advance() // [^
        var label = ""
        while !isAtEnd, currentChar() != "]" { label.append(currentChar()); advance() }
        guard !isAtEnd, currentChar() == "]" else { pos = saved; return nil }
        advance() // ]
        guard !isAtEnd, currentChar() == ":" else { pos = saved; return nil }
        advance() // :
        skipSpaces()
        let content = consumeLine()
        let inlines = parseInlines(content, baseOffset: utf16Offset - content.utf16.count)
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(
            node: .footnoteDefinition(label: label, children: inlines.map(\.node)),
            range: range
        )
    }

    // MARK: MMD Metadata block

    private mutating func parseYAMLFrontMatter() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        // Must start with exactly "---" on the first line
        let firstLine = peekLine()
        guard firstLine == "---" else { return nil }
        _ = consumeLine()
        var pairs: [MetadataPair] = []
        while !isAtEnd {
            let line = peekLine()
            if line == "---" || line == "..." {
                _ = consumeLine()
                break
            }
            if let colonRange = line.range(of: ":") {
                let key = String(line[line.startIndex..<colonRange.lowerBound]).trimmingCharacters(in: .whitespaces)
                let value = String(line[colonRange.upperBound...]).trimmingCharacters(in: .whitespaces)
                let validKey = !key.isEmpty && key.first?.isLetter == true &&
                    key.allSatisfy({ $0.isLetter || $0.isNumber || $0 == " " || $0 == "-" || $0 == "_" })
                if validKey {
                    pairs.append(MetadataPair(key: key, value: value))
                }
            }
            _ = consumeLine()
        }
        guard !pairs.isEmpty else { pos = saved; return nil }
        skipBlankLines()
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .metadata(pairs: pairs), range: range)
    }

    private mutating func parseMetadataBlock() -> LocatedNode? {
        let saved = pos
        let start = utf16Offset
        var pairs: [MetadataPair] = []
        // Metadata: lines of "Key: Value" before first blank line
        while !isAtEnd {
            let savedMetaLine = pos
            let line = peekLine()
            if line.isEmpty { break }
            if let colonRange = line.range(of: ":") {
                let key = String(line[line.startIndex..<colonRange.lowerBound]).trimmingCharacters(in: .whitespaces)
                let value = String(line[colonRange.upperBound...]).trimmingCharacters(in: .whitespaces)
                // Keys must start with a letter and contain only letters, digits, spaces, hyphens, underscores
                let validKey = !key.isEmpty && key.first?.isLetter == true &&
                    key.allSatisfy({ $0.isLetter || $0.isNumber || $0 == " " || $0 == "-" || $0 == "_" })
                guard validKey else { pos = savedMetaLine; break }
                _ = consumeLine()
                pairs.append(MetadataPair(key: key, value: value))
            } else {
                pos = savedMetaLine; break
            }
        }
        guard !pairs.isEmpty else { pos = saved; return nil }
        // Consume trailing blank line
        skipBlankLines()
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .metadata(pairs: pairs), range: range)
    }

    // MARK: Paragraph / Setext heading

    private mutating func parseParagraph() -> LocatedNode {
        let start = utf16Offset
        var lines: [String] = []
        while !isAtEnd {
            let linePos = pos
            let line = peekLine()
            if line.isEmpty { break }
            // Check for setext heading underline on *next* line
            if !lines.isEmpty {
                let next = peekLineAt(utf16.index(after: lineEnd(from: linePos)))
                if next.allSatisfy({ $0 == "=" }) && !next.isEmpty {
                    _ = consumeLine(); _ = consumeLine()
                    let combined = lines.joined(separator: " ")
                    let inlines = parseInlines(combined, baseOffset: start)
                    let range = SourceRange(start: start, end: utf16Offset)
                    return LocatedNode(node: .heading(level: 1, children: inlines.map(\.node)), range: range)
                }
                if next.allSatisfy({ $0 == "-" }) && !next.isEmpty {
                    _ = consumeLine(); _ = consumeLine()
                    let combined = lines.joined(separator: " ")
                    let inlines = parseInlines(combined, baseOffset: start)
                    let range = SourceRange(start: start, end: utf16Offset)
                    return LocatedNode(node: .heading(level: 2, children: inlines.map(\.node)), range: range)
                }
            }
            lines.append(line)
            _ = consumeLine()
        }
        let combined = lines.joined(separator: "\n")
        let inlines = parseInlines(combined, baseOffset: start)
        let range = SourceRange(start: start, end: utf16Offset)
        return LocatedNode(node: .paragraph(children: inlines.map(\.node)), range: range)
    }

    // MARK: - Inline parser

    private func parseInlines(_ text: String, baseOffset: Int) -> [LocatedNode] {
        var scanner = InlineScanner(text: text, baseOffset: baseOffset, flavour: flavour)
        return scanner.scan()
    }

    // MARK: - Utility

    private func currentChar() -> Character {
        guard pos < utf16.endIndex else { return "\0" }
        return Character(UnicodeScalar(utf16[pos])!)
    }

    private func peekChar(offset: Int) -> Character {
        var idx = pos
        for _ in 0..<offset {
            guard idx < utf16.endIndex else { return "\0" }
            idx = utf16.index(after: idx)
        }
        guard idx < utf16.endIndex else { return "\0" }
        return Character(UnicodeScalar(utf16[idx])!)
    }

    private mutating func advance() {
        guard pos < utf16.endIndex else { return }
        pos = utf16.index(after: pos)
    }

    private mutating func skipSpaces(max: Int = Int.max) {
        var count = 0
        while !isAtEnd, (currentChar() == " " || currentChar() == "\t"), count < max {
            advance(); count += 1
        }
    }

    private mutating func skipBlankLines() {
        while !isAtEnd {
            let line = peekLine()
            if line.trimmingCharacters(in: .whitespaces).isEmpty {
                _ = consumeLine()
            } else {
                break
            }
        }
    }

    private mutating func consumeLine() -> String {
        var result = ""
        while !isAtEnd, currentChar() != "\n" {
            result.append(currentChar()); advance()
        }
        if !isAtEnd { advance() } // consume \n
        return result
    }

    private func peekLine() -> String {
        var idx = pos
        var result = ""
        while idx < utf16.endIndex {
            let c = Character(UnicodeScalar(utf16[idx])!)
            if c == "\n" { break }
            result.append(c)
            idx = utf16.index(after: idx)
        }
        return result
    }

    private func peekLineAt(_ idx: String.UTF16View.Index) -> String {
        var i = idx
        var result = ""
        while i < utf16.endIndex {
            let c = Character(UnicodeScalar(utf16[i])!)
            if c == "\n" { break }
            result.append(c); i = utf16.index(after: i)
        }
        return result
    }

    private func lineEnd(from idx: String.UTF16View.Index) -> String.UTF16View.Index {
        var i = idx
        while i < utf16.endIndex, Character(UnicodeScalar(utf16[i])!) != "\n" {
            i = utf16.index(after: i)
        }
        return i
    }

    private mutating func consumeListItemContent() -> String {
        var lines: [String] = [consumeLine()]
        // Continuation lines (indented by at least 2 spaces)
        while !isAtEnd {
            let saved = pos
            var spaces = 0
            while !isAtEnd, (currentChar() == " " || currentChar() == "\t") {
                spaces += (currentChar() == "\t" ? 4 : 1); advance()
            }
            if spaces >= 2, !isAtEnd, currentChar() != "\n" {
                lines.append(consumeLine())
            } else {
                pos = saved; break
            }
        }
        return lines.joined(separator: "\n")
    }

    private func parseTaskListCheck(_ text: String) -> Bool? {
        guard text.hasPrefix("[ ] ") || text.hasPrefix("[x] ") || text.hasPrefix("[X] ") else { return nil }
        return text.hasPrefix("[x]") || text.hasPrefix("[X]")
    }

    private func stripTaskListPrefix(_ text: String) -> String {
        guard text.count > 4 else { return text }
        return String(text.dropFirst(4))
    }

    private func isSeparatorRow(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        return !trimmed.isEmpty && trimmed.allSatisfy { $0 == "-" || $0 == "|" || $0 == ":" || $0 == " " }
    }

    private func parseAlignments(_ sep: String) -> [TableCell.TextAlignment] {
        let cells = sep.split(separator: "|", omittingEmptySubsequences: false).map {
            $0.trimmingCharacters(in: .whitespaces)
        }.filter { !$0.isEmpty }
        return cells.map { cell in
            let left = cell.hasPrefix(":")
            let right = cell.hasSuffix(":")
            if left && right { return .center }
            if right { return .right }
            if left { return .left }
            return .none
        }
    }

    private func parseTableRow(_ line: String, alignments: [TableCell.TextAlignment]) -> TableRow {
        var parts = line.split(separator: "|", omittingEmptySubsequences: false).map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        if parts.first == "" { parts.removeFirst() }
        if parts.last == "" { parts.removeLast() }
        let cells = parts.enumerated().map { idx, cellText in
            let alignment = idx < alignments.count ? alignments[idx] : .none
            var scanner = InlineScanner(text: cellText, baseOffset: 0, flavour: flavour)
            let nodes = scanner.scan().map(\.node)
            return TableCell(alignment: alignment, children: nodes)
        }
        return TableRow(cells: cells)
    }
}

// MARK: - Inline scanner

struct InlineScanner {
    let text: String
    let baseOffset: Int
    let flavour: MMDFlavour
    private let utf16: String.UTF16View
    private var pos: String.UTF16View.Index
    private var results: [LocatedNode] = []

    init(text: String, baseOffset: Int, flavour: MMDFlavour) {
        self.text = text
        self.baseOffset = baseOffset
        self.flavour = flavour
        self.utf16 = text.utf16
        self.pos = text.utf16.startIndex
    }

    private var isAtEnd: Bool { pos == utf16.endIndex }
    private var utf16Offset: Int { utf16.distance(from: utf16.startIndex, to: pos) + baseOffset }

    private func currentChar() -> Character {
        guard pos < utf16.endIndex else { return "\0" }
        return Character(UnicodeScalar(utf16[pos])!)
    }

    private mutating func advance() {
        guard pos < utf16.endIndex else { return }
        pos = utf16.index(after: pos)
    }

    mutating func scan() -> [LocatedNode] {
        var textBuffer = ""
        var textStart = utf16Offset

        func flushText() {
            guard !textBuffer.isEmpty else { return }
            let range = SourceRange(start: textStart, end: utf16Offset)
            results.append(LocatedNode(node: .text(textBuffer), range: range))
            textBuffer = ""
        }

        while !isAtEnd {
            let start = utf16Offset
            let ch = currentChar()

            // Emphasis / strong: * or _
            if ch == "*" || ch == "_" {
                let delim = ch
                flushText(); textStart = utf16Offset
                var count = 0
                while !isAtEnd, currentChar() == delim { advance(); count += 1 }
                let inner = consumeUntil(closing: String(repeating: String(delim), count: count))
                if count >= 3 {
                    // ***text*** → <strong><em>text</em></strong>
                    var si = InlineScanner(text: inner, baseOffset: start + count, flavour: flavour)
                    let innerNodes = si.scan()
                    let emphNode = ASTNode.emphasis(children: innerNodes.map(\.node))
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .strong(children: [emphNode]), range: range))
                } else if count == 2 {
                    var s2 = InlineScanner(text: inner, baseOffset: start + 2, flavour: flavour)
                    let nodes = s2.scan()
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .strong(children: nodes.map(\.node)), range: range))
                } else {
                    var s1 = InlineScanner(text: inner, baseOffset: start + 1, flavour: flavour)
                    let nodes = s1.scan()
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .emphasis(children: nodes.map(\.node)), range: range))
                }
                textStart = utf16Offset
                continue
            }

            // Strikethrough ~~
            if ch == "~", flavour.contains(.strikethrough) {
                let next = peekChar(offset: 1)
                if next == "~" {
                    flushText(); textStart = utf16Offset
                    advance(); advance()
                    let inner = consumeUntil(closing: "~~")
                    var ss = InlineScanner(text: inner, baseOffset: start + 2, flavour: flavour)
                    let nodes = ss.scan()
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .strikethrough(children: nodes.map(\.node)), range: range))
                    textStart = utf16Offset
                    continue
                }
            }

            // Highlight ==
            if ch == "=", flavour.contains(.highlight) {
                let next = peekChar(offset: 1)
                if next == "=" {
                    flushText(); textStart = utf16Offset
                    advance(); advance()
                    let inner = consumeUntil(closing: "==")
                    var sh = InlineScanner(text: inner, baseOffset: start + 2, flavour: flavour)
                    let nodes = sh.scan()
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .highlight(children: nodes.map(\.node)), range: range))
                    textStart = utf16Offset
                    continue
                }
            }

            // Inline code `
            if ch == "`" {
                flushText(); textStart = utf16Offset
                advance()
                let inner = consumeUntil(closing: "`")
                let range = SourceRange(start: start, end: utf16Offset)
                results.append(LocatedNode(node: .inlineCode(inner), range: range))
                textStart = utf16Offset
                continue
            }

            // Inline math $
            if ch == "$", flavour.contains(.math) {
                let next = peekChar(offset: 1)
                if next == "$" {
                    flushText(); textStart = utf16Offset
                    advance(); advance()
                    let inner = consumeUntil(closing: "$$")
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .math(inner, display: true), range: range))
                    textStart = utf16Offset
                    continue
                } else {
                    flushText(); textStart = utf16Offset
                    advance()
                    let inner = consumeUntil(closing: "$")
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .math(inner, display: false), range: range))
                    textStart = utf16Offset
                    continue
                }
            }

            // Link [text](url) or footnote ref [^label]
            if ch == "[" {
                let next = peekChar(offset: 1)
                if next == "^", flavour.contains(.footnotes) {
                    flushText(); textStart = utf16Offset
                    advance(); advance() // [^
                    var label = ""
                    while !isAtEnd, currentChar() != "]" { label.append(currentChar()); advance() }
                    if !isAtEnd { advance() } // ]
                    let range = SourceRange(start: start, end: utf16Offset)
                    results.append(LocatedNode(node: .footnoteReference(label: label), range: range))
                    textStart = utf16Offset
                    continue
                }
                if let link = tryParseLink(startOffset: start) {
                    flushText(); textStart = utf16Offset
                    results.append(link)
                    textStart = utf16Offset
                    continue
                }
            }

            // Image ![alt](url)
            if ch == "!", peekChar(offset: 1) == "[" {
                if let img = tryParseImage(startOffset: start) {
                    flushText(); textStart = utf16Offset
                    results.append(img)
                    textStart = utf16Offset
                    continue
                }
            }

            // Hard break (two spaces + newline)
            if ch == " ", peekChar(offset: 1) == " ", peekChar(offset: 2) == "\n" {
                flushText()
                advance(); advance(); advance()
                let range = SourceRange(start: start, end: utf16Offset)
                results.append(LocatedNode(node: .hardBreak, range: range))
                textStart = utf16Offset
                continue
            }

            // Soft break
            if ch == "\n" {
                flushText()
                advance()
                let range = SourceRange(start: start, end: utf16Offset)
                results.append(LocatedNode(node: .softBreak, range: range))
                textStart = utf16Offset
                continue
            }

            textBuffer.append(ch)
            advance()
        }

        // Flush remaining text
        if !textBuffer.isEmpty {
            let range = SourceRange(start: textStart, end: utf16Offset)
            results.append(LocatedNode(node: .text(textBuffer), range: range))
        }

        return results
    }

    private func peekChar(offset: Int) -> Character {
        var idx = pos
        for _ in 0..<offset {
            guard idx < utf16.endIndex else { return "\0" }
            idx = utf16.index(after: idx)
        }
        guard idx < utf16.endIndex else { return "\0" }
        return Character(UnicodeScalar(utf16[idx])!)
    }

    private mutating func consumeUntil(closing: String) -> String {
        var result = ""
        let closingUTF16 = closing.utf16
        while !isAtEnd {
            // Check for closing delimiter
            var match = true
            var idx = pos
            for cu in closingUTF16 {
                if idx >= utf16.endIndex || utf16[idx] != cu { match = false; break }
                idx = utf16.index(after: idx)
            }
            if match { pos = idx; break }
            result.append(currentChar()); advance()
        }
        return result
    }

    private mutating func tryParseLink(startOffset: Int) -> LocatedNode? {
        let saved = pos
        advance() // [
        var linkText = ""
        var depth = 1
        while !isAtEnd, depth > 0 {
            let c = currentChar()
            if c == "[" { depth += 1 } else if c == "]" { depth -= 1 }
            if depth > 0 { linkText.append(c) }
            advance()
        }
        guard !isAtEnd, currentChar() == "(" else { pos = saved; return nil }
        advance() // (
        // Skip leading whitespace
        while !isAtEnd, currentChar() == " " || currentChar() == "\t" { advance() }
        var url = ""
        while !isAtEnd, currentChar() != ")" && currentChar() != "\"" && currentChar() != "'" {
            url.append(currentChar()); advance()
        }
        url = url.trimmingCharacters(in: .whitespaces)
        var title: String? = nil
        if !isAtEnd, currentChar() == "\"" || currentChar() == "'" {
            let q = currentChar(); advance()
            var t = ""
            while !isAtEnd, currentChar() != q { t.append(currentChar()); advance() }
            if !isAtEnd { advance() } // closing quote
            title = t
        }
        while !isAtEnd, currentChar() == " " || currentChar() == "\t" { advance() }
        guard !isAtEnd, currentChar() == ")" else { pos = saved; return nil }
        advance() // )
        var linkScanner = InlineScanner(text: linkText, baseOffset: startOffset + 1, flavour: flavour)
        let nodes = linkScanner.scan()
        let range = SourceRange(start: startOffset, end: utf16Offset)
        return LocatedNode(node: .link(url: url, title: title, children: nodes.map(\.node)), range: range)
    }

    private mutating func tryParseImage(startOffset: Int) -> LocatedNode? {
        let saved = pos
        advance(); advance() // ![
        var alt = ""
        while !isAtEnd, currentChar() != "]" { alt.append(currentChar()); advance() }
        guard !isAtEnd, currentChar() == "]" else { pos = saved; return nil }
        advance() // ]
        guard !isAtEnd, currentChar() == "(" else { pos = saved; return nil }
        advance() // (
        var url = ""
        while !isAtEnd, currentChar() != ")" { url.append(currentChar()); advance() }
        guard !isAtEnd else { pos = saved; return nil }
        advance() // )
        let range = SourceRange(start: startOffset, end: utf16Offset)
        return LocatedNode(node: .image(url: url, title: nil, alt: alt), range: range)
    }
}

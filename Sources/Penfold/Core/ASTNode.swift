// ASTNode.swift
// Penfold — AST node types and source mapping types (§3)

/// Key-value pair for MMD metadata front-matter.
/// Uses a struct (not a named tuple) so that ASTNode can synthesize Equatable.
public struct MetadataPair: Equatable {
    public let key: String
    public let value: String
    public init(key: String, value: String) {
        self.key = key
        self.value = value
    }
}

public indirect enum ASTNode: Equatable {

    // MARK: Block nodes
    case document(children: [ASTNode])
    case heading(level: Int, children: [ASTNode])
    case paragraph(children: [ASTNode])
    case blockquote(children: [ASTNode])
    case codeBlock(language: String?, text: String)
    case orderedList(start: Int, items: [ListItem])
    case unorderedList(items: [ListItem])
    case table(caption: String?, head: TableSection, body: [TableSection])
    case thematicBreak
    case footnoteDefinition(label: String, children: [ASTNode])
    case metadata(pairs: [MetadataPair])

    // MARK: Inline nodes
    case text(String)
    case softBreak
    case hardBreak
    case emphasis(children: [ASTNode])
    case strong(children: [ASTNode])
    case strikethrough(children: [ASTNode])
    case highlight(children: [ASTNode])
    case inlineCode(String)
    case link(url: String, title: String?, children: [ASTNode])
    case image(url: String, title: String?, alt: String)
    case footnoteReference(label: String)
    case citation(key: String)
    case math(String, display: Bool)
}

public struct ListItem: Equatable {
    public let checked: Bool?
    public let children: [ASTNode]

    public init(checked: Bool? = nil, children: [ASTNode]) {
        self.checked = checked
        self.children = children
    }
}

public struct TableSection: Equatable {
    public let rows: [TableRow]

    public init(rows: [TableRow]) {
        self.rows = rows
    }
}

public struct TableRow: Equatable {
    public let cells: [TableCell]

    public init(cells: [TableCell]) {
        self.cells = cells
    }
}

public struct TableCell: Equatable {
    public let alignment: TextAlignment
    public let children: [ASTNode]

    public init(alignment: TextAlignment = .none, children: [ASTNode]) {
        self.alignment = alignment
        self.children = children
    }

    public enum TextAlignment: Equatable {
        case left, center, right, none
    }
}

// MARK: - Source mapping

public struct SourceRange: Equatable, Hashable {
    public let start: Int  // UTF-16 offset
    public let end: Int

    public init(start: Int, end: Int) {
        self.start = start
        self.end = end
    }
}

public struct Located<T: Equatable>: Equatable {
    public let node: T
    public let range: SourceRange

    public init(node: T, range: SourceRange) {
        self.node = node
        self.range = range
    }
}

public typealias LocatedNode = Located<ASTNode>

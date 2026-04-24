// MMDParser.swift
// Penfold — Pure-Swift recursive-descent MultiMarkdown parser (§5)

import Foundation

public struct ParseError: Error {
    public let message: String
    public let offset: Int

    public init(message: String, offset: Int) {
        self.message = message
        self.offset = offset
    }
}

public struct MMDParser {
    public let flavour: MMDFlavour

    public init(flavour: MMDFlavour = .multimarkdown6) {
        self.flavour = flavour
    }

    /// Full parse — use for initial load or after large changes.
    public func parse(_ source: String) throws -> LocatedNode {
        var context = ParseContext(source: source, flavour: flavour)
        return context.parseDocument()
    }

    /// Incremental re-parse — in Phase 1 this performs a full re-parse.
    public func reparse(
        previous: LocatedNode,
        source: String,
        editedRange: NSRange,
        changeInLength: Int
    ) throws -> LocatedNode {
        // Phase 1: full re-parse for correctness; optimise in Phase 2.
        return try parse(source)
    }
}

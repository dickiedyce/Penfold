// MMDDocument.swift
// Penfold — Source-of-truth document model (§4)

import Foundation
import Combine

@MainActor
public final class MMDDocument: ObservableObject {

    // MARK: Public state

    @Published public private(set) var source: String
    @Published public private(set) var ast: LocatedNode
    @Published public private(set) var flavour: MMDFlavour

    // MARK: Init

    public init(source: String = "", flavour: MMDFlavour = .multimarkdown6) {
        self.source = source
        self.flavour = flavour
        let parser = MMDParser(flavour: flavour)
        self.ast = (try? parser.parse(source)) ?? LocatedNode(
            node: .document(children: []),
            range: SourceRange(start: 0, end: 0)
        )
    }

    // MARK: Mutation

    /// Replace characters in `range` with `replacement`. Updates AST incrementally.
    public func replaceCharacters(in range: NSRange, with replacement: String) {
        guard let swiftRange = Range(range, in: source) else { return }
        source.replaceSubrange(swiftRange, with: replacement)
        reparse()
    }

    /// Set entire source (triggers full re-parse).
    public func setSource(_ newSource: String) {
        source = newSource
        reparse()
    }

    // MARK: Querying

    /// Return the deepest AST node whose source range contains `offset`.
    public func nodeAt(offset: Int) -> LocatedNode? {
        return deepestNode(in: ast, at: offset)
    }

    // MARK: Export

    public func exportHTML() -> String {
        return HTMLExporter().exportFragment(self)
    }

    // MARK: Private

    private func reparse() {
        let parser = MMDParser(flavour: flavour)
        if let updated = try? parser.parse(source) {
            ast = updated
        }
    }

    private func deepestNode(in located: LocatedNode, at offset: Int) -> LocatedNode? {
        guard located.range.start <= offset, offset <= located.range.end else { return nil }
        let children = childNodes(of: located.node)
        for child in children {
            if let found = deepestNode(in: child, at: offset) {
                return found
            }
        }
        return located
    }

    private func childNodes(of node: ASTNode) -> [LocatedNode] {
        // In Phase 1 AST children don't carry ranges independently from the tree;
        // we return empty here and Phase 2 will wire up the located child tree.
        return []
    }
}

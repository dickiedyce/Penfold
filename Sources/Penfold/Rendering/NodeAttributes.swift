// NodeAttributes.swift
// Penfold — Custom NSAttributedString attribute keys (§6.3)

import Foundation

public extension NSAttributedString.Key {
    /// Value: LocatedNode — the AST node responsible for this character range
    static let mmdASTNode = NSAttributedString.Key("Penfold.ASTNode")
    /// Value: Bool — whether this range is syntax chrome (hidden when not focused)
    static let mmdSyntaxChrome = NSAttributedString.Key("Penfold.SyntaxChrome")
    /// Value: String — URL for link ranges
    static let mmdLinkURL = NSAttributedString.Key("Penfold.LinkURL")
}

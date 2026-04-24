// IncrementalParser.swift
// Penfold — Diff-based re-parse (Phase 2 optimisation; Phase 1 delegates to full parse)

import Foundation

/// Namespace for incremental parsing utilities.
/// In Phase 1, `MMDParser.reparse(…)` performs a full re-parse.
/// Phase 2 will add true diff-based re-parsing here.
public enum IncrementalParser {
    /// Determine which top-level block nodes are affected by an edit.
    /// Returns the index range of dirty block nodes in `previous`.
    public static func dirtyRange(
        in previous: LocatedNode,
        editedRange: NSRange,
        changeInLength: Int
    ) -> Range<Int>? {
        guard case .document(let children) = previous.node else { return nil }
        var dirty: Range<Int>? = nil
        for (i, child) in children.enumerated() {
            let childNode = LocatedNode(
                node: child,
                range: SourceRange(start: 0, end: 0) // placeholder; real range lives in tree
            )
            _ = childNode // suppress unused warning; real implementation iterates located children
            // Phase 2: compare child ranges against editedRange
            _ = i
        }
        return dirty
    }
}

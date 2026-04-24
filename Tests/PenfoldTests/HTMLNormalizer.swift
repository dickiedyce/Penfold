// HTMLNormalizer.swift
// PenfoldTests — Normalizes HTML for whitespace- and attribute-order-insensitive comparison (§12.4)

import Foundation

struct HTMLNormalizer {

    /// Normalize HTML for comparison:
    /// - Strip `id="..."` attributes from heading tags
    /// - Trim trailing whitespace from each line
    /// - Remove all blank lines (MMD6 adds blank lines between blocks; Penfold doesn't)
    /// - Strip leading and trailing whitespace from the whole string
    static func normalize(_ html: String) -> String {
        var result = html

        // Normalize line endings
        result = result.replacingOccurrences(of: "\r\n", with: "\n")

        // Strip id= attributes from heading tags: <h1 id="..."> → <h1>
        let headingIDPattern = #" id="[^"]*""#
        result = result.replacingOccurrences(of: headingIDPattern, with: "", options: .regularExpression)

        // Split into lines; trim trailing whitespace; discard blank lines
        let lines = result.components(separatedBy: "\n")
            .map { $0.replacingOccurrences(of: #"\s+$"#, with: "", options: .regularExpression) }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        return lines.joined(separator: "\n")
    }
}

// SyntaxHighlighter.swift
// Penfold — Applies visual attributes to raw markdown source text (§7)
//
// Unlike AttributedStringRenderer, this NEVER changes the underlying string.
// It takes the source text and returns an NSAttributedString whose string
// property equals the input, with font/colour attributes applied by node type.

import Foundation
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

enum SyntaxHighlighter {

    /// Return an attributed string with `source` as its underlying text,
    /// with visual attributes applied based on simple pattern matching.
    /// The returned string always satisfies: result.string == source.
    static func highlight(source: String, theme: any MMDTheme) -> NSAttributedString {
        let nsSource = source as NSString
        let len = nsSource.length
        let result = NSMutableAttributedString(
            string: source,
            attributes: [.font: theme.bodyFont, .foregroundColor: theme.bodyColor]
        )

        // Walk line by line and apply block-level attributes.
        var pos = 0
        while pos < len {
            var lineEnd = pos
            while lineEnd < len && nsSource.character(at: lineEnd) != UInt16(("\n" as UnicodeScalar).value) {
                lineEnd += 1
            }
            let lineRange = NSRange(location: pos, length: lineEnd - pos)

            if lineRange.length > 0 {
                let line = nsSource.substring(with: lineRange)

                if line.hasPrefix("######") {
                    result.addAttributes([.font: theme.headingFont(6), .foregroundColor: theme.headingColor(6)], range: lineRange)
                } else if line.hasPrefix("#####") {
                    result.addAttributes([.font: theme.headingFont(5), .foregroundColor: theme.headingColor(5)], range: lineRange)
                } else if line.hasPrefix("####") {
                    result.addAttributes([.font: theme.headingFont(4), .foregroundColor: theme.headingColor(4)], range: lineRange)
                } else if line.hasPrefix("###") {
                    result.addAttributes([.font: theme.headingFont(3), .foregroundColor: theme.headingColor(3)], range: lineRange)
                } else if line.hasPrefix("##") {
                    result.addAttributes([.font: theme.headingFont(2), .foregroundColor: theme.headingColor(2)], range: lineRange)
                } else if line.hasPrefix("#") {
                    result.addAttributes([.font: theme.headingFont(1), .foregroundColor: theme.headingColor(1)], range: lineRange)
                } else if line.hasPrefix(">") {
                    result.addAttributes([.font: theme.bodyFont, .foregroundColor: theme.blockquoteTextColor], range: lineRange)
                } else if line.hasPrefix("    ") || line.hasPrefix("\t") || line.hasPrefix("```") || line.hasPrefix("~~~") {
                    result.addAttributes([.font: theme.codeFont, .foregroundColor: theme.bodyColor], range: lineRange)
                }
            }

            pos = lineEnd + 1
        }

        assert(result.length == len, "SyntaxHighlighter must not change string length")
        return result
    }
}

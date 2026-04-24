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

        // Block-level pass — walk line by line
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

        // Inline pass — bold, italic, inline code
        // Bold: **...** or __...__
        // Apply bold font to the content span; dim the markers.
        applyInlinePattern(
            pattern: #"\*\*(.+?)\*\*|__(.+?)__"#,
            to: result,
            contentFont: boldFont(base: theme.bodyFont),
            markerColor: theme.bodyColor.withAlphaComponent(0.35)
        )

        // Italic: *...* or _..._  (single, not double)
        applyInlinePattern(
            pattern: #"(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)|(?<!_)_(?!_)(.+?)(?<!_)_(?!_)"#,
            to: result,
            contentFont: italicFont(base: theme.bodyFont),
            markerColor: theme.bodyColor.withAlphaComponent(0.35)
        )

        // Inline code: `...`
        applyInlinePattern(
            pattern: #"`([^`]+)`"#,
            to: result,
            contentFont: theme.codeFont,
            markerColor: theme.bodyColor.withAlphaComponent(0.35)
        )

        assert(result.length == len, "SyntaxHighlighter must not change string length")
        return result
    }

    // MARK: - Inline helpers

    /// Apply font to capture-group content and dim the markers for all matches.
    private static func applyInlinePattern(
        pattern: String,
        to string: NSMutableAttributedString,
        contentFont: PlatformFont,
        markerColor: PlatformColor
    ) {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return }
        let fullRange = NSRange(location: 0, length: string.length)
        let matches = regex.matches(in: string.string, range: fullRange)
        for match in matches {
            // Dim the entire match (markers + content)
            string.addAttribute(.foregroundColor, value: markerColor, range: match.range)
            // Re-apply bold/italic font and full colour to the first non-empty capture group
            for g in 1..<match.numberOfRanges {
                let groupRange = match.range(at: g)
                guard groupRange.location != NSNotFound, groupRange.length > 0 else { continue }
                string.addAttributes([
                    .font: contentFont,
                    .foregroundColor: string.attribute(.foregroundColor, at: groupRange.location, effectiveRange: nil)
                        ?? PlatformColor.labelColor
                ], range: groupRange)
                break
            }
        }
    }

    // MARK: - Font derivation

    #if canImport(AppKit)
    private static func boldFont(base: NSFont) -> NSFont {
        NSFontManager.shared.convert(base, toHaveTrait: .boldFontMask)
    }
    private static func italicFont(base: NSFont) -> NSFont {
        NSFontManager.shared.convert(base, toHaveTrait: .italicFontMask)
    }
    #elseif canImport(UIKit)
    private static func boldFont(base: UIFont) -> UIFont {
        UIFont(descriptor: base.fontDescriptor.withSymbolicTraits(.traitBold) ?? base.fontDescriptor, size: base.pointSize)
    }
    private static func italicFont(base: UIFont) -> UIFont {
        UIFont(descriptor: base.fontDescriptor.withSymbolicTraits(.traitItalic) ?? base.fontDescriptor, size: base.pointSize)
    }
    #endif
}

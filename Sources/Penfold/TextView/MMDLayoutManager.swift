// MMDLayoutManager.swift
// Penfold — NSLayoutManager subclass with syntax-chrome draw pass (§9, Phase 3)

import Foundation
#if canImport(AppKit)
import AppKit

final class MMDLayoutManager: NSLayoutManager {

    /// Current cursor offset — updated on every selection change.
    var cursorOffset: Int = 0

    /// Syntax visibility mode — controls chrome dimming.
    var syntaxVisibility: MMDTextViewConfiguration.SyntaxVisibility = .nearCursor

    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: CGPoint) {
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)

        guard let textStorage,
              syntaxVisibility != .always else { return }

        // Walk all chrome ranges; paint them with a dimmed overlay
        let fullRange = NSRange(location: 0, length: textStorage.length)
        textStorage.enumerateAttribute(.mmdSyntaxChrome, in: fullRange, options: []) { value, range, _ in
            guard value != nil else { return }

            // In .never mode hide chrome entirely; in .nearCursor dim unless close
            let isNearCursor: Bool
            switch syntaxVisibility {
            case .always:
                isNearCursor = true
            case .never:
                isNearCursor = false
            case .nearCursor:
                // "near cursor" = within the same paragraph block (±200 chars)
                let distance = min(abs(range.location - cursorOffset),
                                   abs(NSMaxRange(range) - cursorOffset))
                isNearCursor = distance < 200
            }

            let alpha: CGFloat = isNearCursor ? 0.35 : 0.0
            guard alpha > 0 else { return }

            let glyphRange = self.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            self.enumerateEnclosingRects(forGlyphRange: glyphRange, withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0), in: self.textContainers.first!) { rect, _ in
                let adjusted = rect.offsetBy(dx: origin.x, dy: origin.y)
                NSColor.black.withAlphaComponent(alpha).setFill()
                adjusted.fill()
            }
        }
    }
}

#elseif canImport(UIKit)
import UIKit

final class MMDLayoutManager: NSLayoutManager {
    var cursorOffset: Int = 0
    var syntaxVisibility: MMDTextViewConfiguration.SyntaxVisibility = .nearCursor

    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: CGPoint) {
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
    }
}
#endif

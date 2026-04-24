// MMDLayoutManager.swift
// Penfold — NSLayoutManager subclass (§9, Phase 3)

import Foundation
#if canImport(AppKit)
import AppKit

final class MMDLayoutManager: NSLayoutManager {
    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: CGPoint) {
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
    }
}
#elseif canImport(UIKit)
import UIKit

final class MMDLayoutManager: NSLayoutManager {
    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: CGPoint) {
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)
    }
}
#endif

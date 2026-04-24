// ThemeProtocol.swift
// Penfold — Renderer theme abstraction (§6.1)

#if canImport(AppKit)
import AppKit
public typealias PlatformFont = NSFont
public typealias PlatformColor = NSColor
#elseif canImport(UIKit)
import UIKit
public typealias PlatformFont = UIFont
public typealias PlatformColor = UIColor
#endif

public protocol MMDTheme {
    // Block-level
    var headingFont: (Int) -> PlatformFont { get }
    var headingColor: (Int) -> PlatformColor { get }
    var bodyFont: PlatformFont { get }
    var bodyColor: PlatformColor { get }
    var codeFont: PlatformFont { get }
    var codeBackgroundColor: PlatformColor { get }
    var blockquoteBorderColor: PlatformColor { get }
    var blockquoteTextColor: PlatformColor { get }
    var tableHeaderBackgroundColor: PlatformColor { get }
    var tableBorderColor: PlatformColor { get }

    // Inline
    var linkColor: PlatformColor { get }
    var inlineCodeFont: PlatformFont { get }
    var inlineCodeBackgroundColor: PlatformColor { get }
    var strikethroughColor: PlatformColor { get }
    var highlightBackgroundColor: PlatformColor { get }

    // Paragraph spacing
    var paragraphSpacingBefore: CGFloat { get }
    var paragraphSpacingAfter: CGFloat { get }
    var headingSpacingAfter: (Int) -> CGFloat { get }
}

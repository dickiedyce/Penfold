// DefaultTheme.swift
// Penfold — Default visual theme (§6.1)

#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

public struct DefaultTheme: MMDTheme {

    public init() {}

    public var headingFont: (Int) -> PlatformFont = { level in
        let sizes: [Int: CGFloat] = [1: 28, 2: 24, 3: 20, 4: 18, 5: 16, 6: 14]
        let size = sizes[level] ?? 14
        #if canImport(AppKit)
        return NSFont.systemFont(ofSize: size, weight: .bold)
        #else
        return UIFont.systemFont(ofSize: size, weight: .bold)
        #endif
    }

    public var headingColor: (Int) -> PlatformColor = { _ in
        #if canImport(AppKit)
        return .labelColor
        #else
        return .label
        #endif
    }

    public var bodyFont: PlatformFont = {
        #if canImport(AppKit)
        return NSFont.systemFont(ofSize: 15)
        #else
        return UIFont.systemFont(ofSize: 15)
        #endif
    }()

    public var bodyColor: PlatformColor = {
        #if canImport(AppKit)
        return .labelColor
        #else
        return .label
        #endif
    }()

    public var codeFont: PlatformFont = {
        #if canImport(AppKit)
        return NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        #else
        return UIFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        #endif
    }()

    public var codeBackgroundColor: PlatformColor = {
        #if canImport(AppKit)
        return NSColor.windowBackgroundColor.withAlphaComponent(0.5)
        #else
        return UIColor.secondarySystemBackground
        #endif
    }()

    public var blockquoteBorderColor: PlatformColor = {
        #if canImport(AppKit)
        return .separatorColor
        #else
        return .separator
        #endif
    }()

    public var blockquoteTextColor: PlatformColor = {
        #if canImport(AppKit)
        return .secondaryLabelColor
        #else
        return .secondaryLabel
        #endif
    }()

    public var tableHeaderBackgroundColor: PlatformColor = {
        #if canImport(AppKit)
        return NSColor.controlBackgroundColor
        #else
        return UIColor.secondarySystemGroupedBackground
        #endif
    }()

    public var tableBorderColor: PlatformColor = {
        #if canImport(AppKit)
        return .separatorColor
        #else
        return .separator
        #endif
    }()

    public var linkColor: PlatformColor = {
        #if canImport(AppKit)
        return .linkColor
        #else
        return .link
        #endif
    }()

    public var inlineCodeFont: PlatformFont = {
        #if canImport(AppKit)
        return NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        #else
        return UIFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        #endif
    }()

    public var inlineCodeBackgroundColor: PlatformColor = {
        #if canImport(AppKit)
        return NSColor.windowBackgroundColor.withAlphaComponent(0.5)
        #else
        return UIColor.secondarySystemBackground
        #endif
    }()

    public var strikethroughColor: PlatformColor = {
        #if canImport(AppKit)
        return .secondaryLabelColor
        #else
        return .secondaryLabel
        #endif
    }()

    public var highlightBackgroundColor: PlatformColor = {
        #if canImport(AppKit)
        return NSColor.yellow.withAlphaComponent(0.3)
        #else
        return UIColor.yellow.withAlphaComponent(0.3)
        #endif
    }()

    public var paragraphSpacingBefore: CGFloat = 0
    public var paragraphSpacingAfter: CGFloat = 8

    public var headingSpacingAfter: (Int) -> CGFloat = { level in
        return level <= 2 ? 12 : 8
    }
}

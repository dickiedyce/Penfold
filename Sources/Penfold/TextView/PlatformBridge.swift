// PlatformBridge.swift
// Penfold — Platform type aliases and cross-platform configuration types (§9)

#if canImport(AppKit)
import AppKit
public typealias PlatformView = NSView
public typealias PlatformScrollView = NSScrollView
public typealias PlatformTextView = NSTextView
#elseif canImport(UIKit)
import UIKit
public typealias PlatformView = UIView
public typealias PlatformScrollView = UIScrollView
public typealias PlatformTextView = UITextView
#endif

// MARK: - Cross-platform configuration

/// Controls how MMDTextView renders syntax chrome (delimiters, markers, etc.).
public struct MMDTextViewConfiguration {
    public var syntaxVisibility: SyntaxVisibility = .nearCursor
    public var autoPairCharacters: Bool = true
    public var spellChecking: Bool = true
    public var lineHeightMultiple: CGFloat = 1.4
    public var horizontalPadding: CGFloat = 24

    public enum SyntaxVisibility {
        case always, nearCursor, never
    }

    public init() {}
}

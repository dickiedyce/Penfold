// PlatformBridge.swift
// Penfold — Platform type aliases for macOS / iOS (§9)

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

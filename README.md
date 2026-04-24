# Penfold

A native Swift WYSIWYG MultiMarkdown editor library for macOS 13+ and iOS 16+.

## Overview

Penfold provides a complete stack for rendering and editing MultiMarkdown documents natively, including:

- A pure-Swift recursive-descent MMD parser producing a located AST
- An `NSAttributedString`-based renderer with a themeable attribute system
- An `NSTextStorage` subclass that keeps source and AST in sync on every keystroke
- Node-aware edit behaviour (smart list continuation, heading → paragraph, etc.)
- Source-level undo/redo with word coalescing
- A drop-in `MMDTextView` (NSView / UIView) and SwiftUI bridge

## Requirements

- macOS 13+ / iOS 16+
- Swift 5.10+ (Xcode 16+)

## Installation

```swift
// In Package.swift
.package(url: "https://github.com/dd/Penfold", from: "0.1.0")
```

## Phases

| Phase | Scope                                | Status      |
| ----- | ------------------------------------ | ----------- |
| 1     | Parser + Renderer                    | In progress |
| 2     | Text Storage + Edit Behaviour + Undo | Planned     |
| 3     | MMDTextView + TestApp                | Planned     |
| 4     | Roundtrip tests + HTML Export        | Planned     |

## License

TBD

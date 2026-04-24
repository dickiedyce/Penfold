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

## Test App

`PenfoldTestApp` is a minimal macOS demo included in the `Sources/PenfoldTestApp` target. It shows a split-pane window: the left pane is a live WYSIWYG editor built on `MMDTextView`, and the right pane renders the same document as HTML in a `WKWebView`. Edits in the editor update the AST on every keystroke; pressing **Refresh** (or waiting for the next keystroke) regenerates the HTML preview.

![Penfold TestApp screenshot](TestApp.png)

## Requirements

- macOS 13+ / iOS 16+
- Swift 5.10+ (Xcode 16+)

## Installation

```swift
// In Package.swift
.package(url: "https://github.com/dd/Penfold", from: "0.1.0")
```

## Phases

| Phase | Scope                                | Status   |
| ----- | ------------------------------------ | -------- |
| 1     | Parser + Renderer                    | Complete |
| 2     | Text Storage + Edit Behaviour + Undo | Complete |
| 3     | MMDTextView + TestApp                | Complete |
| 4     | Roundtrip tests + HTML Export        | Complete |
| 5     | Working demo app + WYSIWYG inline    | Complete |

## License

MIT — see [LICENSE](LICENSE).

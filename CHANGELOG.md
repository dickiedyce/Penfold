# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-04-24

### Added
- Pure-Swift recursive-descent MultiMarkdown parser producing a located AST.
- `NSAttributedString`-based renderer with a themeable attribute system.
- `NSTextStorage` subclass keeping source and AST in sync on every keystroke.
- Node-aware edit behaviour (smart list continuation, heading → paragraph, etc.).
- Source-level undo/redo with word coalescing.
- Drop-in `MMDTextView` (NSView / UIView) and SwiftUI bridge.
- `PenfoldTestApp`: a split-pane macOS demo with a live WYSIWYG editor and HTML preview.
- Roundtrip tests and HTML export.

[Unreleased]: https://github.com/dickiedyce/Penfold/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/dickiedyce/Penfold/releases/tag/v0.1.0

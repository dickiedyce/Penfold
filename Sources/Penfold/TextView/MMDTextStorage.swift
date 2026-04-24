// MMDTextStorage.swift
// Penfold — NSTextStorage subclass keeping source and AST in sync (§7)
//
// The backing NSMutableAttributedString always contains the raw markdown source
// as its underlying string. Only attributes (font, colour) differ from plain text.
// The AttributedStringRenderer is NOT used here — it transforms text and cannot
// satisfy the NSTextStorage invariant that backing.string == string.

import Foundation
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

final class MMDTextStorage: NSTextStorage {

    let document: MMDDocument
    private let theme: any MMDTheme
    /// Backing store — underlying string always equals _source.
    private var backing: NSMutableAttributedString
    /// Cached plain-text string, updated synchronously on every edit.
    private var _source: String

    init(document: MMDDocument, theme: any MMDTheme = DefaultTheme()) {
        self.document = document
        self.theme = theme
        let src = MainActor.assumeIsolated { document.source }
        self._source = src
        self.backing = NSMutableAttributedString(
            string: src,
            attributes: MMDTextStorage.defaultAttributes(theme: theme)
        )
        super.init()
        // Apply syntax highlighting asynchronously so the window opens immediately.
        if !src.isEmpty {
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.applyHighlighting()
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("Not implemented") }

    #if canImport(AppKit)
    required init?(pasteboardPropertyList propertyList: Any, ofType type: NSPasteboard.PasteboardType) {
        fatalError("Not implemented")
    }
    #endif

    // MARK: NSTextStorage overrides

    override var string: String { _source }

    override func attributes(
        at location: Int,
        effectiveRange range: NSRangePointer?
    ) -> [NSAttributedString.Key: Any] {
        guard backing.length > 0, location < backing.length else {
            range?.pointee = NSRange(location: location, length: max(1, (_source as NSString).length - location))
            return MMDTextStorage.defaultAttributes(theme: theme)
        }
        return backing.attributes(at: location, effectiveRange: range)
    }

    override func replaceCharacters(in range: NSRange, with str: String) {
        beginEditing()
        if let swiftRange = Range(range, in: _source) {
            _source.replaceSubrange(swiftRange, with: str)
        }
        backing.replaceCharacters(in: range, with: str)
        // Apply default attributes to the newly inserted text immediately so
        // backing.length stays in sync with _source.utf16.count.
        if (str as NSString).length > 0 {
            let insertedRange = NSRange(location: range.location, length: (str as NSString).length)
            backing.setAttributes(MMDTextStorage.defaultAttributes(theme: theme), range: insertedRange)
        }
        let delta = (str as NSString).length - range.length
        edited(.editedCharacters, range: range, changeInLength: delta)
        // Sync document and re-highlight asynchronously.
        Task { @MainActor [weak self] in
            guard let self else { return }
            document.replaceCharacters(in: range, with: str)
            applyHighlighting()
        }
        endEditing()
    }

    override func setAttributes(_ attrs: [NSAttributedString.Key: Any]?, range: NSRange) {
        beginEditing()
        backing.setAttributes(attrs, range: range)
        edited(.editedAttributes, range: range, changeInLength: 0)
        endEditing()
    }

    // MARK: Syntax highlighting

    /// Re-apply visual attributes to the current source without changing the text.
    /// Safe to call on the main actor at any time.
    @MainActor
    private func applyHighlighting() {
        let src = _source
        let srcLen = (src as NSString).length
        guard srcLen > 0, srcLen == backing.length else { return }
        let highlighted = SyntaxHighlighter.highlight(source: src, theme: theme)
        guard highlighted.length == srcLen else { return }
        beginEditing()
        backing = highlighted.mutableCopy() as! NSMutableAttributedString
        edited(.editedAttributes,
               range: NSRange(location: 0, length: srcLen),
               changeInLength: 0)
        endEditing()
    }

    // MARK: Helpers

    static func defaultAttributes(theme: any MMDTheme) -> [NSAttributedString.Key: Any] {
        [.font: theme.bodyFont, .foregroundColor: theme.bodyColor]
    }
}


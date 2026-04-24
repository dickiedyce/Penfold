// MMDTextStorage.swift
// Penfold — NSTextStorage subclass keeping source and AST in sync (§7)
//
// NOTE: NSTextStorage callbacks run on the main thread; we cache source locally
// to avoid actor-isolated access and sync to MMDDocument asynchronously.

import Foundation
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

final class MMDTextStorage: NSTextStorage {

    let document: MMDDocument
    private let renderer: AttributedStringRenderer
    /// Local backing store — kept in sync with document.source
    private var backing: NSMutableAttributedString
    /// Cached plain-text string, updated synchronously on every edit
    private var _source: String

    init(document: MMDDocument, theme: any MMDTheme = DefaultTheme()) {
        self.document = document
        self.renderer = AttributedStringRenderer(theme: theme)
        self._source = ""
        self.backing = NSMutableAttributedString()
        super.init()
        // Seed from document on the main actor
        Task { @MainActor [weak self] in
            guard let self else { return }
            let rendered = renderer.render(document.ast)
            self._source = document.source
            self.backing = rendered.mutableCopy() as! NSMutableAttributedString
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
        guard location < backing.length else {
            range?.pointee = NSRange(location: location, length: 0)
            return [:]
        }
        return backing.attributes(at: location, effectiveRange: range)
    }

    override func replaceCharacters(in range: NSRange, with str: String) {
        beginEditing()
        // Update the local plain-text cache synchronously
        if let swiftRange = Range(range, in: _source) {
            _source.replaceSubrange(swiftRange, with: str)
        }
        backing.replaceCharacters(in: range, with: str)
        let delta = (str as NSString).length - range.length
        edited(.editedCharacters, range: range, changeInLength: delta)
        // Propagate to document asynchronously (document is @MainActor)
        Task { @MainActor [weak self] in
            guard let self else { return }
            document.replaceCharacters(in: range, with: str)
            let rendered = renderer.render(document.ast)
            self.backing = rendered.mutableCopy() as! NSMutableAttributedString
        }
        endEditing()
    }

    override func setAttributes(_ attrs: [NSAttributedString.Key: Any]?, range: NSRange) {
        beginEditing()
        backing.setAttributes(attrs, range: range)
        edited(.editedAttributes, range: range, changeInLength: 0)
        endEditing()
    }
}

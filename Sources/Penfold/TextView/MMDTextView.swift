// MMDTextView.swift
// Penfold — Drop-in WYSIWYG editor view (§9, Phase 3)

import Foundation
#if canImport(AppKit)
import AppKit

// MARK: - MMDTextView

public final class MMDTextView: NSView {

    // MARK: Public API

    public var document: MMDDocument
    public var theme: any MMDTheme
    public var configuration: MMDTextViewConfiguration

    /// Called on every source edit with the new full source string.
    public var onTextChange: ((String) -> Void)?
    /// Called whenever the selection changes.
    public var onSelectionChange: ((NSRange) -> Void)?
    /// Called with the AST node under the cursor (nil when none).
    public var onNodeFocus: ((LocatedNode?) -> Void)?

    // MARK: Private

    private let innerTextView: InnerTextView
    private let scrollView: NSScrollView
    private let storage: MMDTextStorage
    private let layoutManager: MMDLayoutManager
    private var textDelegate: TextDelegate?

    // MARK: Init

    public init(
        document: MMDDocument,
        theme: any MMDTheme = DefaultTheme(),
        configuration: MMDTextViewConfiguration = .init()
    ) {
        self.document = document
        self.theme = theme
        self.configuration = configuration
        self.storage = MMDTextStorage(document: document, theme: theme)
        let lm = MMDLayoutManager()
        self.layoutManager = lm
        let container = NSTextContainer(size: CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        lm.addTextContainer(container)
        storage.addLayoutManager(lm)
        self.innerTextView = InnerTextView(frame: .zero, textContainer: container)
        self.scrollView = NSScrollView()
        super.init(frame: .zero)
        setupTextView()
    }

    required init?(coder: NSCoder) { fatalError("Not implemented") }

    // MARK: Public interface

    public var selectedRange: NSRange {
        get { innerTextView.selectedRange() }
        set { innerTextView.setSelectedRange(newValue) }
    }

    public var isEditable: Bool {
        get { innerTextView.isEditable }
        set { innerTextView.isEditable = newValue }
    }

    public func insertText(_ string: String) {
        innerTextView.insertText(string, replacementRange: innerTextView.selectedRange())
    }

    public func scrollToRange(_ range: NSRange) {
        innerTextView.scrollRangeToVisible(range)
    }

    /// Reload the view after an external document change.
    @MainActor
    public func reload() {
        storage.invalidateDisplay()
    }

    // MARK: Setup

    private func setupTextView() {
        // Configure the scroll view
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        // Size inner text view to scroll view's content area
        innerTextView.minSize = CGSize(width: 0, height: 0)
        innerTextView.maxSize = CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        innerTextView.isVerticallyResizable = true
        innerTextView.isHorizontallyResizable = false
        innerTextView.autoresizingMask = [.width]
        innerTextView.textContainerInset = CGSize(width: configuration.horizontalPadding, height: 8)

        scrollView.documentView = innerTextView

        innerTextView.isRichText = false
        innerTextView.allowsUndo = true
        innerTextView.isContinuousSpellCheckingEnabled = configuration.spellChecking
        innerTextView.isAutomaticQuoteSubstitutionEnabled = false
        innerTextView.isAutomaticDashSubstitutionEnabled = false
        innerTextView.defaultParagraphStyle = {
            let ps = NSMutableParagraphStyle()
            ps.lineHeightMultiple = configuration.lineHeightMultiple
            return ps
        }()

        // Wire delegate
        let delegate = TextDelegate(owner: self)
        self.textDelegate = delegate
        innerTextView.delegate = delegate

        // Wire keyDown handler back to owner
        innerTextView.keyDownHandler = { [weak self] event in
            self?.handleKeyEvent(event)
        }

        layoutManager.syntaxVisibility = configuration.syntaxVisibility
    }

    // MARK: Key handling

    @MainActor
    private func handleKeyEvent(_ event: NSEvent) {
        let editKey: EditKey
        let modifiers = event.modifierFlags

        switch event.keyCode {
        case 36: editKey = .returnKey
        case 51: editKey = .deleteBackward
        case 48 where modifiers.contains(.shift): editKey = .shiftTab
        case 48: editKey = .tab
        case 49: editKey = .space
        default: return // not a handled key; let inner view process it
        }

        let selection = SelectionModel(range: innerTextView.selectedRange())
        let action = EditBehaviour.handle(key: editKey, in: document, at: selection)

        guard !action.shouldPropagate else { return }

        if !action.replacement.isEmpty {
            innerTextView.insertText(action.replacement, replacementRange: selection.range)
        }
        if action.newSelectionOffset >= 0 {
            innerTextView.setSelectedRange(NSRange(location: action.newSelectionOffset, length: 0))
        }
    }

    // MARK: Selection change → onNodeFocus

    @MainActor
    fileprivate func selectionDidChange() {
        let range = innerTextView.selectedRange()
        onSelectionChange?(range)

        let offset = range.location
        let node = document.nodeAt(offset: offset)
        onNodeFocus?(node)

        layoutManager.cursorOffset = offset
        layoutManager.syntaxVisibility = configuration.syntaxVisibility
        // Re-display so syntax chrome dimming updates around the cursor
        if configuration.syntaxVisibility == .nearCursor {
            innerTextView.needsDisplay = true
        }
    }

    @MainActor
    fileprivate func textDidChange() {
        onTextChange?(document.source)
    }
}

// MARK: - Inner NSTextView subclass

/// Private NSTextView subclass that routes keyDown to owner before super.
private final class InnerTextView: NSTextView {
    var keyDownHandler: ((NSEvent) -> Void)?

    override func keyDown(with event: NSEvent) {
        keyDownHandler?(event)
        super.keyDown(with: event)
    }
}

// MARK: - NSTextViewDelegate bridge

private final class TextDelegate: NSObject, NSTextViewDelegate {
    weak var owner: MMDTextView?

    init(owner: MMDTextView) {
        self.owner = owner
    }

    func textDidChange(_ notification: Notification) {
        print("[TextDelegate] textDidChange fired")
        Task { @MainActor [weak self] in self?.owner?.textDidChange() }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        Task { @MainActor [weak self] in self?.owner?.selectionDidChange() }
    }
}

// MARK: - MMDTextStorage display invalidation

private extension MMDTextStorage {
    func invalidateDisplay() {
        beginEditing()
        edited([.editedAttributes, .editedCharacters], range: NSRange(location: 0, length: string.utf16.count), changeInLength: 0)
        endEditing()
    }
}

#endif

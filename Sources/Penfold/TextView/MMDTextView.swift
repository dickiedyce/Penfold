// MMDTextView.swift
// Penfold — Drop-in WYSIWYG editor view (§9, Phase 3)

import Foundation
#if canImport(AppKit)
import AppKit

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

public final class MMDTextView: NSView {

    public var document: MMDDocument
    public var theme: any MMDTheme
    public var configuration: MMDTextViewConfiguration

    public var onTextChange: ((String) -> Void)?
    public var onSelectionChange: ((NSRange) -> Void)?
    public var onNodeFocus: ((LocatedNode?) -> Void)?

    private let innerTextView: NSTextView
    private let storage: MMDTextStorage

    public init(
        document: MMDDocument,
        theme: any MMDTheme = DefaultTheme(),
        configuration: MMDTextViewConfiguration = .init()
    ) {
        self.document = document
        self.theme = theme
        self.configuration = configuration
        self.storage = MMDTextStorage(document: document, theme: theme)
        let layoutManager = MMDLayoutManager()
        let container = NSTextContainer()
        layoutManager.addTextContainer(container)
        storage.addLayoutManager(layoutManager)
        self.innerTextView = NSTextView(frame: .zero, textContainer: container)
        super.init(frame: .zero)
        setupTextView()
    }

    required init?(coder: NSCoder) { fatalError("Not implemented") }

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

    private func setupTextView() {
        innerTextView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(innerTextView)
        NSLayoutConstraint.activate([
            innerTextView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: configuration.horizontalPadding),
            innerTextView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -configuration.horizontalPadding),
            innerTextView.topAnchor.constraint(equalTo: topAnchor),
            innerTextView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        innerTextView.isRichText = false
        innerTextView.isContinuousSpellCheckingEnabled = configuration.spellChecking
        innerTextView.defaultParagraphStyle = {
            let ps = NSMutableParagraphStyle()
            ps.lineHeightMultiple = configuration.lineHeightMultiple
            return ps
        }()
    }
}
#endif

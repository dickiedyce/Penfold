// MMDFlavour.swift
// Penfold — Feature flags for MultiMarkdown dialect selection (§5.2)

public struct MMDFlavour: OptionSet, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let commonMarkBase     = MMDFlavour(rawValue: 1 << 0)
    public static let tables             = MMDFlavour(rawValue: 1 << 1)
    public static let footnotes          = MMDFlavour(rawValue: 1 << 2)
    public static let citations          = MMDFlavour(rawValue: 1 << 3)
    public static let metadata           = MMDFlavour(rawValue: 1 << 4)
    public static let math               = MMDFlavour(rawValue: 1 << 5)
    public static let strikethrough      = MMDFlavour(rawValue: 1 << 6)
    public static let highlight          = MMDFlavour(rawValue: 1 << 7)
    public static let criticMarkup       = MMDFlavour(rawValue: 1 << 8)
    public static let taskLists          = MMDFlavour(rawValue: 1 << 9)
    public static let definitionLists    = MMDFlavour(rawValue: 1 << 10)

    public static let multimarkdown6: MMDFlavour = [
        .commonMarkBase, .tables, .footnotes, .citations, .metadata,
        .math, .strikethrough, .highlight, .taskLists, .definitionLists
    ]
    public static let multimarkdown7: MMDFlavour = multimarkdown6.union(.criticMarkup)
    public static let commonMark: MMDFlavour = .commonMarkBase
}

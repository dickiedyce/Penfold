// SelectionModel.swift
// Penfold — Text selection representation (§8)

import Foundation

public struct SelectionModel: Equatable {
    public let range: NSRange

    public init(range: NSRange) {
        self.range = range
    }

    public var insertionPoint: Int { range.location }
    public var isCollapsed: Bool { range.length == 0 }
}

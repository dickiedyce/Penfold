// FixtureLoader.swift
// PenfoldTests — Loads paired .mmd/.html fixture files from the test bundle (§12.4)

import Foundation
import Testing

struct FixtureLoader {

    /// Load a single named fixture pair from a subdirectory of Fixtures/.
    static func loadFixture(name: String, subdir: String) throws -> (source: String, expectedHTML: String) {
        guard let fixturesURL = Bundle.module.resourceURL?.appendingPathComponent("Fixtures") else {
            throw FixtureError.bundleNotFound
        }
        let subdirURL = fixturesURL.appendingPathComponent(subdir)
        let mmdURL = subdirURL.appendingPathComponent("\(name).mmd")
        let htmlURL = subdirURL.appendingPathComponent("\(name).html")
        let source = try String(contentsOf: mmdURL, encoding: .utf8)
        let expectedHTML = try String(contentsOf: htmlURL, encoding: .utf8)
        return (source: source, expectedHTML: expectedHTML)
    }

    enum FixtureError: Error {
        case bundleNotFound
    }
}

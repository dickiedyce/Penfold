// AppDelegate.swift
// PenfoldTestApp — Application delegate and window setup (§13)

import AppKit
import SwiftUI
import Penfold

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)

        let document = MMDDocument()
        Task { @MainActor in
            document.setSource(Self.sampleMarkdown)
        }

        let contentView = ContentView(document: document)
        let hostingController = NSHostingController(rootView: contentView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.center()
        window.title = "Penfold TestApp"
        window.contentViewController = hostingController
        window.makeKeyAndOrderFront(nil)
        self.window = window

        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // MARK: Sample content

    private static let sampleMarkdown = """
    Title: Penfold Demo
    Author: Penfold TestApp

    # Welcome to Penfold

    This is a **live preview** of the *Penfold* MultiMarkdown editor library.

    ## Features

    - Pure-Swift recursive-descent parser
    - `NSTextStorage`-based editor with live AST sync
    - Themeable `NSAttributedString` rendering
    - Node-aware edit behaviour (lists, headings, code blocks)
    - HTML export via `HTMLExporter`

    ## Code Example

    ```swift
    let document = MMDDocument()
    document.setSource("# Hello")
    let html = await document.exportHTML()
    ```

    ## Math (MMD6)

    Inline: $E = mc^2$

    Display:

    $$
    \\int_0^\\infty e^{-x^2} dx = \\frac{\\sqrt{\\pi}}{2}
    $$

    ## Table

    | Feature        | Status  |
    | -------------- | ------- |
    | Parser         | Done    |
    | Renderer       | Done    |
    | Edit Behaviour | Done    |
    | TestApp        | Done    |

    ---

    > "The best tool is the one that gets out of your way."

    """
}

// ContentView.swift
// PenfoldTestApp — SwiftUI split-view with live editor and WKWebView HTML preview (§13)

import SwiftUI
import Combine
import WebKit
import Penfold

// MARK: - ContentView

struct ContentView: View {

    @State var document: MMDDocument

    init(document: MMDDocument) {
        self._document = State(initialValue: document)
    }

    var body: some View {
        HSplitView {
            EditorPane(document: document)
                .frame(minWidth: 350, idealWidth: 520)
            PreviewPane(document: document)
                .frame(minWidth: 350, idealWidth: 520)
        }
        .frame(minWidth: 700, minHeight: 400)
    }
}

// MARK: - EditorPane

struct EditorPane: View {

    let document: MMDDocument
    @State private var htmlPreview: String = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Editor")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                Spacer()
            }
            .background(.background)
            Divider()
            EditorViewRepresentable(document: document)
        }
    }
}

// MARK: - PreviewPane

struct PreviewPane: View {

    let document: MMDDocument
    @State private var html: String = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("HTML Preview")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                Spacer()
                Button("Refresh") {
                    refreshHTML()
                }
                .controlSize(.small)
                .padding(.trailing, 8)
            }
            .background(.background)
            Divider()
            WebViewRepresentable(html: html)
                .onAppear { refreshHTML() }
                .onReceive(document.$source) { _ in
                    refreshHTML()
                }
        }
    }

    @MainActor
    private func refreshHTML() {
        print("[PreviewPane] refreshHTML called")
        html = document.exportHTML()
    }
}

// MARK: - EditorViewRepresentable

struct EditorViewRepresentable: NSViewRepresentable {

    let document: MMDDocument

    func makeNSView(context: Context) -> MMDTextView {
        let view = MMDTextView(document: document)
        return view
    }

    func updateNSView(_ nsView: MMDTextView, context: Context) {}
}

// MARK: - WebViewRepresentable

struct WebViewRepresentable: NSViewRepresentable {

    let html: String

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        return WKWebView(frame: .zero, configuration: config)
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        print("[WebViewRepresentable] updateNSView called, html.count=\(html.count)")
        webView.loadHTMLString(wrappedHTML, baseURL: nil)
    }

    private var wrappedHTML: String {
        """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <style>
          body { font-family: -apple-system, sans-serif; max-width: 680px; margin: 40px auto; padding: 0 20px; line-height: 1.6; color: #1c1c1e; }
          code { background: #f2f2f7; padding: 2px 5px; border-radius: 4px; font-size: 0.9em; }
          pre  { background: #f2f2f7; padding: 16px; border-radius: 8px; overflow-x: auto; }
          blockquote { border-left: 3px solid #c7c7cc; margin: 0; padding-left: 16px; color: #636366; }
          table { border-collapse: collapse; width: 100%; }
          th, td { border: 1px solid #d1d1d6; padding: 8px 12px; text-align: left; }
          th { background: #f2f2f7; }
        </style>
        </head>
        <body>
        \(html)
        </body>
        </html>
        """
    }
}

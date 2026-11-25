import SwiftUI

struct LegalDocumentView: View {
    let document: LegalDocument

    @State private var markdown: String?
    @State private var failed = false
    @State private var loadToken = 0

    var body: some View {
        Group {
            if let markdown {
                ScrollView {
                    Text(markdownText(markdown))
                        .textSelection(.enabled)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else if failed {
                ContentUnavailableView {
                    Label(String(localized: "Couldn’t load the document"), systemImage: "exclamationmark.triangle")
                } actions: {
                    Button(String(localized: "Retry")) { loadToken += 1 }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
        .background(Color.byeByeSurface)
        .task(id: loadToken) { await load() }
    }

    private func markdownText(_ source: String) -> AttributedString {
        (try? AttributedString(
            markdown: source,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(source)
    }

    private func load() async {
        failed = false
        markdown = nil
        do {
            markdown = try await document.fetchMarkdown()
        } catch is CancellationError {
            return
        } catch {
            failed = true
        }
    }
}

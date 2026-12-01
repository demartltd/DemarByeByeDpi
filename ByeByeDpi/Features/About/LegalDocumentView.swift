import MarkdownUI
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
                    Markdown(markdown)
                        .markdownTheme(.byeBye)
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
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .background(Color.byeByeSurface)
        .task(id: loadToken) { await load() }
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

private extension Theme {
    static let byeBye = Theme()
        .text {
            ForegroundColor(.byeByeOnSurface)
            FontSize(15)
        }
        .code {
            FontFamilyVariant(.monospaced)
            FontSize(.em(0.85))
            ForegroundColor(.byeByeOnSurface)
            BackgroundColor(.byeByeSurfaceContainerHighest)
        }
        .link {
            ForegroundColor(.byeByePrimary)
        }
        .heading1 { configuration in
            configuration.label
                .markdownMargin(top: 16, bottom: 10)
                .markdownTextStyle {
                    FontWeight(.bold)
                    FontSize(.em(1.6))
                    ForegroundColor(.byeByeOnSurface)
                }
        }
        .heading2 { configuration in
            configuration.label
                .markdownMargin(top: 14, bottom: 8)
                .markdownTextStyle {
                    FontWeight(.semibold)
                    FontSize(.em(1.3))
                    ForegroundColor(.byeByeOnSurface)
                }
        }
        .paragraph { configuration in
            configuration.label
                .relativeLineSpacing(.em(0.2))
                .markdownMargin(top: 0, bottom: 12)
        }
        .codeBlock { configuration in
            configuration.label
                .padding(12)
                .background(Color.byeByeSurfaceContainerHighest)
                .markdownMargin(top: 0, bottom: 12)
        }
        .table { configuration in
            configuration.label
                .markdownTableBackgroundStyle(
                    .alternatingRows(Color.byeByeSurface, Color.byeByeSurfaceContainerHighest)
                )
                .markdownMargin(top: 0, bottom: 12)
        }
}

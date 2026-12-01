import CoreText
import SwiftUI

/// Font Awesome 6 Brands — parity with Demar VPN / Android SettingsLinksStrip.
enum FontAwesomeBrands {
    static let fontName = "FontAwesome6Brands-Regular"

    /// Order: X, Bluesky, Threads, GitHub (this repo).
    static let links: [(glyph: String, url: URL)] = [
        ("\u{e61b}", URL(string: "https://x.com/DemarLtd")!),
        ("\u{e671}", URL(string: "https://bsky.app/profile/demarltd.bsky.social/")!),
        ("\u{e618}", URL(string: "https://www.threads.com/@demarltd")!),
        ("\u{f09b}", URL(string: "https://github.com/demartltd/DemarByeByeDpi")!),
    ]

    static func register() {
        guard let url = Bundle.main.url(forResource: "fa-brands-400", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

struct BrandIconView: View {
    var glyph: String
    var size: CGFloat = 26

    var body: some View {
        Text(glyph)
            .font(.custom(FontAwesomeBrands.fontName, size: size))
            .frame(width: size, height: size)
            .foregroundStyle(Color.byeByePrimary)
    }
}

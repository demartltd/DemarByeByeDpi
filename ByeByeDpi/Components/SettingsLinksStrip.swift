import SwiftUI

struct SettingsLinksStrip: View {
    var body: some View {
        HStack(spacing: 12) {
            ForEach(Array(FontAwesomeBrands.links.enumerated()), id: \.offset) { _, link in
                Link(destination: link.url) {
                    BrandIconView(glyph: link.glyph)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.byeByePrimary.opacity(0.10))
                        )
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

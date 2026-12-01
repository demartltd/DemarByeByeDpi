import SwiftUI

struct SettingsActionButton: View {
    let systemImage: String
    let title: String
    let subtitle: String
    var showsChevron: Bool = false
    var iconColor: Color = .byeByePrimary
    var iconMulticolor: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Group {
            if let action {
                Button(action: action) { label }
                    .buttonStyle(.plain)
            } else {
                label
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
        )
    }

    private var label: some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 24))
                .symbolRenderingMode(iconMulticolor ? .multicolor : .monochrome)
                .foregroundStyle(iconColor)
                .frame(width: 24, height: 24)
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(iconColor.opacity(0.10))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.byeByeTitleMedium)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.byeByeOnSurface)
                Text(subtitle)
                    .font(.byeByeBodySmall)
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
            }
        }
        .contentShape(Rectangle())
    }
}

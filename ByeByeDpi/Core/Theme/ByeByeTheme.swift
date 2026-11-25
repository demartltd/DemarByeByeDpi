import SwiftUI

/// Dark black-and-white theme (no brand blue).
enum ByeBye {
    enum Color {
        static let accent = gray(0.92)
        static let onAccent = gray(0.08)
        static let accentMuted = gray(0.28)
        static let onAccentMuted = gray(0.92)

        static let background = gray(0.06)
        static let card = gray(0.16)
        static let label = gray(0.92)
        static let secondaryLabel = gray(0.62)
        static let separator = gray(0.38)

        static let success = gray(0.78)
        static let onSuccess = gray(0.12)
        static let warning = gray(0.70)
        static let onWarning = gray(0.12)
        static let danger = gray(0.85)
        static let onDanger = gray(0.08)
        static let dangerMuted = gray(0.22)
        static let onDangerMuted = gray(0.90)

        private static func gray(_ v: Double) -> SwiftUI.Color {
            SwiftUI.Color(red: v, green: v, blue: v)
        }
    }

    enum Font {
        static let headline = SwiftUI.Font.system(size: 28, weight: .regular)
        static let title = SwiftUI.Font.system(size: 22, weight: .regular)
        static let rowTitle = SwiftUI.Font.system(size: 16, weight: .semibold)
        static let body = SwiftUI.Font.system(size: 14, weight: .regular)
        static let caption = SwiftUI.Font.system(size: 12, weight: .regular)
        static let button = SwiftUI.Font.system(size: 14, weight: .medium)
    }
}

extension SwiftUI.Color {
    static let byeByePrimary = ByeBye.Color.accent
    static let byeByeOnPrimary = ByeBye.Color.onAccent
    static let byeByePrimaryContainer = ByeBye.Color.accentMuted
    static let byeByeOnPrimaryContainer = ByeBye.Color.onAccentMuted
    static let byeByeSecondary = ByeBye.Color.success
    static let byeByeOnSecondary = ByeBye.Color.onSuccess
    static let byeByeTertiary = ByeBye.Color.warning
    static let byeByeOnTertiary = ByeBye.Color.onWarning
    static let byeByeError = ByeBye.Color.danger
    static let byeByeOnError = ByeBye.Color.onDanger
    static let byeByeErrorContainer = ByeBye.Color.dangerMuted
    static let byeByeOnErrorContainer = ByeBye.Color.onDangerMuted
    static let byeByeSurface = ByeBye.Color.background
    static let byeByeOnSurface = ByeBye.Color.label
    static let byeByeSurfaceContainerHighest = ByeBye.Color.card
    static let byeByeOnSurfaceVariant = ByeBye.Color.secondaryLabel
    static let byeByeOutline = ByeBye.Color.separator
    static let byeByeOutlineVariant = ByeBye.Color.separator.opacity(0.55)
}

extension SwiftUI.Font {
    static let byeByeHeadlineMedium = ByeBye.Font.headline
    static let byeByeTitleLarge = ByeBye.Font.title
    static let byeByeTitleMedium = ByeBye.Font.rowTitle
    static let byeByeBodyMedium = ByeBye.Font.body
    static let byeByeBodySmall = ByeBye.Font.caption
    static let byeByeLabelLarge = ByeBye.Font.button
}

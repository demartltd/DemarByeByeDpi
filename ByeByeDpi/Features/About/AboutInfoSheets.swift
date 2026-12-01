import SwiftUI

struct HowItWorksSheet: View {
    var onClose: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            sheetHandle
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(String(localized: "How does it work?"))
                        .font(.byeByeTitleLarge)
                        .foregroundStyle(Color.byeByeOnSurface)

                    Text(String(localized: "ByeDpi is not a remote VPN. It gently reshapes your packets on this device so the ISP filter stops recognizing blocked sites — without sending your traffic to someone else’s server."))
                        .font(.byeByeBodyMedium)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)

                    Text(String(localized: "It is a free way to bypass blocks in countries with censorship. If you need real privacy, use a VPN."))
                        .font(.byeByeBodyMedium)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)

                    Text(String(localized: "ByeDpi cannot unlock every site. Some will open, some will not — it depends on your ISP and the chosen packet-mixing method."))
                        .font(.byeByeBodyMedium)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)

                    HowItWorksDiagramCard(
                        title: String(localized: "Without ByeDpi"),
                        caption: String(localized: "The filter reads the site name in the packet and blocks it.")
                    ) {
                        HowItWorksFlowRow(nodes: [
                            .init("iphone", String(localized: "You")),
                            .init("eye.trianglebadge.exclamationmark", String(localized: "Filter"), tone: .warn),
                            .init("globe", String(localized: "Site"), tone: .blocked),
                        ], outcome: .blocked)
                    }

                    HowItWorksDiagramCard(
                        title: String(localized: "With ByeDpi"),
                        caption: String(localized: "Packets are split or shuffled first. The filter gets confused, the site still opens.")
                    ) {
                        HowItWorksFlowRow(nodes: [
                            .init("iphone", String(localized: "You")),
                            .init("wand.and.stars", String(localized: "ByeDpi"), tone: .ok),
                            .init("eye.slash", String(localized: "Filter"), tone: .muted),
                            .init("globe", String(localized: "Site"), tone: .ok),
                        ], outcome: .ok)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)

            Button(action: close) {
                Text(String(localized: "Close"))
                    .font(.byeByeTitleMedium)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.byeByeSurface)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .contentShape(Rectangle())
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.byeByePrimary))
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.byeByeSurface)
        .byeByeSheetPresentation([.large])
    }

    private func close() {
        onClose()
        dismiss()
    }

    @ViewBuilder
    private var sheetHandle: some View {
        #if os(iOS)
        Capsule()
            .fill(Color.byeByeOnSurfaceVariant.opacity(0.4))
            .frame(width: 32, height: 4)
            .padding(.top, 16)
            .padding(.bottom, 12)
        #else
        EmptyView()
        #endif
    }
}

struct CreditsSheet: View {
    private let credits: [(title: String, subtitle: String, url: URL)] = [
        (
            "ByeDPI",
            String(localized: "Original ciadpi / ByeDPI by hufrea"),
            URL(string: "https://github.com/hufrea/byedpi")!
        ),
        (
            "ByeByeDPI Android",
            String(localized: "Android client by romanvht"),
            URL(string: "https://github.com/romanvht/ByeByeDPI")!
        ),
        (
            "Demar VPN",
            String(localized: "The best VPN"),
            URL(string: "https://demarfast.space/")!
        ),
    ]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Array(credits.enumerated()), id: \.offset) { _, item in
                Link(destination: item.url) {
                    SettingsActionButton(
                        systemImage: "link",
                        title: item.title,
                        subtitle: item.subtitle,
                        showsChevron: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .byeByeSheetChrome(horizontalPadding: 16, bottomPadding: 8)
    }
}

// MARK: - How-it-works diagrams

private struct HowItWorksDiagramCard<Content: View>: View {
    let title: String
    let caption: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.byeByeTitleMedium)
                .fontWeight(.semibold)
                .foregroundStyle(Color.byeByeOnSurface)
            content
            Text(caption)
                .font(.byeByeBodySmall)
                .foregroundStyle(Color.byeByeOnSurfaceVariant)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.byeByeSurfaceContainerHighest.opacity(0.55))
        )
    }
}

private enum HowItWorksTone {
    case normal, warn, blocked, ok, muted

    var color: Color {
        switch self {
        case .normal: .byeByeOnSurface
        case .warn: Color(red: 0.95, green: 0.72, blue: 0.28)
        case .blocked: Color(red: 0.95, green: 0.38, blue: 0.38)
        case .ok: Color(red: 0.45, green: 0.82, blue: 0.55)
        case .muted: .byeByeOnSurfaceVariant
        }
    }
}

private struct HowItWorksNode: Identifiable {
    let id = UUID()
    let systemImage: String
    let title: String
    let tone: HowItWorksTone

    init(_ systemImage: String, _ title: String, tone: HowItWorksTone = .normal) {
        self.systemImage = systemImage
        self.title = title
        self.tone = tone
    }
}

private enum HowItWorksOutcome {
    case blocked, ok
}

private struct HowItWorksFlowRow: View {
    let nodes: [HowItWorksNode]
    let outcome: HowItWorksOutcome

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                ForEach(Array(nodes.enumerated()), id: \.element.id) { index, node in
                    if index > 0 {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.byeByeOnSurfaceVariant.opacity(0.7))
                    }
                    HowItWorksNodeChip(node: node)
                }
            }
            .frame(maxWidth: .infinity)

            Label(
                outcome == .blocked
                    ? String(localized: "Blocked")
                    : String(localized: "Opens"),
                systemImage: outcome == .blocked ? "xmark.circle.fill" : "checkmark.circle.fill"
            )
            .font(.byeByeBodySmall)
            .fontWeight(.semibold)
            .foregroundStyle(outcome == .blocked ? HowItWorksTone.blocked.color : HowItWorksTone.ok.color)
            .frame(maxWidth: .infinity)
        }
    }
}

private struct HowItWorksNodeChip: View {
    let node: HowItWorksNode

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: node.systemImage)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(node.tone.color)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(node.tone.color.opacity(0.14))
                )
            Text(node.title)
                .font(.byeByeBodySmall)
                .foregroundStyle(Color.byeByeOnSurface)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }
}

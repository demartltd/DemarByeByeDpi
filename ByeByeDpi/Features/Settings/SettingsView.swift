import SwiftUI

struct SettingsView: View {
    @Bindable var appState: AppState
    let isActive: Bool

    var body: some View {
        Group {
            if isActive {
                activeContent
            } else {
                Color.clear
            }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
    }

    private var activeContent: some View {
        ScrollView {
            VStack(spacing: 0) {
                settingsHeader
                Spacer().frame(height: 32)

                VStack(spacing: 12) {
                    ForEach(SettingsMenuItem.all) { item in
                        SettingsActionButton(
                            systemImage: item.systemImage,
                            title: item.title,
                            subtitle: item.subtitle,
                            showsChevron: true,
                            action: {}
                        )
                    }
                }

                Spacer().frame(height: 36)
                versionFooter
            }
            .padding(.horizontal, 16)
            .padding(.top, 64)
            .padding(.bottom, 20)
        }
    }

    private var settingsHeader: some View {
        VStack(spacing: 16) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 64))
                .foregroundStyle(Color.byeByePrimary)
            Text("ByeByeDpi")
                .font(.byeByeHeadlineMedium)
                .foregroundStyle(Color.byeByeOnSurface)
            Text(String(localized: "Connection and app settings"))
                .font(.byeByeBodyMedium)
                .foregroundStyle(Color.byeByeOnSurfaceVariant)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var versionFooter: some View {
        Text(appVersionLabel)
            .font(.byeByeBodySmall)
            .foregroundStyle(Color.byeByeOnSurface.opacity(0.50))
            .multilineTextAlignment(.center)
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
    }

    private var appVersionLabel: String {
        let marketing = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "ByeByeDpi - \(marketing) (\(build))"
    }
}

private enum SettingsMenuItem: String, CaseIterable, Identifiable {
    case appSettings, feedback, documents

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .appSettings: "gearshape.2"
        case .feedback: "star.bubble"
        case .documents: "doc.on.doc"
        }
    }

    var title: String {
        switch self {
        case .appSettings: String(localized: "App settings")
        case .feedback: String(localized: "Support")
        case .documents: String(localized: "Documents")
        }
    }

    var subtitle: String {
        switch self {
        case .appSettings: String(localized: "Connection and feature status")
        case .feedback: String(localized: "Ask a question or get help with the app")
        case .documents: String(localized: "Terms of use and privacy")
        }
    }

    static var all: [SettingsMenuItem] { allCases }
}

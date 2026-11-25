import SwiftUI

struct AboutView: View {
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
                VStack(spacing: 16) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Color.byeByePrimary)
                    Text(String(localized: "About"))
                        .font(.byeByeHeadlineMedium)
                        .foregroundStyle(Color.byeByeOnSurface)
                    Text(String(localized: "About placeholder"))
                        .font(.byeByeBodyMedium)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 64)

                Spacer().frame(height: 36)

                Text(appVersionLabel)
                    .font(.byeByeBodySmall)
                    .foregroundStyle(Color.byeByeOnSurface.opacity(0.50))
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
    }

    private var appVersionLabel: String {
        let marketing = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "ByeByeDpi - \(marketing) (\(build))"
    }
}

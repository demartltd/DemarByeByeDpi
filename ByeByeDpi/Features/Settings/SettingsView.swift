import SwiftUI

struct SettingsView: View {
    let isActive: Bool

    var body: some View {
        Group {
            if isActive { activeContent } else { Color.clear }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
    }

    private var activeContent: some View {
        ScrollView {
            VStack(spacing: 0) {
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

                Spacer().frame(height: 32)

                NavigationLink {
                    AppSettingsView()
                } label: {
                    SettingsActionButton(
                        systemImage: "gearshape.2",
                        title: String(localized: "App settings"),
                        subtitle: String(localized: "DPI strategy and DNS"),
                        showsChevron: true
                    )
                }
                .buttonStyle(.plain)

                Spacer().frame(height: 36)
                Text(Bundle.main.byeByeVersionLabel)
                    .font(.byeByeBodySmall)
                    .foregroundStyle(Color.byeByeOnSurface.opacity(0.50))
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.top, 64)
            .padding(.bottom, 20)
        }
    }
}

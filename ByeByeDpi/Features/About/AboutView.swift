import SwiftUI

struct AboutView: View {
    let isActive: Bool

    @State private var showHowItWorks = false
    @State private var showCredits = false
    @State private var showDocumentsMenu = false
    @State private var documentRoute: LegalDocument?
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    private var topPadding: CGFloat {
        #if os(iOS)
        horizontalSizeClass == .regular ? 24 : 64
        #else
        64
        #endif
    }

    var body: some View {
        Group {
            if isActive { activeContent } else { Color.clear }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
        .navigationTitle(String(localized: "About"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .byeByeBottomSheet(isPresented: $showHowItWorks, expandsToLarge: true) {
            HowItWorksSheet(onClose: { showHowItWorks = false })
        }
        .byeByeBottomSheet(isPresented: $showCredits) {
            CreditsSheet()
        }
        .documentsMenu(isPresented: $showDocumentsMenu) { documentRoute = $0 }
        .navigationDestination(item: $documentRoute) { doc in
            LegalDocumentView(document: doc)
        }
    }

    private var activeContent: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 16) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 64))
                        .foregroundStyle(Color.byeByePrimary)
                    Text("Demar ByeDpi")
                        .font(.byeByeHeadlineMedium)
                        .foregroundStyle(Color.byeByeOnSurface)
                    Text(String(localized: "Local ByeDpi SOCKS proxy with Packet Tunnel DPI bypass."))
                        .font(.byeByeBodyMedium)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)

                Spacer().frame(height: 32)
                SettingsLinksStrip()
                Spacer().frame(height: 32)

                VStack(spacing: 12) {
                    SettingsActionButton(
                        systemImage: "questionmark.circle",
                        title: String(localized: "How does it work?"),
                        subtitle: String(localized: "DPI bypass in plain words"),
                        action: { showHowItWorks = true }
                    )
                    SettingsActionButton(
                        systemImage: "doc.on.doc",
                        title: String(localized: "Documents"),
                        subtitle: String(localized: "Terms of use and privacy"),
                        action: { showDocumentsMenu = true }
                    )
                    SettingsActionButton(
                        systemImage: "heart.fill",
                        title: String(localized: "Credits"),
                        subtitle: String(localized: "Upstream projects"),
                        iconColor: Color(red: 1, green: 0.35, blue: 0.45),
                        iconMulticolor: true,
                        action: { showCredits = true }
                    )
                }

                Spacer().frame(height: 36)

                VStack(spacing: 4) {
                    Text(String(localized: "License: GNU GPLv3"))
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    Text(Bundle.main.byeByeVersionLabel)
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurface.opacity(0.50))
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.top, topPadding)
            .padding(.bottom, 20)
        }
        #if os(iOS)
        .contentMargins(.top, 0, for: .scrollContent)
        #endif
    }
}

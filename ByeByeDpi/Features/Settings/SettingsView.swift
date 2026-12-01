import SwiftUI

struct SettingsView: View {
    @Bindable var appState: AppState
    let isActive: Bool

    var body: some View {
        Group {
            if isActive {
                AppSettingsView(appState: appState)
            } else {
                Color.clear
            }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
        // Root chrome: keep title for back/history, hide bar (iPad top tabs + bar = huge gap).
        .navigationTitle(String(localized: "Settings"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }
}

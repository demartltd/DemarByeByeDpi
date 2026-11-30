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
    }
}

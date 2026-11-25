import SwiftUI

struct SettingsView: View {
    let isActive: Bool

    var body: some View {
        Group {
            if isActive {
                AppSettingsView()
            } else {
                Color.clear
            }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
    }
}

import SwiftUI

@main
struct ByeByeDpiApp: App {
    @State private var appState = AppState()

    init() {
        AppTheme.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(appState: appState)
                .preferredColorScheme(.dark)
        }
    }
}

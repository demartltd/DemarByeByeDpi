import SwiftUI

@main
struct ByeByeDpiApp: App {
    @State private var appState = AppState()

    init() {
        AppTheme.configureAppearance()
        FontAwesomeBrands.register()
        // Before any view reads TunnelConfig.strategyId.
        FirstRun.applyIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(appState: appState)
                .preferredColorScheme(.dark)
        }
    }
}

import Foundation

@MainActor
@Observable
final class AppState {
    /// Placeholder for future DPI / session state.
    var isReady = false

    func bootstrap() async {
        isReady = true
    }
}

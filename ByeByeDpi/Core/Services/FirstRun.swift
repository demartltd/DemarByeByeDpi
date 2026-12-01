import Foundation

/// Host-app first launch — not linked into Packet Tunnel.
enum FirstRun {
    private static let pendingHowItWorksKey = "pendingHowItWorksSheet"

    /// Call from `App.init` before any view reads `TunnelConfig.strategyId`.
    static func applyIfNeeded() {
        guard !TunnelConfig.hasStoredStrategy else { return }
        if let ru1 = StrategyCatalog.all.first(where: { $0.shortTitle == "RU-1" }) {
            TunnelConfig.selectStrategy(id: ru1.id, cli: ru1.cli)
        } else {
            TunnelConfig.selectStrategy(id: "legacy-rf1", cli: TunnelConfig.rf1CLI)
        }
        UserDefaults.standard.set(true, forKey: pendingHowItWorksKey)
    }

    static func consumePendingHowItWorksSheet() -> Bool {
        let show = UserDefaults.standard.bool(forKey: pendingHowItWorksKey)
        if show { UserDefaults.standard.set(false, forKey: pendingHowItWorksKey) }
        return show
    }
}

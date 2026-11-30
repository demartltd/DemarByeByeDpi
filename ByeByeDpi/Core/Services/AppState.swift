import Foundation
import NetworkExtension

@MainActor
@Observable
final class AppState {
    var lastError: String?
    var downloadBps: Double = 0
    var uploadBps: Double = 0

    let tunnel = TunnelService()
    let lab = StrategyLabRunner()

    var tunnelStatus: NEVPNStatus { tunnel.status }
    var isConnected: Bool { tunnel.isConnected }
    var isBusy: Bool { tunnel.isBusy }

    func bootstrap() async {
        // Clear stale Dynamic Island from a previous crash / killed lab.
        await LabLiveActivity.endAll()
        reconcileStrategySelection()
        await tunnel.bootstrap()
    }

    /// Map legacy rf1/rf2 ids onto catalog SHA ids and refresh App Group CLI cache.
    func reconcileStrategySelection() {
        if TunnelConfig.isCustom {
            TunnelConfig.selectCustom()
            return
        }
        if let item = StrategyCatalog.item(id: TunnelConfig.strategyId) {
            TunnelConfig.selectStrategy(id: item.id, cli: item.cli)
            return
        }
        let cli = TunnelConfig.activeStrategyCLI
        if let item = StrategyCatalog.all.first(where: { $0.cli == cli }) {
            TunnelConfig.selectStrategy(id: item.id, cli: item.cli)
            return
        }
        let fallback = StrategyCatalog.all.first { $0.cli == TunnelConfig.rf1CLI }
            ?? StrategyCatalog.all[0]
        TunnelConfig.selectStrategy(id: fallback.id, cli: fallback.cli)
    }

    func toggleTunnel() async {
        lastError = nil
        if lab.isRunning { lab.cancel() }
        do {
            try await tunnel.toggle()
            if !isConnected { resetThroughput() }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func resetThroughput() {
        downloadBps = 0
        uploadBps = 0
    }

    func runHomeThroughputSampling() async {
        while !Task.isCancelled {
            if isConnected, let t = ThroughputStore.read() {
                uploadBps = Double(t.up)
                downloadBps = Double(t.down)
            } else if !isConnected {
                resetThroughput()
            }
            try? await Task.sleep(for: .seconds(1))
        }
    }
}

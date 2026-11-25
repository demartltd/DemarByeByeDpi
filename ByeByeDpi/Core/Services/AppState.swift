import Foundation
import NetworkExtension

@MainActor
@Observable
final class AppState {
    var lastError: String?
    var downloadBps: Double = 0
    var uploadBps: Double = 0

    private let tunnel = TunnelService()

    var tunnelStatus: NEVPNStatus { tunnel.status }
    var isConnected: Bool { tunnel.isConnected }
    var isBusy: Bool { tunnel.isBusy }

    func bootstrap() async {
        await tunnel.bootstrap()
    }

    func toggleTunnel() async {
        lastError = nil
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

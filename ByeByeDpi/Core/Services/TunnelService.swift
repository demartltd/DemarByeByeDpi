import Foundation
import NetworkExtension

@MainActor
@Observable
final class TunnelService {
    private(set) var status: NEVPNStatus = .invalid
    @ObservationIgnored private var statusObserver: NSObjectProtocol?

    var isConnected: Bool { status == .connected }
    var isBusy: Bool { status == .connecting || status == .disconnecting || status == .reasserting }

    func bootstrap() async {
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let connection = note.object as? NEVPNConnection else { return }
            Task { @MainActor in
                self?.status = connection.status
            }
        }
        await refreshStatus()
    }

    deinit {
        if let statusObserver {
            NotificationCenter.default.removeObserver(statusObserver)
        }
    }

    func toggle() async throws {
        if isConnected || status == .connecting {
            try await stop()
        } else {
            try await start()
        }
    }

    func start() async throws {
        let manager = try await loadOrCreateManager()
        manager.isEnabled = true
        manager.localizedDescription = "ByeByeDpi"

        let proto = NETunnelProviderProtocol()
        proto.providerBundleIdentifier = TunnelConstants.providerBundleID
        proto.serverAddress = TunnelConstants.tunAddress
        let options = TunnelConfig.providerOptions()
        proto.providerConfiguration = options
        proto.excludeLocalNetworks = true
        manager.protocolConfiguration = proto

        try await manager.saveToPreferences()
        try await manager.loadFromPreferences()
        try manager.connection.startVPNTunnel(options: options)
        status = manager.connection.status
    }

    func stop() async throws {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        guard let manager = managers.first else { return }
        manager.connection.stopVPNTunnel()
        status = manager.connection.status
    }

    private func refreshStatus() async {
        let managers = (try? await NETunnelProviderManager.loadAllFromPreferences()) ?? []
        status = managers.first?.connection.status ?? .invalid
    }

    private func loadOrCreateManager() async throws -> NETunnelProviderManager {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        return managers.first ?? NETunnelProviderManager()
    }
}

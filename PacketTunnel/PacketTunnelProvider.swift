import NetworkExtension
import SystemConfiguration
import Tun2SocksKit
import ByeDPIKit

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private var statsTimer: DispatchSourceTimer?
    private var lastUpBytes: Int = 0
    private var lastDownBytes: Int = 0
    private var lastSampleAt: Date?

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        let cached = protocolConfiguration as? NETunnelProviderProtocol
        let cachedCfg = cached?.providerConfiguration

        var listenIP = (options?[TunnelConstants.OptionKey.listenIP] as? String)
            ?? (cachedCfg?[TunnelConstants.OptionKey.listenIP] as? String)
            ?? "127.0.0.1"

        if ["127.0.0.1", "::1", "0.0.0.0", "::"].contains(listenIP) {
            listenIP = wifiIPv4() ?? "0.0.0.0"
        }

        let port = (options?[TunnelConstants.OptionKey.listenPort] as? NSNumber)?.uint16Value
            ?? (cachedCfg?[TunnelConstants.OptionKey.listenPort] as? NSNumber)?.uint16Value
            ?? TunnelConstants.defaultPort

        let dns = (options?[TunnelConstants.OptionKey.dns] as? String)
            ?? (cachedCfg?[TunnelConstants.OptionKey.dns] as? String)
            ?? TunnelConstants.defaultDNS

        var args = (options?[TunnelConstants.OptionKey.cmdArgs] as? [String])
            ?? (cachedCfg?[TunnelConstants.OptionKey.cmdArgs] as? [String])
            ?? TunnelConfig.byeDPIArgs(listenIP: listenIP)

        if args.first != "ciadpi" {
            args.insert("ciadpi", at: 0)
        }
        if let i = args.firstIndex(of: "-i"), args.index(after: i) < args.endIndex {
            args[args.index(after: i)] = listenIP
        } else {
            args.insert(contentsOf: ["-i", listenIP], at: 1)
        }
        if let p = args.firstIndex(of: "-p"), args.index(after: p) < args.endIndex {
            args[args.index(after: p)] = String(port)
        }

        let mtu = TunnelConstants.tunMTU
        let yaml = """
        tunnel:
          mtu: \(mtu)
        socks5:
          port: \(port)
          address: \(listenIP)
          udp: 'udp'
        misc:
          task-stack-size: 24576
          tcp-buffer-size: 4096
          max-session-count: 1200
        """

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: listenIP)
        settings.mtu = NSNumber(value: mtu)

        let dnsSettings = NEDNSSettings(servers: [dns, "8.8.8.8"])
        dnsSettings.matchDomains = [""]
        settings.dnsSettings = dnsSettings

        let ipv4 = NEIPv4Settings(
            addresses: [TunnelConstants.tunAddress],
            subnetMasks: ["255.255.255.0"]
        )
        ipv4.includedRoutes = [NEIPv4Route.default()]
        var excluded = [
            NEIPv4Route(destinationAddress: "192.168.0.0", subnetMask: "255.255.0.0"),
            NEIPv4Route(destinationAddress: "10.0.0.0", subnetMask: "255.0.0.0"),
            NEIPv4Route(destinationAddress: "172.16.0.0", subnetMask: "255.240.0.0"),
            NEIPv4Route(destinationAddress: dns, subnetMask: "255.255.255.255"),
        ]
        if listenIP != "0.0.0.0" {
            excluded.append(NEIPv4Route(destinationAddress: listenIP, subnetMask: "255.255.255.255"))
        }
        ipv4.excludedRoutes = excluded
        settings.ipv4Settings = ipv4

        let byeArgs = args
        let tunYAML = yaml
        setTunnelNetworkSettings(settings) { [weak self] error in
            guard error == nil else {
                completionHandler(error)
                return
            }
            Task(priority: .high) {
                if let startError = await ByeDPI.start(args: byeArgs) {
                    completionHandler(startError)
                    return
                }
                let code = await Socks5Tunnel.run(with: .string(content: tunYAML))
                if code == 0 {
                    self?.startStatsSampling()
                    completionHandler(nil)
                } else {
                    _ = ByeDPI.forceStop()
                    completionHandler(NSError(domain: NEVPNErrorDomain, code: Int(code)))
                }
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        stopStatsSampling()
        ThroughputStore.clear()
        Socks5Tunnel.stop()
        if ByeDPI.proxyStarted {
            _ = ByeDPI.forceStop()
        }
        completionHandler()
    }

    private func startStatsSampling() {
        stopStatsSampling()
        let sample = Socks5Tunnel.stats
        lastUpBytes = sample.up.bytes
        lastDownBytes = sample.down.bytes
        lastSampleAt = Date()
        ThroughputStore.write(upBps: 0, downBps: 0)

        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        timer.schedule(deadline: .now() + 1, repeating: 1)
        timer.setEventHandler { [weak self] in
            self?.sampleThroughput()
        }
        statsTimer = timer
        timer.resume()
    }

    private func stopStatsSampling() {
        statsTimer?.cancel()
        statsTimer = nil
        lastSampleAt = nil
    }

    private func sampleThroughput() {
        let now = Date()
        let sample = Socks5Tunnel.stats
        defer {
            lastUpBytes = sample.up.bytes
            lastDownBytes = sample.down.bytes
            lastSampleAt = now
        }
        guard let lastSampleAt else { return }
        let dt = now.timeIntervalSince(lastSampleAt)
        guard dt > 0.2 else { return }

        let upDelta = max(0, sample.up.bytes - lastUpBytes)
        let downDelta = max(0, sample.down.bytes - lastDownBytes)
        let upBps = Int64(Double(upDelta) / dt)
        let downBps = Int64(Double(downDelta) / dt)
        ThroughputStore.write(upBps: upBps, downBps: downBps)
    }

    private func wifiIPv4() -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        var found: String?
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let iface = ptr.pointee
            guard iface.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            let name = String(cString: iface.ifa_name)
            guard name.hasPrefix("en") else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(
                iface.ifa_addr,
                socklen_t(iface.ifa_addr.pointee.sa_len),
                &host,
                socklen_t(host.count),
                nil,
                0,
                NI_NUMERICHOST
            )
            found = String(cString: host)
            if name == "en0" { break }
        }
        return found
    }
}

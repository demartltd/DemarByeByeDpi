import Foundation

enum TunnelConstants {
    static let providerBundleID = "com.demar.byebyedpi.PacketTunnel"
    static let appGroupID = "group.com.demar.byebyedpi"
    static let defaultPort: UInt16 = 10_800
    static let defaultDNS = "1.1.1.1"
    static let tunAddress = "10.0.0.1"
    static let tunMTU: UInt16 = 1_500
    static let bufSize = 16_384
    static let maxConn = 512

    static var appGroupDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    enum OptionKey {
        static let cmdArgs = "cmdArgs"
        static let listenIP = "listenIP"
        static let listenPort = "listenPort"
        static let dns = "dns"
    }
}

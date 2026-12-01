import Foundation

enum TunnelConfig {
    static let customId = "custom"

    /// Darwin-safe RU presets (no -S / -f / -Y).
    static let rf1CLI =
        "-d1 -d3+s -s6+s -d9+s -s12+s -d15+s -s20+s -d25+s -s30+s -d35+s -r1+s -a1 -As -d1 -d3+s -s6+s -d9+s -s12+s -d15+s -s20+s -d25+s -s30+s -d35+s -a1"
    static let rf2CLI =
        "-o1 -d1 -a1 -At,r,s -s1 -d1 -s5+s -s10+s -s15+s -s20+s -r1+s -a1 -As -s1 -d1 -s5+s -s10+s -s15+s -s20+s -a1"

    private static let strategyIdKey = "strategyId"
    private static let cachedCLIKey = "cachedStrategyCLI"
    private static let legacyPresetKey = "strategyPreset"
    private static let customCLIKey = "customCLI"
    private static let dnsKey = "dnsServer"

    private static var defaults: UserDefaults { TunnelConstants.appGroupDefaults }

    static var strategyId: String {
        get {
            if let id = defaults.string(forKey: strategyIdKey), !id.isEmpty {
                return id
            }
            return migrateLegacyPreset()
        }
        set { defaults.set(newValue, forKey: strategyIdKey) }
    }

    static var isCustom: Bool { strategyId == customId }

    static var customCLI: String {
        get { defaults.string(forKey: customCLIKey) ?? "" }
        set {
            defaults.set(newValue, forKey: customCLIKey)
            if isCustom { defaults.set(newValue, forKey: cachedCLIKey) }
        }
    }

    static var dnsServer: String {
        get {
            let value = defaults.string(forKey: dnsKey) ?? ""
            return value.isEmpty ? TunnelConstants.defaultDNS : value
        }
        set { defaults.set(newValue, forKey: dnsKey) }
    }

    /// Resolved CLI for Packet Tunnel / lab. App Group cache keeps the extension catalog-free.
    static var activeStrategyCLI: String {
        if isCustom { return customCLI }
        if let cli = defaults.string(forKey: cachedCLIKey), !cli.isEmpty { return cli }
        return rf1CLI
    }

    static func selectStrategy(id: String, cli: String) {
        strategyId = id
        defaults.set(cli, forKey: cachedCLIKey)
    }

    static func selectCustom() {
        strategyId = customId
        defaults.set(customCLI, forKey: cachedCLIKey)
    }

    /// Raw presence of a stored strategy (does not migrate legacy).
    static var hasStoredStrategy: Bool {
        defaults.object(forKey: strategyIdKey) != nil
            || defaults.object(forKey: legacyPresetKey) != nil
    }

    static func byeDPIArgs(
        strategyCLI: String? = nil,
        listenIP: String = "127.0.0.1",
        port: UInt16 = TunnelConstants.defaultPort,
        forLab: Bool = false
    ) -> [String] {
        var args = [
            "ciadpi",
            "-i", listenIP,
            "-p", String(port),
            "-b", String(TunnelConstants.bufSize),
            "-c", String(TunnelConstants.maxConn),
        ]
        if forLab {
            // Lab is IPv4 SOCKS to 127.0.0.1; avoid dual-stack edge cases.
            args.append("-X")
        }
        var strategy = sanitize(shellSplit(strategyCLI ?? activeStrategyCLI))
        // Lab scores each CLI alone — auto group swap (-A) mutates global dp and can SIGSEGV.
        if forLab { strategy = dropAuto(strategy) }
        args.append(contentsOf: strategy)
        return args
    }

    /// Drop `-A` / `--auto` / `-L` (and attached args). Lab does not need runtime failover.
    static func dropAuto(_ args: [String]) -> [String] {
        var out: [String] = []
        var skipNext = false
        for arg in args {
            if skipNext { skipNext = false; continue }
            if arg == "-A" || arg == "--auto" || arg == "-L" || arg == "--auto-mode" {
                skipNext = true
                continue
            }
            if arg.hasPrefix("-A") || arg.hasPrefix("--auto") { continue }
            out.append(arg)
        }
        return out
    }

    static func providerOptions() -> [String: NSObject] {
        [
            TunnelConstants.OptionKey.cmdArgs: byeDPIArgs() as NSObject,
            TunnelConstants.OptionKey.listenIP: "127.0.0.1" as NSObject,
            TunnelConstants.OptionKey.listenPort: NSNumber(value: TunnelConstants.defaultPort),
            TunnelConstants.OptionKey.dns: dnsServer as NSObject,
        ]
    }

    static func shellSplit(_ line: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var inQuotes = false
        var quote: Character = "\""

        for ch in line {
            if inQuotes {
                if ch == quote { inQuotes = false } else { current.append(ch) }
                continue
            }
            switch ch {
            case "\"", "'":
                inQuotes = true
                quote = ch
            case " ", "\t", "\n":
                if !current.isEmpty {
                    tokens.append(current)
                    current = ""
                }
            default:
                current.append(ch)
            }
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }

    /// Drop Linux-only / Darwin-unsupported flags, including combined `-f*` forms.
    static func sanitize(_ args: [String]) -> [String] {
        let banned: Set<String> = [
            "-S", "--md5sig", "-Y", "--drop-sack",
            "-F", "--tfo", "-E", "--transparent", "-D", "--daemon",
        ]
        var out: [String] = []
        var skipNext = false
        for arg in args {
            if skipNext { skipNext = false; continue }
            if arg == "-f" || arg == "--fake" {
                skipNext = true
                continue
            }
            if arg.hasPrefix("-f") || arg.hasPrefix("--fake") { continue }
            if banned.contains(arg) { continue }
            out.append(arg)
        }
        return out
    }

    private static func migrateLegacyPreset() -> String {
        let id: String
        let cli: String
        switch defaults.string(forKey: legacyPresetKey) {
        case "custom":
            id = customId
            cli = defaults.string(forKey: customCLIKey) ?? ""
        case "rf2":
            id = "legacy-rf2"
            cli = rf2CLI
        default:
            id = "legacy-rf1"
            cli = rf1CLI
        }
        strategyId = id
        defaults.set(cli, forKey: cachedCLIKey)
        return id
    }
}

import Foundation

enum StrategyPreset: String, CaseIterable, Identifiable {
    case rf1, rf2, custom

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .rf1: "RU-1"
        case .rf2: "RU-2"
        case .custom: String(localized: "Custom")
        }
    }

    var subtitle: String {
        switch self {
        case .rf1: "disorder/split"
        case .rf2: "oob/auto"
        case .custom: String(localized: "Custom CLI")
        }
    }

    var title: String {
        switch self {
        case .rf1: "RU-1 (disorder/split)"
        case .rf2: "RU-2 (oob/auto)"
        case .custom: String(localized: "Custom CLI")
        }
    }

    var flagEmoji: String {
        switch self {
        case .rf1, .rf2: "🇷🇺"
        case .custom: ""
        }
    }

    var countryCode: String? {
        switch self {
        case .rf1, .rf2: "RU"
        case .custom: nil
        }
    }

    /// Darwin-safe RU presets (no -S / -f / -Y).
    var strategyCLI: String {
        switch self {
        case .rf1:
            "-d1 -d3+s -s6+s -d9+s -s12+s -d15+s -s20+s -d25+s -s30+s -d35+s -r1+s -a1 -As -d1 -d3+s -s6+s -d9+s -s12+s -d15+s -s20+s -d25+s -s30+s -d35+s -a1"
        case .rf2:
            "-o1 -d1 -a1 -At,r,s -s1 -d1 -s5+s -s10+s -s15+s -s20+s -r1+s -a1 -As -s1 -d1 -s5+s -s10+s -s15+s -s20+s -a1"
        case .custom:
            ""
        }
    }
}

enum TunnelConfig {
    private static let presetKey = "strategyPreset"
    private static let customCLIKey = "customCLI"
    private static let dnsKey = "dnsServer"

    private static var defaults: UserDefaults { TunnelConstants.appGroupDefaults }

    static var preset: StrategyPreset {
        get { StrategyPreset(rawValue: defaults.string(forKey: presetKey) ?? "") ?? .rf1 }
        set { defaults.set(newValue.rawValue, forKey: presetKey) }
    }

    static var customCLI: String {
        get { defaults.string(forKey: customCLIKey) ?? "" }
        set { defaults.set(newValue, forKey: customCLIKey) }
    }

    static var dnsServer: String {
        get {
            let value = defaults.string(forKey: dnsKey) ?? ""
            return value.isEmpty ? TunnelConstants.defaultDNS : value
        }
        set { defaults.set(newValue, forKey: dnsKey) }
    }

    static var activeStrategyCLI: String {
        preset == .custom ? customCLI : preset.strategyCLI
    }

    static func byeDPIArgs(listenIP: String = "127.0.0.1") -> [String] {
        var args = [
            "ciadpi",
            "-i", listenIP,
            "-p", String(TunnelConstants.defaultPort),
            "-b", String(TunnelConstants.bufSize),
            "-c", String(TunnelConstants.maxConn),
        ]
        args.append(contentsOf: sanitize(shellSplit(activeStrategyCLI)))
        return args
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

    static func sanitize(_ args: [String]) -> [String] {
        let banned: Set<String> = [
            "-f", "--fake", "-S", "--md5sig", "-Y", "--drop-sack",
            "-F", "--tfo", "-E", "--transparent", "-D", "--daemon",
        ]
        var out: [String] = []
        var skipNext = false
        for arg in args {
            if skipNext { skipNext = false; continue }
            if banned.contains(arg) {
                if arg == "-f" || arg == "--fake" { skipNext = true }
                continue
            }
            out.append(arg)
        }
        return out
    }
}

import CryptoKit
import Foundation

struct StrategyItem: Identifiable, Hashable, Sendable {
    let id: String
    let cli: String
    let shortTitle: String
    let subtitle: String
    let countryCode: String?
    let flagEmoji: String
}

enum StrategyCatalog {
    static var customId: String { TunnelConfig.customId }
    static let defaultSNI = "google.com"

    static var rf1CLI: String { TunnelConfig.rf1CLI }
    static var rf2CLI: String { TunnelConfig.rf2CLI }

    private static let lock = NSLock()
    private static var cached: [StrategyItem]?

    static var all: [StrategyItem] {
        lock.lock()
        defer { lock.unlock() }
        if let cached { return cached }
        let built = build()
        cached = built
        return built
    }

    static func item(id: String) -> StrategyItem? {
        if id == customId { return customLabItem() }
        return all.first { $0.id == id }
    }

    /// Catalog + Custom CLI (when non-empty after sanitize).
    static func labStrategies() -> [StrategyItem] {
        var items = all
        if let custom = customLabItem() {
            items.append(custom)
        }
        return items
    }

    static func customLabItem() -> StrategyItem? {
        let cli = TunnelConfig.sanitize(TunnelConfig.shellSplit(TunnelConfig.customCLI))
            .joined(separator: " ")
        guard !cli.isEmpty else { return nil }
        let clip = cli.count > 24 ? String(cli.prefix(23)) + "…" : cli
        return StrategyItem(
            id: customId,
            cli: cli,
            shortTitle: String(localized: "Custom"),
            subtitle: clip,
            countryCode: nil,
            flagEmoji: ""
        )
    }

    static func stableId(forSanitizedCLI cli: String) -> String {
        let digest = SHA256.hash(data: Data(cli.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    static func parseStrategies(
        _ text: String,
        sni: String = defaultSNI
    ) -> [StrategyItem] {
        let replaced = text.replacingOccurrences(of: "{sni}", with: "\"\(sni)\"")
        var seen = Set<String>()
        var items: [StrategyItem] = []
        for line in replaced.split(whereSeparator: \.isNewline) {
            let raw = line.trimmingCharacters(in: .whitespaces)
            guard !raw.isEmpty else { continue }
            let cli = TunnelConfig.sanitize(TunnelConfig.shellSplit(raw)).joined(separator: " ")
            guard !cli.isEmpty, !seen.contains(cli) else { continue }
            seen.insert(cli)
            items.append(makeItem(cli: cli))
        }
        return items
    }

    /// All bundled `proxytest_*.sites` (unique hosts) plus ya.ru / vk.ru.
    static func loadSites(bundle: Bundle = .main) -> [String] {
        var hosts: [String] = []
        var seen = Set<String>()
        for url in siteFileURLs(bundle: bundle) {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            for line in text.split(whereSeparator: \.isNewline) {
                let host = line.trimmingCharacters(in: .whitespaces)
                guard !host.isEmpty, !seen.contains(host) else { continue }
                seen.insert(host)
                hosts.append(host)
            }
        }
        for extra in ["ya.ru", "vk.ru"] where !seen.contains(extra) {
            seen.insert(extra)
            hosts.append(extra)
        }
        return hosts
    }

    static func sortedForPicker(
        scores: StrategyScoreStore.Snapshot?,
        limit: Int? = nil
    ) -> [StrategyItem] {
        let usable = (scores?.incomplete == false) ? scores : nil
        let sorted = all.sorted { a, b in
            let sa = usable?.scores[a.id]?.passed
            let sb = usable?.scores[b.id]?.passed
            switch (sa, sb) {
            case let (x?, y?) where x != y:
                return x > y
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            default:
                return a.shortTitle.localizedCaseInsensitiveCompare(b.shortTitle) == .orderedAscending
            }
        }
        guard let limit, limit > 0 else { return sorted }
        return Array(sorted.prefix(limit))
    }

    private static func siteFileURLs(bundle: Bundle) -> [URL] {
        if let dir = bundle.url(forResource: "ProxyTest", withExtension: nil),
           let files = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil
           )
        {
            return files
                .filter { $0.pathExtension == "sites" && $0.lastPathComponent.hasPrefix("proxytest_") }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
        }
        // Fallback: known list ids if folder lookup fails.
        let ids = [
            "cloudflare", "discord", "general", "googlevideo",
            "social", "telegram", "youtube", "türkiye",
        ]
        return ids.compactMap {
            bundle.url(forResource: "proxytest_\($0)", withExtension: "sites")
                ?? bundle.url(forResource: "proxytest_\($0)", withExtension: "sites", subdirectory: "ProxyTest")
        }
    }

    private static func build() -> [StrategyItem] {
        let url = Bundle.main.url(forResource: "proxytest_strategies", withExtension: "list")
            ?? Bundle.main.url(forResource: "proxytest_strategies", withExtension: "list", subdirectory: "ProxyTest")
        let text = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        var parsed = parseStrategies(text)
        for cli in [rf1CLI, rf2CLI].reversed() {
            if !parsed.contains(where: { $0.cli == cli }) {
                parsed.insert(makeItem(cli: cli), at: 0)
            }
        }
        return parsed.isEmpty ? [makeItem(cli: rf1CLI), makeItem(cli: rf2CLI)] : parsed
    }

    private static func makeItem(cli: String) -> StrategyItem {
        let id = stableId(forSanitizedCLI: cli)
        if cli == rf1CLI {
            return StrategyItem(
                id: id, cli: cli, shortTitle: "RU-1", subtitle: "disorder/split",
                countryCode: "RU", flagEmoji: "🇷🇺"
            )
        }
        if cli == rf2CLI {
            return StrategyItem(
                id: id, cli: cli, shortTitle: "RU-2", subtitle: "oob/auto",
                countryCode: "RU", flagEmoji: "🇷🇺"
            )
        }
        let clip = cli.count > 24 ? String(cli.prefix(23)) + "…" : cli
        return StrategyItem(
            id: id, cli: cli, shortTitle: "#\(String(id.prefix(6)))", subtitle: clip,
            countryCode: nil, flagEmoji: ""
        )
    }
}

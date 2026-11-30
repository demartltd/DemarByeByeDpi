import Foundation

enum StrategyScoreStore {
    static let schemaVersion = 1
    private static let key = "strategyLabScores.v1"

    struct SiteResult: Codable, Hashable, Sendable {
        var host: String
        var passed: Bool
    }

    struct Score: Codable, Hashable, Sendable {
        var passed: Int
        var total: Int
        var sites: [SiteResult]

        var label: String { "\(passed)/\(total)" }
    }

    struct Snapshot: Codable, Hashable, Sendable {
        var version: Int
        var incomplete: Bool
        var scores: [String: Score]
    }

    private static var defaults: UserDefaults { TunnelConstants.appGroupDefaults }

    static func load() -> Snapshot? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }

    static func save(_ snapshot: Snapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
    }

    static func clear() {
        defaults.removeObject(forKey: key)
    }

    static func score(for id: String) -> Score? {
        let snap = load()
        guard snap?.incomplete == false else { return nil }
        return snap?.scores[id]
    }
}

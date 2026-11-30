import Foundation

enum SocksSiteCheck {
    private static let sessionLock = NSLock()
    private static var cachedSession: URLSession?
    private static var cachedKey = ""

    /// HTTPS GET via SOCKS5. Any HTTP response counts as pass (lab ranking).
    static func check(
        host: String,
        proxyHost: String,
        proxyPort: Int,
        timeout: TimeInterval
    ) async -> Bool {
        if Task.isCancelled { return false }
        let urlString = host.hasPrefix("http://") || host.hasPrefix("https://")
            ? host
            : "https://\(host)/"
        guard let url = URL(string: urlString) else { return false }

        let session = sharedSession(proxyHost: proxyHost, proxyPort: proxyPort, timeout: timeout)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout
        request.setValue("close", forHTTPHeaderField: "Connection")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        do {
            let (_, response) = try await session.data(for: request)
            return response is HTTPURLResponse
        } catch {
            return false
        }
    }

    static func checkAll(
        sites: [String],
        proxyHost: String,
        proxyPort: Int,
        timeout: TimeInterval,
        parallel: Int,
        onResult: (@MainActor (String, Bool) async -> Void)? = nil
    ) async -> [StrategyScoreStore.SiteResult] {
        let limit = max(1, parallel)
        return await withTaskGroup(of: (Int, String, Bool).self, returning: [StrategyScoreStore.SiteResult].self) { group in
            var iterator = sites.enumerated().makeIterator()
            var inFlight = 0
            var results = Array(
                repeating: StrategyScoreStore.SiteResult(host: "", passed: false),
                count: sites.count
            )

            func spawnMore() {
                while inFlight < limit, let (index, host) = iterator.next() {
                    if Task.isCancelled { return }
                    inFlight += 1
                    group.addTask {
                        let ok = await check(
                            host: host,
                            proxyHost: proxyHost,
                            proxyPort: proxyPort,
                            timeout: timeout
                        )
                        return (index, host, ok)
                    }
                }
            }

            spawnMore()
            for await (index, host, ok) in group {
                inFlight -= 1
                results[index] = .init(host: host, passed: ok)
                if let onResult {
                    await onResult(host, ok)
                }
                if Task.isCancelled {
                    group.cancelAll()
                    break
                }
                spawnMore()
            }
            return results
        }
    }

    static func invalidateSharedSession() {
        sessionLock.lock()
        defer { sessionLock.unlock() }
        cachedSession?.invalidateAndCancel()
        cachedSession = nil
        cachedKey = ""
    }

    private static func sharedSession(proxyHost: String, proxyPort: Int, timeout: TimeInterval) -> URLSession {
        let key = "\(proxyHost):\(proxyPort):\(Int(timeout))"
        sessionLock.lock()
        defer { sessionLock.unlock() }
        if key == cachedKey, let cachedSession { return cachedSession }

        cachedSession?.invalidateAndCancel()
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = timeout
        cfg.timeoutIntervalForResource = timeout
        cfg.waitsForConnectivity = false
        cfg.connectionProxyDictionary = [
            "SOCKSEnable": NSNumber(value: 1),
            "SOCKSProxy": proxyHost,
            "SOCKSPort": NSNumber(value: proxyPort),
            "SOCKSVersion": "5",
        ]
        let session = URLSession(configuration: cfg)
        cachedSession = session
        cachedKey = key
        return session
    }
}

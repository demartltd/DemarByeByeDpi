import Foundation
import ByeDPIKit
import Network

@MainActor
@Observable
final class StrategyLabRunner {
    private(set) var isRunning = false
    private(set) var statusLine = ""
    private(set) var currentIndex = 0
    private(set) var totalStrategies = 0
    private(set) var checksDone = 0
    private(set) var checksPassed = 0
    private(set) var checksTotal = 0
    private(set) var liveScores: [String: StrategyScoreStore.Score] = [:]
    /// Bumped when scores are persisted so Home / Settings reload.
    private(set) var scoresEpoch = 0

    private var task: Task<Void, Never>?
    private var lastLiveActivityUpdate = -100
    private var stopping = false

    func start(tunnel: TunnelService) {
        guard !isRunning else { return }
        // Set before spawning Task — otherwise a second tap starts another ByeDPI thread.
        isRunning = true
        stopping = false
        statusLine = ""
        task?.cancel()
        task = Task { await run(tunnel: tunnel) }
    }

    func cancel() {
        guard isRunning || task != nil else {
            LabLiveActivity.end()
            return
        }
        stopping = true
        task?.cancel()
        // Tear down immediately so Stop cannot hang / crash on in-flight SOCKS + DI updates.
        SocksSiteCheck.invalidateSharedSession()
        ByeDPI.forceStop()
        LabLiveActivity.end()
        LabBackgroundKeepAlive.end()
    }

    private func run(tunnel: TunnelService) async {
        liveScores = [:]
        checksDone = 0
        checksPassed = 0
        checksTotal = 0
        lastLiveActivityUpdate = -100
        stopping = false
        LabBackgroundKeepAlive.begin()

        var scores: [String: StrategyScoreStore.Score] = [:]
        var completedAll = true

        defer {
            let cancelled = stopping || Task.isCancelled || !completedAll
            persistScores(scores, cancelled: cancelled)
            statusLine = cancelled
                ? String(localized: "Check cancelled")
                : (statusLine.isEmpty ? String(localized: "Check finished") : statusLine)
            SocksSiteCheck.invalidateSharedSession()
            ByeDPI.forceStop()
            LabBackgroundKeepAlive.end()
            LabLiveActivity.end()
            task = nil
            stopping = false
            isRunning = false
        }

        let strategies = StrategyCatalog.labStrategies()
        let sites = StrategyCatalog.loadSites()
        totalStrategies = strategies.count
        currentIndex = 0
        checksTotal = max(1, strategies.count * sites.count)
        LabLiveActivity.start(checksTotal: checksTotal, strategyTotal: totalStrategies)
        pushLiveActivity(force: true)

        guard !sites.isEmpty, !strategies.isEmpty else {
            statusLine = String(localized: "No strategies or sites to test")
            completedAll = false
            return
        }

        statusLine = String(localized: "Turning VPN off…")
        await ensureVpnOff(tunnel)
        if Task.isCancelled || stopping {
            completedAll = false
            return
        }

        let port = Int(TunnelConstants.labPort)

        for (offset, item) in strategies.enumerated() {
            if Task.isCancelled || stopping {
                completedAll = false
                break
            }
            currentIndex = offset + 1
            refreshStatus()
            pushLiveActivity(force: true)

            SocksSiteCheck.invalidateSharedSession()
            ByeDPI.forceStop()
            if Task.isCancelled || stopping {
                completedAll = false
                break
            }

            let args = TunnelConfig.byeDPIArgs(
                strategyCLI: item.cli,
                listenIP: "127.0.0.1",
                port: TunnelConstants.labPort,
                forLab: true
            )
            if let err = await ByeDPI.start(args: args) {
                let failed = zeroScore(sites: sites)
                scores[item.id] = failed
                setLiveScore(id: item.id, score: failed)
                checksDone += sites.count
                refreshStatus()
                pushLiveActivity(force: true)
                _ = err
                continue
            }

            let ready = await waitForPort(host: "127.0.0.1", port: UInt16(port), attempts: 20)
            if !ready {
                let failed = zeroScore(sites: sites)
                scores[item.id] = failed
                setLiveScore(id: item.id, score: failed)
                checksDone += sites.count
                ByeDPI.forceStop()
                refreshStatus()
                pushLiveActivity(force: true)
                continue
            }

            var partialSites: [StrategyScoreStore.SiteResult] = []
            let siteResults = await SocksSiteCheck.checkAll(
                sites: sites,
                proxyHost: "127.0.0.1",
                proxyPort: port,
                timeout: TunnelConstants.labSiteTimeout,
                parallel: TunnelConstants.labParallelSites
            ) { [weak self] host, ok in
                // Progress only — per-site liveScores rebuilds crash Settings/Lab UI.
                guard let self, !self.stopping else { return }
                self.checksDone += 1
                if ok { self.checksPassed += 1 }
                partialSites.append(.init(host: host, passed: ok))
                self.refreshStatus()
                self.pushLiveActivity(force: false)
            }

            if Task.isCancelled || stopping {
                // Keep partial score for this strategy if any.
                if !partialSites.isEmpty {
                    let passed = partialSites.filter(\.passed).count
                    let score = StrategyScoreStore.Score(
                        passed: passed,
                        total: sites.count,
                        sites: padSites(partialSites, all: sites)
                    )
                    scores[item.id] = score
                    setLiveScore(id: item.id, score: score)
                }
                completedAll = false
                break
            }

            let passed = siteResults.filter(\.passed).count
            let score = StrategyScoreStore.Score(
                passed: passed,
                total: siteResults.count,
                sites: siteResults
            )
            scores[item.id] = score
            setLiveScore(id: item.id, score: score)
            ByeDPI.forceStop()
            try? await Task.sleep(for: .milliseconds(100))
        }

        if Task.isCancelled || stopping { completedAll = false }
        if completedAll {
            statusLine = String(localized: "Check finished")
        }
    }

    private func setLiveScore(id: String, score: StrategyScoreStore.Score) {
        var next = liveScores
        next[id] = score
        liveScores = next
    }

    private func padSites(
        _ partial: [StrategyScoreStore.SiteResult],
        all: [String]
    ) -> [StrategyScoreStore.SiteResult] {
        var map = Dictionary(uniqueKeysWithValues: partial.map { ($0.host, $0) })
        return all.map { host in
            map[host] ?? .init(host: host, passed: false)
        }
    }

    private func persistScores(_ scores: [String: StrategyScoreStore.Score], cancelled: Bool) {
        guard !scores.isEmpty else {
            scoresEpoch += 1
            return
        }
        var merged = StrategyScoreStore.load()?.scores ?? [:]
        for (id, score) in scores {
            merged[id] = score
        }
        StrategyScoreStore.save(
            .init(
                version: StrategyScoreStore.schemaVersion,
                incomplete: false,
                scores: merged
            )
        )
        scoresEpoch += 1
        _ = cancelled
    }

    private func zeroScore(sites: [String]) -> StrategyScoreStore.Score {
        .init(
            passed: 0,
            total: sites.count,
            sites: sites.map { .init(host: $0, passed: false) }
        )
    }

    private func refreshStatus() {
        statusLine = String(
            format: String(localized: "Check %d/%d · success %d"),
            currentIndex,
            totalStrategies,
            checksPassed
        )
    }

    private func pushLiveActivity(force: Bool) {
        guard !stopping else { return }
        let shouldPush = force
            || checksDone == checksTotal
            || checksDone - lastLiveActivityUpdate >= 5
        guard shouldPush else { return }
        lastLiveActivityUpdate = checksDone
        LabLiveActivity.scheduleUpdate(
            checksDone: checksDone,
            checksPassed: checksPassed,
            checksTotal: checksTotal,
            strategyIndex: currentIndex,
            strategyTotal: totalStrategies
        )
    }

    private func ensureVpnOff(_ tunnel: TunnelService) async {
        if tunnel.isConnected || tunnel.status == .connecting {
            try? await tunnel.stop()
        }
        for _ in 0..<40 {
            if Task.isCancelled || stopping { return }
            let s = tunnel.status
            if s == .disconnected || s == .invalid { return }
            try? await Task.sleep(for: .milliseconds(150))
        }
    }

    private func waitForPort(host: String, port: UInt16, attempts: Int) async -> Bool {
        for _ in 0..<attempts {
            if Task.isCancelled || stopping { return false }
            if await tcpOpen(host: host, port: port) { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return false
    }

    private func tcpOpen(host: String, port: UInt16) async -> Bool {
        await withCheckedContinuation { cont in
            let lock = NSLock()
            var resumed = false
            func finish(_ ok: Bool) {
                lock.lock()
                defer { lock.unlock() }
                guard !resumed else { return }
                resumed = true
                cont.resume(returning: ok)
            }
            let conn = NWConnection(
                host: NWEndpoint.Host(host),
                port: NWEndpoint.Port(rawValue: port)!,
                using: .tcp
            )
            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    conn.cancel()
                    finish(true)
                case .failed, .cancelled:
                    finish(false)
                default:
                    break
                }
            }
            conn.start(queue: .global(qos: .utility))
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.4) {
                conn.cancel()
                finish(false)
            }
        }
    }
}

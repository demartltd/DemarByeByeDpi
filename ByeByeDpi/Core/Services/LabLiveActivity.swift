import ActivityKit
import Foundation

enum LabLiveActivity {
    private static var activity: Activity<StrategyLabAttributes>?
    private static var updateTask: Task<Void, Never>?

    static func start(checksTotal: Int, strategyTotal: Int) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        updateTask?.cancel()
        updateTask = nil
        // Drop local handle; end leftovers without awaiting (Stop / crash recovery).
        let leftovers = Activity<StrategyLabAttributes>.activities
        activity = nil
        for existing in leftovers {
            Task { await existing.end(nil, dismissalPolicy: .immediate) }
        }
        let attrs = StrategyLabAttributes(title: String(localized: "Strategy check"))
        let state = StrategyLabAttributes.ContentState(
            checksDone: 0,
            checksPassed: 0,
            checksTotal: max(1, checksTotal),
            strategyIndex: 0,
            strategyTotal: max(1, strategyTotal)
        )
        do {
            activity = try Activity.request(
                attributes: attrs,
                content: .init(state: state, staleDate: Date().addingTimeInterval(180)),
                pushType: nil
            )
        } catch {
            activity = nil
        }
    }

    /// Non-blocking update — safe to call from hot lab paths / cancel.
    static func scheduleUpdate(
        checksDone: Int,
        checksPassed: Int,
        checksTotal: Int,
        strategyIndex: Int,
        strategyTotal: Int
    ) {
        updateTask?.cancel()
        updateTask = Task {
            await update(
                checksDone: checksDone,
                checksPassed: checksPassed,
                checksTotal: checksTotal,
                strategyIndex: strategyIndex,
                strategyTotal: strategyTotal
            )
        }
    }

    static func update(
        checksDone: Int,
        checksPassed: Int,
        checksTotal: Int,
        strategyIndex: Int,
        strategyTotal: Int
    ) async {
        guard !Task.isCancelled else { return }
        guard let activity = activity ?? Activity<StrategyLabAttributes>.activities.first else { return }
        self.activity = activity
        let state = StrategyLabAttributes.ContentState(
            checksDone: checksDone,
            checksPassed: checksPassed,
            checksTotal: max(1, checksTotal),
            strategyIndex: strategyIndex,
            strategyTotal: max(1, strategyTotal)
        )
        do {
            await activity.update(
                .init(state: state, staleDate: Date().addingTimeInterval(180))
            )
        } catch {
            // Activity may already be ended after Stop / crash recovery.
        }
    }

    static func end() {
        updateTask?.cancel()
        updateTask = nil
        Task { await endAll() }
    }

    static func endAll() async {
        updateTask?.cancel()
        updateTask = nil
        activity = nil
        let activities = Activity<StrategyLabAttributes>.activities
        for existing in activities {
            await existing.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// Compact: 100 → 0.1, 2210 → 2.2, 7000 → 7 (locale decimal).
    static func compactPair(done: Int, total: Int) -> String {
        "\(compact(done))/\(compact(total))"
    }

    static func compact(_ n: Int) -> String {
        guard n >= 100 else { return "\(n)" }
        let value = Double(n) / 1000.0
        let fmt = NumberFormatter()
        fmt.locale = .current
        fmt.minimumFractionDigits = 0
        fmt.maximumFractionDigits = 1
        return fmt.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
    }
}

import ActivityKit
import SwiftUI
import WidgetKit

struct StrategyLabLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StrategyLabAttributes.self) { context in
            lockScreen(context)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("Check")
                        .font(.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(compactPair(context.state))
                        .font(.headline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(
                            value: Double(context.state.checksDone),
                            total: Double(max(1, context.state.checksTotal))
                        )
                        Text("OK \(context.state.checksPassed) · \(context.state.strategyIndex)/\(context.state.strategyTotal)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: "checklist")
            } compactTrailing: {
                Text(compactPair(context.state))
                    .font(.caption2.monospacedDigit())
                    .minimumScaleFactor(0.6)
            } minimal: {
                Text(compact(context.state.checksDone))
                    .font(.caption2.monospacedDigit())
            }
        }
    }

    @ViewBuilder
    private func lockScreen(_ context: ActivityViewContext<StrategyLabAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(context.attributes.title)
                    .font(.headline)
                Spacer()
                Text(compactPair(context.state))
                    .font(.headline.monospacedDigit())
            }
            ProgressView(
                value: Double(context.state.checksDone),
                total: Double(max(1, context.state.checksTotal))
            )
            Text("OK \(context.state.checksPassed) · strategy \(context.state.strategyIndex)/\(context.state.strategyTotal)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
    }

    private func compactPair(_ state: StrategyLabAttributes.ContentState) -> String {
        "\(compact(state.checksDone))/\(compact(state.checksTotal))"
    }

    private func compact(_ n: Int) -> String {
        guard n >= 100 else { return "\(n)" }
        let value = Double(n) / 1000.0
        let fmt = NumberFormatter()
        fmt.locale = .current
        fmt.minimumFractionDigits = 0
        fmt.maximumFractionDigits = 1
        return fmt.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
    }
}

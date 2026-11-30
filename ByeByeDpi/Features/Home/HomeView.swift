import SwiftUI

struct HomeView: View {
    @Bindable var appState: AppState
    let isActive: Bool

    @State private var strategyId = TunnelConfig.strategyId
    @State private var showStrategyPicker = false
    @State private var scores = StrategyScoreStore.load()
    /// Freeze scores while the sheet is open so lab/home re-renders cannot rebuild sheet content.
    @State private var pickerScores: StrategyScoreStore.Snapshot?

    var body: some View {
        Group {
            if isActive {
                activeContent
            } else {
                Color.clear
            }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
        .task(id: isActive) {
            guard isActive else { return }
            strategyId = TunnelConfig.strategyId
            scores = StrategyScoreStore.load()
            await appState.runHomeThroughputSampling()
        }
        .onChange(of: appState.lab.scoresEpoch) { _, _ in
            scores = StrategyScoreStore.load()
        }
        .onChange(of: appState.lab.isRunning) { _, running in
            if !running { scores = StrategyScoreStore.load() }
        }
        .onChange(of: showStrategyPicker) { _, open in
            if open { pickerScores = scores }
        }
        .strategyPicker(
            isPresented: $showStrategyPicker,
            currentId: strategyId,
            scores: pickerScores ?? scores
        ) { id, cli in
            if id == TunnelConfig.customId {
                TunnelConfig.selectCustom()
            } else if let cli {
                TunnelConfig.selectStrategy(id: id, cli: cli)
            }
            strategyId = TunnelConfig.strategyId
        }
    }

    private var activeContent: some View {
        let speedLine =
            "↓ \(ThroughputFormatter.kilobytesPerSecond(appState.downloadBps)) "
            + "↑ \(ThroughputFormatter.kilobytesPerSecond(appState.uploadBps))"

        return VStack(spacing: 0) {
            Text("Demar ByeDpi")
                .font(.byeByeTitleLarge)
                .foregroundStyle(Color.byeByeOnSurface)
                .frame(maxWidth: .infinity)

            HomeWeightedCenter {
                VStack(spacing: 0) {
                    MainToggleButton(
                        status: appState.tunnelStatus,
                        onTap: {
                            Task { await appState.toggleTunnel() }
                        }
                    )
                    Spacer().frame(height: 20)
                    StrategyLabel(
                        strategyId: strategyId,
                        score: scores.flatMap { $0.incomplete ? nil : $0.scores[strategyId] }
                    ) { showStrategyPicker = true }
                        .fixedSize()
                        .frame(maxWidth: .infinity)
                    Spacer().frame(height: 6)
                    Text(speedLine)
                        .font(.byeByeBodyMedium)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        .monospacedDigit()

                    if let error = appState.lastError {
                        Text(error)
                            .font(.byeByeBodySmall)
                            .foregroundStyle(Color.byeByeError)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .padding(.top, 8)
                    }
                }
            }
        }
        .padding(16)
    }
}

private struct StrategyLabel: View {
    let strategyId: String
    let score: StrategyScoreStore.Score?
    let onTap: () -> Void

    var body: some View {
        let item = StrategyCatalog.item(id: strategyId)
        let title = TunnelConfig.isCustom
            ? String(localized: "Custom")
            : (item?.shortTitle ?? "#\(String(strategyId.prefix(6)))")
        let subtitle = TunnelConfig.isCustom
            ? String(localized: "Custom CLI")
            : clipped(item?.subtitle ?? "", limit: 22)

        return Button(action: onTap) {
            HStack(spacing: 0) {
                CountryFlagView(code: item?.countryCode, emoji: item?.flagEmoji ?? "")
                Spacer().frame(width: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.byeByeTitleMedium)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.byeByeOnSurface)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        .lineLimit(1)
                }
                if let score {
                    Spacer().frame(width: 10)
                    Text(score.label)
                        .font(.byeByeBodySmall.monospacedDigit())
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .fixedSize(horizontal: true, vertical: false)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func clipped(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }
        return String(text.prefix(limit - 1)) + "…"
    }
}

/// Vertical bias 1.25 : 1 (parity Demar VPN).
private struct HomeWeightedCenter: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let child = subviews.first else { return }
        let size = child.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
        let top = max(0, bounds.height - size.height) * (1.25 / 2.25)
        let x = bounds.minX + (bounds.width - size.width) / 2
        child.place(at: CGPoint(x: x, y: bounds.minY + top), proposal: ProposedViewSize(size))
    }
}

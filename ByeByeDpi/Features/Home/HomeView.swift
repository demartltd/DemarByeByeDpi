import SwiftUI

struct HomeView: View {
    @Bindable var appState: AppState
    let isActive: Bool

    @State private var preset = TunnelConfig.preset
    @State private var showStrategyPicker = false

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
            preset = TunnelConfig.preset
            await appState.runHomeThroughputSampling()
        }
        .strategyPicker(isPresented: $showStrategyPicker, current: preset) { next in
            TunnelConfig.preset = next
            preset = next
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
                    StrategyLabel(preset: preset) { showStrategyPicker = true }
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
    let preset: StrategyPreset
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 0) {
                CountryFlagView(code: preset.countryCode, emoji: preset.flagEmoji)
                Spacer().frame(width: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.shortTitle)
                        .font(.byeByeTitleMedium)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.byeByeOnSurface)
                        .lineLimit(1)
                    Text(preset.subtitle)
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .fixedSize(horizontal: true, vertical: false)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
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

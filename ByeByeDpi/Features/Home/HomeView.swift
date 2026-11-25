import SwiftUI

struct HomeView: View {
    @Bindable var appState: AppState
    let isActive: Bool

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
            await appState.runHomeThroughputSampling()
        }
    }

    private var activeContent: some View {
        let speedLine =
            "↓ \(ThroughputFormatter.kilobytesPerSecond(appState.downloadBps)) "
            + "↑ \(ThroughputFormatter.kilobytesPerSecond(appState.uploadBps))"

        return VStack(spacing: 0) {
            Text("ByeByeDpi")
                .font(.byeByeTitleLarge)
                .foregroundStyle(Color.byeByeOnSurface)
                .frame(maxWidth: .infinity)

            HomeWeightedCenter {
                VStack(spacing: 12) {
                    MainToggleButton(
                        isOn: appState.isConnected,
                        onTap: appState.isBusy ? nil : {
                            Task { await appState.toggleTunnel() }
                        }
                    )

                    if appState.isConnected {
                        Text(speedLine)
                            .font(.byeByeBodyMedium)
                            .foregroundStyle(Color.byeByeOnSurfaceVariant)
                            .monospacedDigit()
                    }

                    if let error = appState.lastError {
                        Text(error)
                            .font(.byeByeBodySmall)
                            .foregroundStyle(Color.byeByeError)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                }
            }
        }
        .padding(16)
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

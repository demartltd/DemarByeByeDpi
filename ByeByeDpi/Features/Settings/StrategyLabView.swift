import SwiftUI

struct StrategyLabView: View {
    @Bindable var appState: AppState
    @State private var scores = StrategyScoreStore.load()
    @State private var expandedId: String?
    @State private var rows: [Row] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                StrategyLabControls(
                    lab: appState.lab,
                    onStart: { appState.lab.start(tunnel: appState.tunnel) }
                )

                if !rows.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "Results"))
                            .font(.byeByeBodySmall)
                            .foregroundStyle(Color.byeByeOnSurfaceVariant)

                        ForEach(rows) { row in
                            resultRow(row)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(cardBackground)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 20)
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
        .navigationTitle(String(localized: "Strategy check"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { reloadRows() }
        .onChange(of: appState.lab.scoresEpoch) { _, _ in
            scores = StrategyScoreStore.load()
            reloadRows()
        }
        .onChange(of: appState.lab.liveScores) { _, _ in
            reloadRows()
        }
        .onChange(of: appState.lab.isRunning) { _, running in
            if !running {
                scores = StrategyScoreStore.load()
                reloadRows()
            }
        }
    }

    private func resultRow(_ row: Row) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                expandedId = expandedId == row.id ? nil : row.id
            } label: {
                HStack(spacing: 12) {
                    Text(row.title)
                        .font(.byeByeTitleMedium)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.byeByeOnSurface)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(row.scoreLabel)
                        .font(.byeByeBodySmall.monospacedDigit())
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    Image(systemName: expandedId == row.id ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                }
            }
            .buttonStyle(.plain)

            if expandedId == row.id {
                ForEach(row.sites, id: \.host) { site in
                    HStack {
                        Text(site.host)
                            .font(.byeByeBodySmall)
                            .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        Spacer()
                        Image(systemName: site.passed ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundStyle(site.passed ? Color.byeByePrimary : Color.byeByeError)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
        )
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
    }

    private struct Row: Identifiable, Equatable {
        let id: String
        let title: String
        let scoreLabel: String
        let sites: [StrategyScoreStore.SiteResult]
    }

    private func reloadRows() {
        let live = appState.lab.liveScores
        let snap = scores
        var next: [Row] = StrategyCatalog.sortedForPicker(scores: snap).compactMap { item in
            let score = live[item.id] ?? snap?.scores[item.id]
            guard let score else { return nil }
            return Row(id: item.id, title: item.shortTitle, scoreLabel: score.label, sites: score.sites)
        }
        if let custom = StrategyCatalog.customLabItem(),
           let score = live[custom.id] ?? snap?.scores[custom.id]
        {
            next.append(
                Row(id: custom.id, title: custom.shortTitle, scoreLabel: score.label, sites: score.sites)
            )
        }
        rows = next
    }
}

/// Isolated so per-check progress does not rebuild the results list.
private struct StrategyLabControls: View {
    @Bindable var lab: StrategyLabRunner
    let onStart: () -> Void
    @State private var showVpnWarning = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "This may take several minutes."))
                .font(.byeByeBodySmall)
                .fontWeight(.semibold)
                .foregroundStyle(Color.red)
                .frame(maxWidth: .infinity, alignment: .leading)

            if lab.isRunning {
                Button {
                    lab.cancel()
                } label: {
                    Text(String(localized: "Stop check"))
                        .font(.byeByeTitleMedium)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)

                // Prep only — progress counters below already show success / done / total.
                if lab.checksTotal == 0, !lab.statusLine.isEmpty {
                    Text(lab.statusLine)
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                }

                ProgressView(
                    value: Double(lab.checksDone),
                    total: max(1, Double(lab.checksTotal))
                )
                .tint(Color.byeByePrimary)

                HStack {
                    Text(String(localized: "successful / completed / total"))
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    Spacer()
                    Text(Self.countTriplet(lab.checksPassed, lab.checksDone, lab.checksTotal))
                        .font(.byeByeBodySmall.monospacedDigit())
                        .foregroundStyle(Color.byeByeOnSurface)
                }
            } else {
                Button { showVpnWarning = true } label: {
                    Text(String(localized: "Run strategy check"))
                        .font(.byeByeTitleMedium)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.byeByeOnSurface)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            Color.byeByeSurfaceContainerHighest,
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                }
                .buttonStyle(.plain)

                if !lab.statusLine.isEmpty {
                    Text(lab.statusLine)
                        .font(.byeByeBodySmall)
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
        )
        .alert(
            String(localized: "Before you start"),
            isPresented: $showVpnWarning
        ) {
            Button(String(localized: "OK")) { onStart() }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "For correct results, disable all third-party VPNs, proxies, and similar tools."))
        }
    }

    /// `1,234 / 5,678 / 9,012` — comma grouping, spaces around `/`.
    private static func countTriplet(_ a: Int, _ b: Int, _ c: Int) -> String {
        "\(formatCount(a)) / \(formatCount(b)) / \(formatCount(c))"
    }

    private static func formatCount(_ n: Int) -> String {
        countFormatter.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    private static let countFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.usesGroupingSeparator = true
        f.maximumFractionDigits = 0
        return f
    }()
}

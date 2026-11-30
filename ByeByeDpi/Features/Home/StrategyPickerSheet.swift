import SwiftUI

struct StrategyPickerSheet: View {
    let currentId: String
    let scores: StrategyScoreStore.Snapshot?
    let onSelect: (String, String?) -> Void

    private var rows: [StrategyItem] {
        // Snapshot once — avoid re-sorting on every parent re-render mid-lab.
        StrategyCatalog.sortedForPicker(scores: scores, limit: 5)
    }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(rows) { item in
                row(
                    id: item.id,
                    title: item.shortTitle,
                    score: scoreLabel(item),
                    countryCode: item.countryCode,
                    flagEmoji: item.flagEmoji
                ) {
                    onSelect(item.id, item.cli)
                }
            }
            row(
                id: TunnelConfig.customId,
                title: String(localized: "Custom"),
                score: customScoreLabel,
                countryCode: nil,
                flagEmoji: ""
            ) {
                onSelect(TunnelConfig.customId, nil)
            }
        }
        .byeByeSheetChrome(horizontalPadding: 16, bottomPadding: 8)
    }

    private var customScoreLabel: String? {
        guard scores?.incomplete == false, let s = scores?.scores[TunnelConfig.customId] else { return nil }
        return s.label
    }

    private func scoreLabel(_ item: StrategyItem) -> String? {
        guard scores?.incomplete == false, let s = scores?.scores[item.id] else { return nil }
        return s.label
    }

    private func row(
        id: String,
        title: String,
        score: String?,
        countryCode: String?,
        flagEmoji: String,
        action: @escaping () -> Void
    ) -> some View {
        let selected = id == currentId
        return Button(action: action) {
            HStack(spacing: 12) {
                CountryFlagView(code: countryCode, emoji: flagEmoji)
                Text(title)
                    .font(.byeByeTitleMedium)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.byeByeOnSurface)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if let score {
                    Text(score)
                        .font(.byeByeBodySmall.monospacedDigit())
                        .foregroundStyle(Color.byeByeOnSurfaceVariant)
                }
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.byeByePrimary)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        selected ? Color.byeByePrimary.opacity(0.45) : Color.byeByeOutline.opacity(0.20),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

extension View {
    func strategyPicker(
        isPresented: Binding<Bool>,
        currentId: String,
        scores: StrategyScoreStore.Snapshot?,
        onSelect: @escaping (String, String?) -> Void
    ) -> some View {
        byeByeBottomSheet(isPresented: isPresented) {
            StrategyPickerSheet(currentId: currentId, scores: scores) { id, cli in
                isPresented.wrappedValue = false
                onSelect(id, cli)
            }
        }
    }
}

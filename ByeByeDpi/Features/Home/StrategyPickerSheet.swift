import SwiftUI

struct StrategyPickerSheet: View {
    let current: StrategyPreset
    let onSelect: (StrategyPreset) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(StrategyPreset.allCases) { preset in
                Button {
                    onSelect(preset)
                } label: {
                    HStack(spacing: 12) {
                        CountryFlagView(code: preset.countryCode, emoji: preset.flagEmoji)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.shortTitle)
                                .font(.byeByeTitleMedium)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.byeByeOnSurface)
                            Text(preset.subtitle)
                                .font(.byeByeBodySmall)
                                .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        }
                        Spacer(minLength: 0)
                        if preset == current {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.byeByePrimary)
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(
                                preset == current
                                    ? Color.byeByePrimary.opacity(0.45)
                                    : Color.byeByeOutline.opacity(0.20),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .byeByeSheetChrome(horizontalPadding: 16, bottomPadding: 8)
    }
}

extension View {
    func strategyPicker(
        isPresented: Binding<Bool>,
        current: StrategyPreset,
        onSelect: @escaping (StrategyPreset) -> Void
    ) -> some View {
        byeByeBottomSheet(isPresented: isPresented) {
            StrategyPickerSheet(current: current) { preset in
                isPresented.wrappedValue = false
                onSelect(preset)
            }
        }
    }
}

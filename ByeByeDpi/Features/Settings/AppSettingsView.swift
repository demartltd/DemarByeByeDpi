import SwiftUI

struct AppSettingsView: View {
    @Bindable var appState: AppState
    @State private var strategyId = TunnelConfig.strategyId
    @State private var customCLI = TunnelConfig.customCLI
    @State private var dns = TunnelConfig.dnsServer
    @State private var scores = StrategyScoreStore.load()
    @State private var language = AppLanguage.shared
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    #if os(macOS)
    @State private var showLanguagePicker = false
    #endif

    private var topPadding: CGFloat {
        #if os(iOS)
        horizontalSizeClass == .regular ? 8 : 16
        #else
        16
        #endif
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SettingsActionButton(
                    systemImage: "globe",
                    title: String(localized: "Change language"),
                    subtitle: language.displayName,
                    action: changeLanguage
                )

                NavigationLink {
                    StrategyLabView(appState: appState)
                } label: {
                    SettingsActionButton(
                        systemImage: "checklist",
                        title: String(localized: "Strategy check"),
                        subtitle: String(localized: "Benchmark strategies"),
                        showsChevron: true
                    )
                }
                .buttonStyle(.plain)

                strategyCard
                dnsCard
            }
            .padding(.horizontal, 16)
            .padding(.top, topPadding)
            .padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        #if os(iOS)
        .contentMargins(.top, 0, for: .scrollContent)
        #endif
        .background(Color.byeByeSurface.ignoresSafeArea())
        .onAppear { reload() }
        .onChange(of: appState.lab.scoresEpoch) { _, _ in
            scores = StrategyScoreStore.load()
        }
        .onChange(of: appState.lab.isRunning) { _, running in
            if !running {
                scores = StrategyScoreStore.load()
            }
        }
        #if os(macOS)
        .languageMenu(isPresented: $showLanguagePicker, currentCode: language.code) { code in
            language.select(code)
        }
        #endif
    }

    private var strategyCard: some View {
        let item = StrategyCatalog.item(id: strategyId)
        let sorted = StrategyCatalog.sortedForPicker(scores: scores)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(String(localized: "DPI strategy"))
                    .font(.byeByeBodySmall)
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
                Spacer(minLength: 8)
                Menu {
                    ForEach(sorted) { row in
                        Button {
                            strategyId = row.id
                            TunnelConfig.selectStrategy(id: row.id, cli: row.cli)
                        } label: {
                            if let label = scoreLabel(row.id) {
                                Text("\(row.shortTitle)  \(label)")
                            } else {
                                Text(row.shortTitle)
                            }
                        }
                    }
                    Button {
                        strategyId = TunnelConfig.customId
                        TunnelConfig.selectCustom()
                    } label: {
                        if let label = scoreLabel(TunnelConfig.customId) {
                            Text("\(String(localized: "Custom CLI"))  \(label)")
                        } else {
                            Text(String(localized: "Custom CLI"))
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(selectionTitle(item: item))
                            .font(.byeByeTitleMedium)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.byeByeOnSurface)
                            .lineLimit(1)
                        if let label = scoreLabel(strategyId) {
                            Text(label)
                                .font(.byeByeBodySmall.monospacedDigit())
                                .foregroundStyle(Color.byeByeOnSurfaceVariant)
                        }
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    }
                }
            }

            if strategyId == TunnelConfig.customId {
                DismissibleCLIField(text: $customCLI)
                    .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
                    .onChange(of: customCLI) { _, value in
                        TunnelConfig.customCLI = value
                    }
            } else {
                Text(item?.cli ?? TunnelConfig.activeStrategyCLI)
                    .font(.footnote.monospaced())
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    .textSelection(.enabled)
            }

            Text(String(localized: "Darwin does not support -S / -f / -Y; values are ignored."))
                .font(.byeByeBodySmall)
                .foregroundStyle(Color.byeByeOnSurfaceVariant.opacity(0.8))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
        )
    }

    private var dnsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "DNS"))
                .font(.byeByeBodySmall)
                .foregroundStyle(Color.byeByeOnSurfaceVariant)

            TextField("1.1.1.1", text: $dns)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.numbersAndPunctuation)
                .onChange(of: dns) { _, value in
                    TunnelConfig.dnsServer = value
                }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
        )
    }

    private func reload() {
        strategyId = TunnelConfig.strategyId
        customCLI = TunnelConfig.customCLI
        dns = TunnelConfig.dnsServer
        scores = StrategyScoreStore.load()
    }

    private func selectionTitle(item: StrategyItem?) -> String {
        if strategyId == TunnelConfig.customId {
            return String(localized: "Custom")
        }
        return item?.shortTitle ?? "#\(String(strategyId.prefix(6)))"
    }

    private func scoreLabel(_ id: String) -> String? {
        guard scores?.incomplete == false, let s = scores?.scores[id] else { return nil }
        return s.label
    }

    private func changeLanguage() {
        #if os(iOS)
        AppLanguage.openSystemLanguageSettings()
        #else
        showLanguagePicker = true
        #endif
    }
}

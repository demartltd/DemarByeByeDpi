import SwiftUI

struct AppSettingsView: View {
    @State private var preset = TunnelConfig.preset
    @State private var customCLI = TunnelConfig.customCLI
    @State private var dns = TunnelConfig.dnsServer
    @State private var language = AppLanguage.shared
    #if os(macOS)
    @State private var showLanguagePicker = false
    #endif

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SettingsActionButton(
                    systemImage: "globe",
                    title: String(localized: "Change language"),
                    subtitle: language.displayName,
                    action: changeLanguage
                )

                strategyCard
                dnsCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 20)
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
        .navigationTitle(String(localized: "Settings"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            preset = TunnelConfig.preset
            customCLI = TunnelConfig.customCLI
            dns = TunnelConfig.dnsServer
        }
        #if os(macOS)
        .languageMenu(isPresented: $showLanguagePicker, currentCode: language.code) { code in
            language.select(code)
        }
        #endif
    }

    private var strategyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "DPI strategy"))
                .font(.byeByeBodySmall)
                .foregroundStyle(Color.byeByeOnSurfaceVariant)

            Picker(String(localized: "Strategy"), selection: $preset) {
                ForEach(StrategyPreset.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: preset) { _, value in
                TunnelConfig.preset = value
            }

            if preset == .custom {
                TextField(String(localized: "Command-line arguments"), text: $customCLI, axis: .vertical)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .lineLimit(3...8)
                    .onChange(of: customCLI) { _, value in
                        TunnelConfig.customCLI = value
                    }
            } else {
                Text(preset.strategyCLI)
                    .font(.footnote.monospaced())
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    .textSelection(.enabled)
            }

            Text(String(localized: "Darwin drops -S / -f / -Y. RU presets already omit them."))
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

    private func changeLanguage() {
        #if os(iOS)
        AppLanguage.openSystemLanguageSettings()
        #else
        showLanguagePicker = true
        #endif
    }
}

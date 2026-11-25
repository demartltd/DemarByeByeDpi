import SwiftUI

struct AppSettingsView: View {
    @State private var preset = TunnelConfig.preset
    @State private var customCLI = TunnelConfig.customCLI
    @State private var dns = TunnelConfig.dnsServer

    var body: some View {
        Form {
            Section {
                Picker(String(localized: "Strategy"), selection: $preset) {
                    ForEach(StrategyPreset.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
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
            } header: {
                Text(String(localized: "DPI strategy"))
            } footer: {
                Text(String(localized: "Darwin drops -S / -f / -Y. RF presets already omit them."))
            }

            Section(String(localized: "DNS")) {
                TextField("1.1.1.1", text: $dns)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.numbersAndPunctuation)
                    .onChange(of: dns) { _, value in
                        TunnelConfig.dnsServer = value
                    }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.byeByeSurface.ignoresSafeArea())
        .navigationTitle(String(localized: "App settings"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            preset = TunnelConfig.preset
            customCLI = TunnelConfig.customCLI
            dns = TunnelConfig.dnsServer
        }
    }
}

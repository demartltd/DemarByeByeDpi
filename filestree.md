# Demar ByeDpi (Apple) — структура

```
LICENSE
ByeByeDpi/
├── ByeByeDpiApp.swift
├── ContentView.swift
├── Info.plist
├── ByeByeDpi.entitlements
├── Assets.xcassets/
├── Resources/{en,ru}.lproj/Localizable.strings
├── Components/
│   ├── MainToggleButton.swift
│   ├── SettingsActionButton.swift
│   ├── CountryFlagView.swift
│   └── ByeByeBottomSheet.swift
├── Core/
│   ├── Theme/{ByeByeTheme,AppTheme}.swift
│   ├── Utilities/{ByeByeNavigation,ThroughputFormatter,Bundle+Version}.swift
│   ├── Legal/LegalDocuments.swift
│   └── Services/{AppState,AppLanguage,TunnelConstants,TunnelConfig,TunnelService,ThroughputStore}.swift
└── Features/
    ├── Home/{HomeView,StrategyPickerSheet}.swift
    ├── Settings/{SettingsView,AppSettingsView,LanguageMenuSheet}.swift
    └── About/{AboutView,DocumentsMenuSheet,LegalDocumentView}.swift

PacketTunnel/
├── PacketTunnelProvider.swift
├── Socks5Tunnel+Async.swift
├── Info.plist
└── PacketTunnel.entitlements

Packages/ByeDPI/          # vendored byedpi + ByeDPIKit
ByeByeDpi.xcodeproj/
ByeByeDpiTests/           # iOS unit tests
scripts/
```

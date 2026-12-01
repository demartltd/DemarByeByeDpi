# Demar ByeDpi (Apple) — структура

```
LICENSE
ByeByeDpi/
├── ByeByeDpiApp.swift
├── ContentView.swift
├── Info.plist
├── ByeByeDpi.entitlements
├── Assets.xcassets/
├── Resources/
│   ├── {en,ru}.lproj/Localizable.strings
│   ├── Fonts/fa-brands-400.ttf
│   └── ProxyTest/                 # vendored Android proxytest_* (see UPSTREAM.txt)
├── Components/
│   ├── MainToggleButton.swift
│   ├── SettingsActionButton.swift
│   ├── SettingsLinksStrip.swift
│   ├── CountryFlagView.swift
│   └── ByeByeBottomSheet.swift
├── Core/
│   ├── Theme/{ByeByeTheme,AppTheme}.swift
│   ├── Icons/FontAwesomeBrands.swift
│   ├── Utilities/{ByeByeNavigation,ThroughputFormatter,Bundle+Version}.swift
│   ├── Legal/LegalDocuments.swift
│   └── Services/
│       ├── {AppState,FirstRun,AppLanguage,TunnelConstants,TunnelConfig,TunnelService,ThroughputStore}.swift
│       ├── StrategyCatalog.swift      # parse / sanitize / dedupe / sort
│       ├── StrategyScoreStore.swift   # App Group X/N scores
│       ├── SocksSiteCheck.swift       # HTTPS via SOCKS5
│       ├── StrategyLabRunner.swift    # ephemeral ByeDPI lab (app process)
│       ├── StrategyLabAttributes.swift
│       ├── LabLiveActivity.swift      # Dynamic Island progress
│       └── LabBackgroundKeepAlive.swift
└── Features/
    ├── Home/{HomeView,StrategyPickerSheet}.swift
    ├── Settings/{SettingsView,AppSettingsView,StrategyLabView,LanguageMenuSheet}.swift
    └── About/{AboutView,AboutInfoSheets,DocumentsMenuSheet,LegalDocumentView}.swift

PacketTunnel/
├── PacketTunnelProvider.swift
├── Socks5Tunnel+Async.swift
├── Info.plist
└── PacketTunnel.entitlements

ByeByeDpiWidgets/         # Live Activity (Dynamic Island)
Packages/ByeDPI/          # vendored byedpi + ByeDPIKit
ByeByeDpi.xcodeproj/
ByeByeDpiTests/           # iOS unit tests
scripts/
```

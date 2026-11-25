# ByeByeDpi (Apple) — структура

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
│   └── SettingsActionButton.swift
├── Core/
│   ├── Theme/{ByeByeTheme,AppTheme}.swift
│   ├── Utilities/{ByeByeNavigation,ThroughputFormatter,Bundle+Version}.swift
│   └── Services/{AppState,TunnelConstants,TunnelConfig,TunnelService,ThroughputStore}.swift
└── Features/
    ├── Home/HomeView.swift
    ├── Settings/{SettingsView,AppSettingsView}.swift
    └── About/AboutView.swift

PacketTunnel/
├── PacketTunnelProvider.swift
├── Socks5Tunnel+Async.swift
├── Info.plist
└── PacketTunnel.entitlements

Packages/ByeDPI/          # vendored byedpi + ByeDPIKit
ByeByeDpi.xcodeproj/
scripts/
```

# ByeByeDpi (Apple) — структура проекта

```
ByeByeDpi/
├── ByeByeDpiApp.swift
├── ContentView.swift
├── Info.plist
├── ByeByeDpi.entitlements
├── Assets.xcassets/
├── Resources/
│   ├── en.lproj/Localizable.strings
│   └── ru.lproj/Localizable.strings
│
├── Components/
│   ├── SettingsActionButton.swift
│   └── MainToggleButton.swift
│
├── Core/
│   ├── Theme/
│   │   ├── ByeByeTheme.swift
│   │   └── AppTheme.swift
│   ├── Utilities/
│   │   └── ByeByeNavigation.swift
│   └── Services/
│       └── AppState.swift
│
└── Features/
    ├── Home/HomeView.swift
    ├── Settings/SettingsView.swift
    └── About/AboutView.swift

ByeByeDpi.xcodeproj/
scripts/
├── increment_version.ps1
├── increment_version_common.ps1
├── upload-testflight.ps1
└── ios-export-options.plist
```

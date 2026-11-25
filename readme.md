# ByeByeDpi (Apple)

Нативный iOS-клиент ByeByeDpi (SwiftUI). Пока только оболочка UI: тёмная тема, вкладки Главная / Настройки / About. Bundle ID `com.demar.byebyedpi`.

Структура файлов: [filestree.md](filestree.md).

---

## Слои

```
ByeByeDpiApp → ContentView → Features/*
                    ↓
             AppState (@Observable, @MainActor)
```

| Слой | Роль |
|------|------|
| `ByeByeDpiApp` | `@main`: `AppState`, appearance, dark scheme |
| `ContentView` | `TabView`: Home / Settings; About справа (`TabRole.prominent` / `.search`) |
| `Core/Theme` | Цвета/типографика; UIKit appearance |
| `Core/Services` | Минимальный `AppState` (без бизнес-логики) |
| `Features/*` | Экраны-заглушки |

---

## Навигация

- **Home**, **Settings** — основные вкладки (`ByeByeSection.main`).
- **About** — отдельная правая вкладка (как Account в Demar VPN): iOS 27+ `TabRole.prominent`, иначе `.search`.

---

## Сборка / TestFlight

```bash
xcodebuild -project ByeByeDpi.xcodeproj -scheme ByeByeDpi \
  -destination 'generic/platform=iOS Simulator' build
```

Версии и выгрузка: `scripts/increment_version.ps1`, `scripts/upload-testflight.ps1` (секреты в `scripts/.env`).

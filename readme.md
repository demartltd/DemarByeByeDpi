# Demar ByeDpi (Apple)

iOS-клиент [ByeDpi](https://github.com/hufrea/byedpi): локальный SOCKS5 с DPI-desync через Packet Tunnel.

Структура: [filestree.md](filestree.md).

## Как работает

ByeDpi — не удалённый VPN, а локальный SOCKS5 (`ciadpi`), который меняет исходящие TCP-пакеты (split / disorder / oob / tlsrec / auto).

```
Apps → NEPacketTunnel → Tun2SocksKit → ByeDpi SOCKS5 → Internet
```

Аналог [Android ByeByeDPI](https://github.com/romanvht/ByeByeDPI). В NE нельзя bind на `127.0.0.1` — extension слушает LAN IP / `0.0.0.0`.

## Стратегии и лаборатория

Каталог CLI из Android `proxytest_strategies.list` (пин в `ByeByeDpi/Resources/ProxyTest/UPSTREAM.txt`). Linux-only флаги (`-S` / `-f*` / `-Y` и др.) вырезаются; пустые и дубликаты после sanitize отбрасываются.

- **Settings → Strategy check** — при выключенном VPN поднимает временный ByeDPI SOCKS (`127.0.0.1:10801`), параллельно проверяет все bundled `proxytest_*.sites`, пишет `X/N` в App Group.
- **Home picker** — топ‑5 стратегий по `X` + Custom CLI; счётчик справа. Выбор только сохраняет пресет до ручного включения VPN.
- Lab `X/N` — ранжирование, не доказательство работы полного VPN-пути.

## RU-пресеты

CLI из [инструкции для РФ](https://docs.google.com/document/d/10JLL8iMcxlCCo4GWJ7rF8jHxYIvZ1_0Gb7ZHE_qtcWQ), без `-S` / `-f` / `-Y` (на Darwin их нет). Именованные **RU-1** / **RU-2** остаются в каталоге; **Custom CLI** — своя строка.

Аргументы: [byedpi README](https://github.com/hufrea/byedpi/blob/main/README.md).

## Тесты

Только iOS unit-тесты (`ByeByeDpiTests`): parse / sanitize / dedupe / sort / score rules. macOS network/lab runs в CI/agent не гоняем.

## Лицензия

[GNU GPLv3](LICENSE). Зависимости — свои лицензии (byedpi MIT и др., см. `Packages/ByeDPI/NOTICE.md`).

## Ссылки

- [hufrea/byedpi](https://github.com/hufrea/byedpi)
- [romanvht/ByeByeDPI](https://github.com/romanvht/ByeByeDPI)
- [mIwr/SwByeDPI](https://github.com/mIwr/SwByeDPI)
- [Tun2SocksKit](https://github.com/EbrahimTahernejad/Tun2SocksKit)

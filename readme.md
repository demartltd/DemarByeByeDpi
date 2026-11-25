# Demar ByeDpi (Apple)

iOS-клиент [ByeDpi](https://github.com/hufrea/byedpi): локальный SOCKS5 с DPI-desync через Packet Tunnel.

Структура: [filestree.md](filestree.md).

## Как работает

ByeDpi — не удалённый VPN, а локальный SOCKS5 (`ciadpi`), который меняет исходящие TCP-пакеты (split / disorder / oob / tlsrec / auto).

```
Apps → NEPacketTunnel → Tun2SocksKit → ByeDpi SOCKS5 → Internet
```

Аналог [Android ByeByeDPI](https://github.com/romanvht/ByeByeDPI). В NE нельзя bind на `127.0.0.1` — extension слушает LAN IP / `0.0.0.0`.

## RU-пресеты

CLI из [инструкции для РФ](https://docs.google.com/document/d/10JLL8iMcxlCCo4GWJ7rF8jHxYIvZ1_0Gb7ZHE_qtcWQ), без `-S` / `-f` / `-Y` (на Darwin их нет).

- **RU-1** (дефолт) — disorder / split / tlsrec  
- **RU-2** — oob + auto  
- **Custom CLI** — своя строка; Linux-only флаги вырезаются  

Аргументы: [byedpi README](https://github.com/hufrea/byedpi/blob/main/README.md).

## Лицензия

[GNU GPLv3](LICENSE). Зависимости — свои лицензии (byedpi MIT и др., см. `Packages/ByeDPI/NOTICE.md`).

## Ссылки

- [hufrea/byedpi](https://github.com/hufrea/byedpi)
- [romanvht/ByeByeDPI](https://github.com/romanvht/ByeByeDPI)
- [mIwr/SwByeDPI](https://github.com/mIwr/SwByeDPI)
- [Tun2SocksKit](https://github.com/EbrahimTahernejad/Tun2SocksKit)

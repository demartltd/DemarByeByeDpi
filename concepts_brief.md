# Strategy catalog, lab Tests, and scored home picker

* **Author:** Remader
* **Date:** 2026-11-26

## Overview

Demar ByeDpi (Apple) today exposes three DPI presets (RU-1, RU-2, Custom). Users in restricted networks need a way to pick a working command line without guessing. This feature ports the Android ByeByeDPI lab idea into Settings → Tests: with the packet tunnel off, run each Darwin-safe strategy from Android `proxytest_strategies.list` against the Android `proxytest_*.sites` domain lists through a temporary local ByeDPI SOCKS; parallelize site checks within one strategy; store which sites passed as `X/N`. The home strategy picker lists every strategy plus a separate Custom CLI entry, sorted by descending `X` then alphabetical name. Selecting a row only stores the preference until the user manually enables VPN.

## Analysis

Goldfish review status: design, codebase-details, zoom-out, comprehension, implementation-readiness, structural, inventive-catalyst — all completed.

### Inventive contradictions and Ideal Final Result

1. **Tunnel-off lab vs one ByeDPI host.** Production `ciadpi` today starts only inside Packet Tunnel. A Tests SOCKS in the app process is a second host. Ideal Final Result: one shared ephemeral ByeDPI runner module; Tests and Packet Tunnel are thin adapters; mutual exclusion so tunnel and lab SOCKS never share a port.
2. **Full Android list vs Darwin validity.** Strip of `-S` / `-f` / `-Y` (and related banned flags already in `TunnelConfig.sanitize`) can hollow or duplicate strategies. Ideal Final Result: import → `{sni}` substitute → sanitize → drop empty → dedupe identical CLI → stable id; picker ranks only distinct Darwin-safe CLI.
3. **Cheap HTTP probes vs real VPN usefulness.** SOCKS HTTP success is not identical to Apps → NE → Tun2Socks → ByeDpi. Ideal Final Result: scores are last lab results for manual ranking, not auto-connect; prefer HTTPS probes; label results as lab, not VPN proof.
4. **Closed `StrategyPreset` enum vs dynamic catalog.** Ideal Final Result: data-driven catalog + score store; Custom CLI pinned outside score sort; selection id migrates from `rf1`/`rf2`/`custom`.

### Secondary trade-offs (deduplicated)

* Wall-time and energy: dozens of strategies × many sites needs concurrency caps, per-site timeout, cancel, foreground-only, incomplete-run flag so picker does not sort on partial junk.
* Lifecycle: wait for `NEVPNStatus.disconnected` before SOCKS start; separate test port or proven exclusive use of `10800`; forceStop between strategies.
* Observability: correlatable phases (`ensureVpnOff` → `startSocks` → `siteCheck` → `stopSocks` → `persist`), raw vs sanitized CLI, per-site fail reason.
* Persistence: versioned App Group score schema; unscored strategies sort after scored (then alpha); Custom pinned; clear-scores action.
* Platform: Tests UI and runner host may be iOS-first; shared parse/sanitize/sort must keep macOS compiling and usable; unit tests iOS-only as requested.
* UX: menu name should read as strategy check, not QA; confirm or clear copy when forcing VPN off; selection does not enable VPN.

### Strongest counter-argument (zoom-out)

A full Android Proxy Test port may be more product than this client needs; Custom CLI + a few curated Darwin presets already exist. Author still requested the full lab and scored picker. The brief keeps that scope but requires Darwin filter/dedupe and a thin runner extraction so the port does not invent a third networking stack.

## Goals vs. Non-Goals

* **In-Scope Goals:**
  * Vendor Android `proxytest_strategies.list` and non-empty `proxytest_*.sites` into the app bundle (pin version/path).
  * Settings submenu for strategy lab Tests; force tunnel off before run; sequential strategies; parallel site checks per strategy.
  * Persist `X/N` and per-site pass/fail for last completed run; show site breakdown in Tests UI.
  * Home picker shows all catalog strategies + Custom CLI; sort by `X` desc, then alphabetical; Custom pinned separate from score order.
  * Select in picker only stores preference until manual VPN enable.
  * Keep Darwin strip of Linux-only flags; drop/dedupe hollow or identical CLI after sanitize.
  * iOS unit tests for sanitize, parse, sort, score rules; macOS app remains buildable and usable.
* **Out-of-Scope Non-Goals:**
  * Auto-enable VPN after Tests or after picking a strategy.
  * macOS automated network/lab test runs in CI or agent sessions.
  * Exact 1:1 score parity with Android after stripping Linux-only flags.
  * Editing/managing custom domain lists in v1 (use bundled Android lists).
  * Running the lab while the packet tunnel stays connected.
  * Claiming lab `X/N` equals production VPN success.

## Alternatives Weighed

* **Demar VPN-style egress probes only (no strategy matrix).** Rejected by author: need all strategies tested with per-site results and picker `X/N`.
* **Apply strategy immediately (reconnect tunnel on picker tap).** Rejected by author: selection only stores preset until manual VPN enable.
* **Keep tunnel on during Tests / dual-proxy path.** Rejected by author: Tests only when tunnel is off; app turns it off.
* **Home picker shows only named RU presets; full list only in Tests.** Rejected by author: picker shows all strategies, sorted by score.
* **Temporary Packet Tunnel per strategy for higher fidelity.** Deferred/not chosen for v1 (higher complexity, disconnects user traffic longer); lab uses ephemeral SOCKS with tunnel off. Documented risk: metric ≠ full VPN path.
* **Smoke-test current preset only (no matrix).** Rejected by author for this feature; matrix required.
* **Drop Custom CLI from picker.** Rejected by author: Custom remains a separate item.

## Key Decisions & Staging for Next Steps

1. **Data:** Bundle Android strategy + site assets; pin upstream revision in docs; substitute `{sni}` (default `google.com` unless draft changes it).
2. **Catalog model:** Replace closed three-case enum usage with durable strategy ids (stable hash of sanitized CLI or explicit ids) while migrating `rf1`/`rf2`/`custom` for existing users.
3. **Runner:** Extract shared ByeDPI start/stop usable from app Tests (and still from Packet Tunnel); wait for disconnect; exclusive port policy.
4. **Pass/fail:** Define HTTPS probe via SOCKS, timeout, success codes; concurrency limit; cancel + incomplete flag.
5. **UI:** Settings → Tests (strategy check); progress; site results; home picker score badges `X/N`.
6. **Open for draft (author must choose where multiple answers remain):**
   * Exact pass/fail HTTP/TLS rules vs Android SiteCheckUtils.
   * Whether Custom sorts only as pinned footer (recommended by inventive lens) — author already said Custom is separate; treat as pinned.
   * Confirm vs silent VPN off before Tests.
   * Worst-case strategy count after dedupe and max parallel site checks.

## Reviewer Status

| Reviewer | Status |
| --- | --- |
| egm-design | completed |
| egm-codebase-details | completed |
| egm-zoom-out | completed |
| egm-comprehension | completed |
| egm-implementation-readiness | completed |
| egm-structural | completed |
| egm-inventive-catalyst | completed |

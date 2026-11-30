# Strategy catalog, lab Tests, and scored home picker

*   **Author:** Remader
*   **Status:** Draft
*   **Date:** 2026-11-26

--------------------------------------------------------------------------------

## Overview

Demar ByeDpi on Apple is a local DPI-desync client. Today the user can choose only RU-1, RU-2, or a hand-written Custom CLI. In restricted networks those two presets are often not enough, and typing Android-style command lines by hand is slow and error-prone.

This design adds a bundled catalog of Android ByeByeDPI lab strategies and site lists, a Settings lab that scores each Darwin-safe strategy as `X/N` sites reachable through a temporary local SOCKS while the packet tunnel is off, and a home strategy picker that lists every catalog strategy plus Custom CLI, ordered by that score. Choosing a row only stores the preference; VPN applies it on the next manual enable.

Lab scores are a ranking aid. They are not a claim that the same strategy will succeed on the full Packet Tunnel path.

## The Problem

Users need to find a command line that reaches blocked sites on their network. The app already can run ByeDPI and accept Custom CLI, but it does not help compare many known strategies against a fixed site list, and it does not surface those results where the user picks a strategy.

Without a lab, users either stay on RU-1/RU-2, copy opaque strings from external docs, or guess. Android ByeByeDPI already solved this with proxy-test assets and a strategy matrix. Apple needs the same product outcome under Darwin limits: Linux-only flags stay stripped, the tunnel must be off during the lab, and the home picker must show all strategies with `X/N`.

## Goals

*   Ship bundled Android `proxytest_strategies.list` and non-empty `proxytest_*.sites` (version pinned in project docs).
*   Provide Settings → strategy lab (Tests) that, with tunnel off (app turns it off if needed), runs every distinct Darwin-safe strategy in sequence and checks sites in parallel per strategy.
*   Persist last completed run: `X/N` and which sites passed/failed per strategy; show site breakdown in the lab UI.
*   Home strategy picker lists all catalog strategies plus a separate Custom CLI item; sort catalog by descending `X`, then alphabetical; Custom stays pinned outside score order.
*   Picker selection only stores the chosen strategy until the user manually enables VPN.
*   After sanitize, drop empty CLI and dedupe identical CLI so the picker does not rank hollow duplicates.
*   iOS unit tests cover parse, sanitize, dedupe, sort, and score rules; macOS app stays buildable and usable (no macOS automated lab runs required).

## Non-Goals

*   Auto-enable VPN after a lab run or after picking a strategy.
*   Run the lab while the packet tunnel stays connected.
*   Exact score parity with Android after stripping Linux-only flags.
*   User-editable domain lists or strategy editors in v1.
*   macOS CI / agent network lab runs that would take down host networking.
*   Treating lab `X/N` as proof of production VPN success.
*   Auto-restore of a previous VPN session after the lab (unless a later section decides otherwise; default is leave tunnel off).

## Open Questions

*   **Pass/fail rule:** Match Android `SiteCheckUtils` (HTTPS via SOCKS, response/body heuristics) or a smaller rule (TLS connect / HTTP status only)?
*   **VPN-off UX:** Silent stop with a status line, or an explicit confirm before disconnecting?
*   **Resource caps:** Max parallel site checks and per-site timeout for v1 (needed before Technical Plan locks numbers).
*   **Legacy RU-1/RU-2:** Keep as named aliases mapped to catalog ids after migration, or only as sanitized CLI rows without special titles?

## Critical User Journeys (CUJs)

### CUJ 1: Run strategy lab

*   **Given**: App installed; user is in Settings; packet tunnel may be on or off.
*   **When**: User opens strategy lab and starts a run.
*   **Then**: If tunnel is on, app turns it off and waits until disconnected; lab runs all distinct Darwin-safe strategies; UI shows progress; on completion each strategy has site results and `X/N` stored; tunnel stays off; VPN is not started by the lab.

### CUJ 2: Pick a scored strategy

*   **Given**: At least one completed lab run exists (or scores are empty).
*   **When**: User opens the home strategy picker and selects a catalog row (or Custom).
*   **Then**: List is ordered by `X` desc then name for catalog rows; Custom is pinned separate; selection is stored only; enabling VPN later applies that stored CLI.

### CUJ 3: Use Custom CLI

*   **Given**: User wants a hand-written command line.
*   **When**: User selects Custom and edits CLI in Settings.
*   **Then**: Custom remains available regardless of lab scores; Linux-only flags are stripped at apply time as today.

--------------------------------------------------------------------------------

*Drafted with EGM*

# TradeTrack Local Copier v1.0 — Stage 0.1 Freeze Pack

**Status:** Architecture baseline frozen; implementation not started.  
**Date:** 2026-11-28  
**Source prototype audited:** `MT5-CopyTrader(1).zip` (CopyMaster.mq5, CopyFollower.mq5, CloseAll.mq5, README.md)

## Frozen decisions

| Decision | v1.0 baseline |
|---|---|
| Initial capacity | 5 MT5 accounts: 1 master + up to 4 followers |
| Execution methods | Both: copy manually opened master positions; dashboard/controller-originated broadcast commands |
| Master trade inclusion | **Manual**: only positions opened by a human through MT5 desktop/client, mobile, or web are automatically eligible. Arbitrary EA, signal, dealer, stop-out, and other system-originated positions are excluded. |
| Risk calculation | Configurable per follower: percentage risk, proportional-to-master, multiplier, or fixed lot; account-level hard limits override profiles |
| Account modes | Hedging and netting |
| Dashboard | Both: standalone Windows dashboard first; later TradeTrack Android/Expo integration |
| Runtime | Local Windows machine; no cloud server, VPS, subscription, or paid dependency required |
| Connectivity | Internet/broker connection required for new executions. Disconnection blocks new entries; reconnection requires reconciliation before resuming |
| Execution authority | MT5 EAs execute orders; desktop controller coordinates/configures and displays state |
| Storage | SQLite local database plus versioned local IPC files under MT5 `FILE_COMMON` |

### Important interpretation of “manual” with “both” execution methods

Automatic discovery is restricted to manual-origin master positions (MT5 reasons `CLIENT`, `MOBILE`, `WEB`). A dashboard-originated broadcast is a separate, explicit command: it is authorised by the user in the controller, delivered to the designated master EA, and tagged with a unique copier command ID/magic. It is not a blanket permission to copy arbitrary EA trades. No other EA positions are copied. If the controller command cannot be authenticated, validated, or acknowledged, it is rejected and never silently retried as a new trade.

## Pack contents

- `spec/architecture.md` — system architecture, component boundaries, lifecycle and account-mode behaviour.
- `protocol/protocol-v1.md` — local message envelope, message types, durability and acknowledgement rules.
- `database/schema-v1.sql` — initial SQLite schema and constraints.
- `spec/risk-and-execution.md` — sizing algorithms, validation and execution state machine.
- `spec/safety-and-recovery.md` — safety states, offline behaviour, recovery and emergency controls.
- `spec/compatibility.md` — MT5 account, symbol, broker and operating assumptions.
- `audit/prototype-audit.md` — source-based review of Claude's ZIP; no code changed or compiled.
- `planning/tasks-and-tests.md` — staged development breakdown and acceptance tests.

## Freeze boundary

This pack freezes requirements and interfaces for Stage 0.1. It does **not** approve the Claude prototype for live use, compile any MQL5 source, or change the existing TradeTrack Expo application. Implementation begins only after this baseline is reviewed and explicitly approved.

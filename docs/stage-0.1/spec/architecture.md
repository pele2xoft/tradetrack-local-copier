# System Architecture — TradeTrack Local Copier v1.0

## 1. Purpose and scope

A free, locally operated copier for up to five MT5 accounts on one Windows computer. One account is designated master; up to four are followers. The product mirrors eligible master exposure to followers while applying each follower's own risk profile and broker constraints. It is not a trade-signal generator, hosted service, broker bridge, or guarantee of identical fills.

### In scope
- Manual master positions opened through MT5 desktop/client, mobile, or web.
- Explicit user-authorised broadcast commands initiated from the Windows dashboard and executed by the master EA.
- Market-position open, partial close, full close, and supported SL/TP modifications.
- Hedging and netting account handling, configurable follower risk, local audit trail, dashboard, pause/resume, reconnection reconciliation.
- Same-machine communication between MT5 terminals and controller.

### Out of scope for v1.0
- Pending-order copying; cross-device/LAN copying; cloud sync; VPS hosting; remote internet control; automated strategy signals; copy of arbitrary EA/signal trades; automatic account funding or withdrawal; guaranteed atomic execution across brokers; Android as the primary execution controller.

## 2. Topology

```text
                   Internet / broker trade servers
                       |       |       |       |
                 MT5 Master  MT5 F1  MT5 F2 ... MT5 F4
                    EA         EA     EA       EA
                     \         |      |       /
                      \-- FILE_COMMON IPC --/
                                |
                     TradeTrack Windows Service
                     (.NET 10 LTS, local process)
                       |       |          |
                    SQLite  WPF Dashboard  Logs
                       |
              Later: authenticated loopback API
                       |
              Existing TradeTrack Android app
```

EAs are the only components permitted to submit trade requests to their own MT5 account. The controller sends intent/configuration and receives status; it does not directly place broker orders. Each terminal has an account-bound EA instance. Account identity is validated at startup and on every reconnect.

## 3. Components

### 3.1 Master EA (MQL5)
- Detects position lifecycle using `OnTradeTransaction` and periodic full snapshots.
- Automatically includes only manual-origin positions (`CLIENT`, `MOBILE`, `WEB`).
- Excludes arbitrary EA, signal, dealer and system-generated positions.
- Publishes stable source identifiers, symbol, side, volume, SL/TP, open time, and revision.
- Receives only signed/validated-by-local-channel dashboard commands; executes only commands targeted to its bound login/server; tags command-originated trades with dedicated magic/comment/command ID.
- Does not close or modify unrelated positions.

### 3.2 Follower EA (MQL5)
- Reads master event stream and snapshot; applies deduplication and ordering.
- Calculates permitted follower volume and checks broker/account limits.
- Executes open/modify/close for copier-managed positions only.
- Persists mapping and execution outcome to controller journal; emits acknowledgements and periodic managed-position inventory.
- Supports hedging and netting behaviour as described below.

### 3.3 Windows controller/service (.NET 10 LTS)
- Owns account registry, profiles, command creation, sequencing, IPC coordination, SQLite persistence, heartbeat monitoring, reconciliation orchestration and audit log.
- Uses a single-writer database access pattern; background workers communicate through a bounded internal queue.
- Runs locally without a remote dependency. A process restart must recover from durable state, not assume memory state.

### 3.4 WPF dashboard
- Shows master/follower account identity, connection, EA heartbeat, account mode, equity/balance, copier state, mapped positions, risk utilisation, command outcomes and last error.
- Provides explicit arm/pause/resume, profile editing, symbol mapping, manual broadcast, close-managed-positions and emergency-stop actions.
- Destructive actions require confirmation and show exact account scope. “Pause” is distinct from “flatten”.

### 3.5 SQLite
- Stores configuration, command journal, mapping/allocation state, event history, heartbeats, risk counters and audit log.
- WAL mode; foreign keys enabled; schema migrations versioned; transaction boundaries around command creation and state transitions.

## 4. Account model and capacity

One master + zero to four followers, five configured accounts maximum in v1.0. Account identity is the tuple `(broker server, login, terminal instance ID)`, not login alone. A follower cannot be the master identity. Duplicate account identities are rejected. Account role changes require stopped state and reconciliation.

## 5. Execution methods

### A. Manual master trade copying
A manually opened master position becomes eligible only after the master EA identifies its origin as CLIENT/MOBILE/WEB and validates symbol, side, volume, SL/TP policy, freshness and master state. The controller assigns/records a stable logical source ID. Each follower receives a distinct target command.

### B. Dashboard broadcast
The user enters instrument, side, risk/volume parameters, protective stop and optional target, chooses master/follower group, previews estimated risk, and confirms. The controller creates one idempotent command and sends it to the master EA. The master EA executes; after broker confirmation the resulting master position is published as a command-originated eligible source. Followers copy that confirmed position. A failed or uncertain master result is reconciled before any retry.

A dashboard-originated command is not considered an automatically discovered manual trade. This explicit exception preserves the “manual-only automatic inclusion” policy while retaining the second execution method.

## 6. Account-mode semantics

### Hedging
Each source position maps to one logical follower allocation/position where the broker supports it. Separate source positions on the same symbol remain separate. SL/TP and partial-close changes are mapped per source. If broker constraints prevent a separate position, reject or require an explicitly configured aggregation mode; never silently merge.

### Netting
A netting account has one aggregate position per symbol. The copier maintains virtual per-source allocations in `position_allocations`. The physical net position is the sum of signed allocations. v1.0 default: at most one active source allocation per symbol per netting follower. Multiple same-symbol sources are rejected unless a later explicitly approved aggregate policy supports deterministic allocation and close accounting. Conflicting SL/TP requirements are rejected; do not silently discard or overwrite protection. Any manual/external exposure on a managed symbol causes a conflict and pauses that symbol until reconciled.

## 7. Symbol mapping and conversion

Each follower has explicit master-to-follower symbol mapping (e.g. broker suffix/prefix). No fuzzy auto-selection at execution time. Validate trade mode, contract size, tick size/value, volume min/max/step, stops/freeze levels, allowed filling mode, margin and market session. For risk sizing, use follower-side symbol properties and `OrderCalcProfit` in the follower account currency. Unsupported or ambiguous symbol mapping means reject, not guess.

## 8. Process and deployment model

- Windows desktop, single machine, multiple MT5 terminals installed locally.
- Controller installed per Windows user; SQLite in user application data; IPC in MT5 Common Files.
- MQL5 source compiled with MetaEditor; no binary is assumed to exist until built and tested.
- Startup sequence: controller loads DB/migrations → validates accounts → discovers terminal/EA heartbeats → reads snapshots → reconciles → enters `PAUSED` or `READY` only if all safety checks pass.
- Controller unavailable: existing EAs may continue already-authorised position management only while broker connection is healthy and policy allows; no new dashboard-originated commands. If the local IPC/heartbeat becomes stale, follower EAs block new opens and enter safe pause. Existing protective broker-side SL/TP remain in place.

## 9. Non-functional requirements
- Idempotent command handling; durable audit; no silent loss of execution outcome.
- Fail closed on stale data, corrupt files, account mismatch, unsupported account mode, risk uncertainty or IPC ambiguity.
- Human-readable logs with correlation IDs; secrets/passwords are never stored.
- No internet-facing listener. Future Android API binds loopback only by default, requires local pairing token and per-command confirmation.
- Performance objective: process a normal event promptly under local load; no hard latency promise because terminal polling, broker latency and market conditions vary.

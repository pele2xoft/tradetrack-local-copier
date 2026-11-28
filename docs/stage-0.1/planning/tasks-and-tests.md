# Development Breakdown and Acceptance Catalogue

## Stage 0.1 — Architecture freeze (this pack)
- [x] Freeze 5 accounts, 1 master + 4 followers.
- [x] Freeze both execution methods and manual-only auto-inclusion policy.
- [x] Freeze configurable risk modes, hedging/netting, Windows dashboard + later Android dashboard.
- [x] Define architecture, protocol, schema, risk, safety, compatibility and audit baseline.
- [ ] User review and explicit approval before implementation.

## Stage 1 — Repository and local infrastructure
1. Create clean `TradeTrack-Local-Copier/` repository; archive Claude ZIP unchanged.
2. Add `.NET 10` solution, WPF shell, dependency-injection/config/logging and SQLite migrations.
3. Implement account identity registry (login/server/terminal instance) and five-account capacity validation.
4. Implement protocol-v1 parser/serializer, checksum, atomic writer/reader, sequence and dedupe store.
5. Implement EA heartbeat discovery and local controller health panel.
6. Add unit tests for schema migration, protocol compatibility, corruption and restart recovery.

**Exit:** controller starts offline, migrates DB, validates account registry, and reads/writes protocol test fixtures without MT5 orders.

## Stage 2 — Master EA and manual-origin filter
1. Implement account binding and account-mode detection.
2. Subscribe to `OnTradeTransaction`; publish full snapshots and immutable event journal.
3. Include only manual-origin CLIENT/MOBILE/WEB positions for automatic discovery.
4. Exclude EXPERT/SIGNAL/DEALER/STOP_OUT and unknown/system reasons by default.
5. Preserve last good snapshot; publish STOPPED heartbeat on deinit.
6. Implement explicit `EXECUTE_MASTER` command path with command ID, expiry, confirmation and copier magic/tag.
7. Confirm broker position by transaction/history/position inventory before publishing eligible source.

**Exit:** manual desktop/mobile/web demo trades are detected; arbitrary EA positions are excluded; dashboard commands are separately identifiable; no source is copied twice.

## Stage 3 — One hedging follower, execution journal
1. Implement account-bound follower EA and heartbeat.
2. Implement explicit symbol map and broker capability validation.
3. Implement durable command dedupe and ACK state transitions.
4. Implement open, SL/TP modification, partial close and full close for managed positions.
5. Confirm fills and actual position identifiers/tickets; handle partial fills.
6. Add unknown-outcome reconciliation before retry.

**Exit:** one master + one hedging follower completes repeated demo open/modify/partial-close/close cycles with no unexplained duplicates or orphaned positions.

## Stage 4 — Risk engine and follower profiles
1. Implement percentage-risk using follower-side `OrderCalcProfit` and cost buffer.
2. Implement proportional, multiplier and fixed-lot modes.
3. Implement volume-step floor/under-minimum rejection, margin and `OrderCheck` validation.
4. Implement per-trade, aggregate open-risk, daily-loss, entries/day, max-position and margin utilisation limits.
5. Version risk profiles and store profile revision on each command.
6. Build independent calculator tests using known symbol/account fixtures.

**Exit:** calculations match independent reference results within defined rounding tolerance; every profile is rejected safely on missing stop, invalid tick data or margin failure.

## Stage 5 — Five accounts, netting and recovery
1. Add four follower instances and routing by account ID.
2. Add netting account detection and one-active-source-per-symbol restriction.
3. Detect external same-symbol exposure and pause conflicting symbol.
4. Add startup/reconnect inventory reconciliation, boot-ID/sequence-gap handling and manual resume.
5. Add lock lease recovery and crash-injection tests.

**Exit:** demo matrix covers 1+4 accounts, hedging and netting, disconnect/reconnect, sleep/wake, EA/controller restart, partial fill and ambiguous request outcomes.

## Stage 6 — Windows dashboard
1. Account cards and health states.
2. Position/source mapping and execution timeline.
3. Risk-profile editor with preview.
4. Manual broadcast composer with account selection and pre-trade risk confirmation.
5. Pause/resume/emergency stop and managed-only close with explicit scope.
6. Exportable audit log and diagnostic bundle.

**Exit:** all actions are audited; no control is visually enabled while system is not safe; operator can identify exactly which accounts/positions are managed.

## Stage 7 — TradeTrack Android integration
1. Add a local loopback API in controller; disabled by default.
2. Pair Android app to the Windows controller using a one-time local pairing flow/token.
3. Expose read-only status first; then explicit command endpoints with idempotency and confirmation.
4. Keep Android UI separate from existing TradeTrack trading journal functionality; no destructive refactor of the Expo app.
5. Test API unavailable/offline and token revocation.

**Exit:** Android can view status and submit explicitly authorised commands only while local controller reachable; no cloud dependency.

## Stage 8 — Release hardening
- Signed/versioned releases where practical; install/uninstall/backup/restore instructions.
- Demo soak test, log rotation, DB backup, schema migration rollback strategy.
- User manual, known limitations, broker/prop-firm rules warning.
- Live mode remains opt-in and requires a separate explicit user decision after demo acceptance.

## Test catalogue

### Source eligibility
- CLIENT, MOBILE, WEB open → included.
- EXPERT, SIGNAL, DEALER, STOP_OUT, unknown reason → excluded.
- Dashboard command → included only with valid command ID and master confirmation.
- Position closed before follower command expires → no late open.

### Protocol and durability
- Duplicate message/command → same stored outcome, no duplicate order.
- Corrupt checksum, wrong installation/channel, wrong login/server → reject.
- Missing sequence, changed boot ID, stale snapshot → reconcile and block opens.
- Crash before write, during temp write, after publish, after broker send, before ACK → restart/reconcile safely.

### Execution and risk
- Each sizing mode; all supported symbol volume steps; below-minimum and above-maximum volumes.
- Missing/invalid/too-close SL; tick data unavailable; margin failure; max risk exceeded.
- Partial fill; timeout with actual fill; rejected order; broker busy; price changed.
- Partial close and full close with exact volume step; manual close of follower copy; external follower position.

### Account mode and multi-account
- Hedging multiple positions same symbol.
- Netting one source per symbol; reject second source; reject external exposure conflict.
- One master + four followers with different brokers, currencies, contract sizes and symbol suffixes.
- One follower offline while others continue; reconnect without stale catch-up.

### Safety and reliability
- Master internet disconnect; follower disconnect; controller crash; terminal crash; Windows sleep/wake.
- Emergency stop vs pause vs managed-only close.
- Close command result unknown; verify no false “flat” status.
- 30 consecutive demo sessions with no unexplained duplicate or unmanaged close (engineering soak target, not a performance or safety guarantee).

## Release gates
- Zero open critical defects.
- All critical source eligibility, idempotency, risk, ownership and recovery tests pass.
- All five demo terminals exercised across hedging and netting cases.
- No test uses live funds.
- User reviews known limitations and explicitly authorises any move from demo to live.

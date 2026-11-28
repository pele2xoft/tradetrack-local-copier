# Safety, Failure Handling and Recovery

## 1. State model

`STOPPED`, `STARTING`, `SYNCHRONISING`, `READY`, `EXECUTING`, `PAUSED`, `DISCONNECTED`, `MANUAL_RESUME_REQUIRED`, `EMERGENCY_STOP`.

Only `READY` may accept new entries. `EXECUTING` is a transient state for an already validated command; new commands queue only if still fresh and safe. Any uncertainty, stale data, identity mismatch or sequence gap transitions to `PAUSED` or `MANUAL_RESUME_REQUIRED`.

## 2. Connectivity policy

- No internet/broker connection: no new opens, modifications or closes can be guaranteed; new entries are blocked. Broker-side SL/TP remain active.
- Master disconnected or stale: followers do not open new copies. They retain existing managed positions; no automatic flatten solely because a heartbeat disappears.
- Follower disconnected: master continues normally; that follower is marked disconnected and is not assumed copied. On reconnect, reconciliation determines whether to catch up; v1.0 default is **do not open stale missed entries**. If source already closed, no catch-up open is allowed.
- Controller disconnected: no dashboard-originated command; EAs fail closed for new entries when controller/IPC freshness expires. Existing broker-side protection remains.

## 3. Reconnect protocol

1. Verify broker connectivity, login/server, account mode, trading permissions and EA instance identity.
2. Enter `SYNCHRONISING`; block new opens.
3. Read last valid snapshot and event sequence; detect boot ID change/gaps.
4. Obtain broker open positions, pending orders and relevant recent order/deal history.
5. Compare actual managed inventory with durable mapping journal.
6. Resolve known fills, partial fills, closes and modifications; classify unknown positions.
7. Never adopt an unrecognised position as managed based on symbol/side alone.
8. Never retry an uncertain command until broker history and positions prove whether it executed.
9. Recalculate exposure/risk using current equity and market prices.
10. If all differences resolve, transition to `MANUAL_RESUME_REQUIRED`; operator reviews and resumes. Otherwise remain paused and require manual intervention.

## 4. Position ownership

By default, copier may manage only positions it opened and can correlate to a durable source/allocation ID. Manual/external positions on follower accounts are never closed or modified. For netting accounts, external exposure on a managed symbol is a conflict because the broker aggregates it into the same position; pause that symbol and require operator action.

## 5. Emergency controls

- `PAUSE NEW ENTRIES`: blocks new entries while continuing configured management of known copier positions.
- `EMERGENCY STOP`: blocks all new copier actions and disables new command acceptance. Does not automatically flatten positions.
- `CLOSE MANAGED POSITIONS`: separately confirmed command to close only copier-managed allocations; reports each account/position and awaits broker confirmation.
- `CLOSE ALL ACCOUNT POSITIONS`: not a v1.0 feature. Never implement a broad account-wide flatten by default.

No system may report “all flat” until every configured account confirms zero copier-managed positions and no relevant in-flight requests remain. Pending orders are out of v1.0 scope; if discovered unexpectedly, surface a warning and do not claim the account is flat.

## 6. Crash and file safety

- Atomic temporary-file publication; checksum and byte-count validation; ignore partial/temp files.
- Immutable event journal; retain unacknowledged events.
- Per-account lock has owner boot ID, process heartbeat and expiry; stale lock recovery requires proving owner is dead and then reconciling. No permanent global lock variable.
- SQLite transaction for command creation and state changes; backup before migration; WAL recovery tested.
- On EA/controller deinit, publish STOPPED heartbeat; do not delete last good snapshot.
- Corrupt or unsupported protocol data fails closed and is logged with message ID.

## 7. Operational safety

Initial deployment is demo-only. Live account mode remains disabled until all acceptance tests pass and the operator explicitly enables it. No credentials are stored. Windows machine should be clean, patched and scanned; install MT5 only from broker/MetaQuotes sources. Keep source, compiled EA and configuration backups. Never test close/flatten functions on a live account.

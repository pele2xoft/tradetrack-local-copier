# Local Communication Protocol v1

## 1. Transport

Use MT5 `FILE_COMMON` for same-machine terminal-to-controller interchange. Canonical root:

`%APPDATA%\\MetaQuotes\\Terminal\\Common\\Files\\TradeTrack\\v1\\`

Recommended layout:

```text
v1/<installation-id>/
  master/<account-id>/snapshot.current
  master/<account-id>/events/<sequence>.msg
  accounts/<account-id>/heartbeat.msg
  commands/<account-id>/inbox/<command-id>.msg
  commands/<account-id>/outbox/<command-id>.ack
  inventory/<account-id>/managed.snapshot
  locks/<account-id>.lock
```

The exact physical location is discovered through MT5 Common Files; software must not hardcode a user profile path. Each writer owns its directory. Controller and EA must not concurrently overwrite the same file.

## 2. Message encoding

UTF-8, one complete message per file. v1 uses a compact, documented key/value envelope with percent-escaped values; payload is a typed, versioned record. This avoids depending on a third-party JSON parser in MQL5. A future protocol version may use canonical JSON if both sides ship the same tested parser.

Required envelope fields:

| Field | Meaning |
|---|---|
| `protocol` | `1` |
| `installation_id` | Random ID created at setup |
| `channel_id` | Copier channel UUID |
| `message_id` | Unique UUID for this message |
| `message_type` | Enumerated type below |
| `sender_account_id` | Bound logical account ID or `controller` |
| `target_account_id` | Exact target or `broadcast` where allowed |
| `login` / `server` | Expected MT5 identity when account-bound |
| `boot_id` | New UUID on each EA/controller process start |
| `sequence` | Monotonic per sender boot/channel; never reused |
| `created_utc_ms` | UTC timestamp for diagnostics/freshness |
| `expires_utc_ms` | Command expiry; absent only for durable state/snapshot |
| `payload_length` | Exact byte count |
| `payload` | Typed payload |
| `checksum` | SHA-256 of canonical envelope bytes excluding checksum |

Checksum protects against corruption, not malicious local modification. Local Windows account permissions are part of the trust boundary. No password or broker credential is transmitted.

## 3. Message types

- `MASTER_SNAPSHOT`: full current eligible master positions and source revisions.
- `MASTER_EVENT`: open/update/partial-close/close for an eligible source position.
- `ACCOUNT_HEARTBEAT`: login/server, account mode, connectivity, EA state, timestamp, last processed sequence.
- `EXECUTE_MASTER`: explicit dashboard broadcast request addressed to master.
- `FOLLOWER_OPEN`: follower-specific open request derived from confirmed master source.
- `FOLLOWER_MODIFY`: SL/TP modification.
- `FOLLOWER_CLOSE`: partial/full close for logical allocation.
- `PAUSE`, `RESUME`: state-control commands with operator identity and reason.
- `RECONCILE_REQUEST`, `ACCOUNT_INVENTORY`: reconciliation handshake and copier-managed inventory.
- `ACK`, `REJECT`, `ERROR`: command outcome and diagnostic code.

## 4. Publication and atomicity

Writer sequence: write `<id>.tmp` → flush → close → validate byte count/checksum → atomic move/rename to final name. Readers ignore `.tmp`, verify protocol/version/installation/channel/target/identity/checksum/expiry, then process. Never publish a success heartbeat before the snapshot/event write has succeeded. Preserve the last valid snapshot; publish a separate stopped/offline heartbeat instead of deleting it on EA deinitialisation.

For snapshot publication, include `snapshot_revision`, `master_boot_id`, `last_event_sequence`, and `captured_utc_ms`. A snapshot is a reconciliation checkpoint, not a replacement for event history. Event files are immutable and retained until controller confirms durable ingestion; retention policy must not delete unacknowledged events.

## 5. Ordering, deduplication and acknowledgement

- Unique command ID is the idempotency key across retries and restarts.
- Sender sequence is monotonic within a boot ID. New boot ID requires snapshot reconciliation before processing later deltas.
- Receiver records message/command ID before or atomically with state transition; repeated IDs return the prior outcome and do not execute again.
- `ACK_RECEIVED` means safely persisted, not broker-filled. Separate outcomes: `ACCEPTED`, `ORDER_PLACED`, `POSITION_CONFIRMED`, `PARTIAL`, `REJECTED`, `UNKNOWN_REQUIRES_RECONCILIATION`.
- If a timeout occurs after sending, receiver/controller must query orders, deals and positions by correlation metadata before retrying. Never assume timeout means order failure.
- Out-of-order event, sequence gap, stale snapshot or boot mismatch triggers reconciliation and blocks new opens.

## 6. Command payload minimums

`EXECUTE_MASTER`: command ID, instrument, side, sizing mode/value, optional requested volume, mandatory protective SL distance/price or explicit risk override policy, TP policy, expiry, selected follower set, operator confirmation ID. Dashboard must preview risk before sending.

`FOLLOWER_OPEN`: source logical ID, source revision, follower ID, mapped symbol, side, requested calculated volume, SL/TP, risk profile revision, max permitted risk, expiry, correlation ID.

`FOLLOWER_CLOSE`: source logical ID, follower allocation ID, close fraction or volume, expected current volume/revision, reason, expiry.

## 7. Staleness defaults

Initial configurable defaults for demo validation: heartbeat stale after 5 seconds; master snapshot stale after 5 seconds for new entries; command expiry 10 seconds for market entry. These are conservative engineering defaults to be validated on target hardware and broker. Any stale state blocks new entries. Existing protective SL/TP are broker-side and remain active.

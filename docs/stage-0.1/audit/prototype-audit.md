# Claude Prototype — Source Audit Against Frozen v1.0

## 1. Audit scope and method

Reviewed the exact contents of `MT5-CopyTrader(1).zip`: `CopyMaster.mq5`, `CopyFollower.mq5`, `CloseAll.mq5`, and `README.md`. This is a static source/documentation review only. The code was not compiled in MetaEditor, executed in MT5, or connected to a broker. The README's statement that 24 simulator scenarios pass is recorded as an author claim; it was not independently verified.

## 2. Overall result

<badge>Not approved for v1.0 execution</badge>

The prototype is a useful proof-of-concept for a simple same-PC, hedging-only snapshot copier. It is not compliant with the frozen architecture and must not be deployed on a live account. It lacks the required manual-only source filter, five-account/controller model, configurable risk engine, netting support, durable command/event protocol, dashboard, and robust reconciliation. Its broad `CloseAll` script is outside the v1.0 safety model.

## 3. File-by-file findings

### `CopyMaster.mq5`

**What it does well**
- Uses MT5 Common Files for same-machine file sharing.
- Publishes on timer and `OnTradeTransaction`.
- Writes a temporary file before attempting to move it into place.
- Includes account login/server, position identifier, symbol, direction, volume, SL/TP and age in the snapshot.

**Gaps / defects**
1. **No manual-origin filter — critical.** It iterates every open position (`PositionsTotal`) and publishes all of them. The README explicitly says manual, phone and other EA trades are copied. Frozen policy requires automatic inclusion only for manual-origin CLIENT/MOBILE/WEB positions. Arbitrary EA/system positions must be excluded.
2. **Hedging-only — high.** It sets `ready=false` unless margin mode is retail hedging. Netting support is a frozen requirement.
3. **No durable event journal — high.** It republishes a full snapshot but does not preserve immutable sequenced events, acknowledgements, boot IDs or gap detection.
4. **No protocol identity/version/checksum — high.** Header has channel, login/server, ready and count but no protocol version, installation/channel UUID, message ID, boot ID, sequence, expiry or checksum.
5. **Snapshot deleted on deinit — high.** `OnDeinit` deletes the last snapshot. Frozen design preserves the last valid snapshot and publishes a stopped/offline heartbeat so followers can distinguish stale state from absent/corrupt state.
6. **Publication result ignored — high.** `FileMove` return value is not checked, yet chart status can show LIVE. The UI must not report a successful publish unless the atomic publication succeeds.
7. **No explicit controller/broadcast command path — high.** No dashboard-originated command, command ID, authentication/validation or master-side execution workflow.
8. **No position ownership boundary — high.** No logical source mapping policy to protect unrelated/manual positions on follower accounts.

### `CopyFollower.mq5`

**What it does well**
- Checks master login, terminal connection and snapshot freshness.
- Has basic symbol mapping/suffix options, max lot and max-copy controls.
- Uses `POSITION_IDENTIFIER` as a source mapping key and attempts to distinguish missing positions across multiple snapshots before closing.
- Uses broker-side order requests and checks some trade retcodes.

**Gaps / defects**
1. **Only multiplier/fixed lot — critical.** No percentage-risk sizing, proportional-to-capital mode, `OrderCalcProfit`-based sizing, hard risk budget, daily loss lock or aggregate exposure limit.
2. **Hedging-only — critical.** Explicitly rejects non-hedging follower accounts.
3. **No durable execution journal — critical.** Terminal Global Variables and in-memory arrays are not a substitute for the SQLite command/mapping ledger. Restart, timeout and uncertain fill handling are not sufficiently durable.
4. **Weak idempotency / uncertain outcomes — critical.** It sets a done key before sending, then removes it for selected failure retcodes. A timeout or ambiguous broker result can leave the system unable to distinguish “not sent” from “filled but response lost”. Reconcile orders/deals/positions before retry.
5. **No robust position confirmation — high.** It records mappings using `res.order` after `OrderSend`, without a complete transaction/history reconciliation before declaring a copy successful. `POSITION_IDENTIFIER` is related to the opening order identifier in MT5, while `POSITION_TICKET` is a distinct ticket that can change in service operations; the problem is not that these identifiers can never correspond, but that this code does not prove the mapping through confirmed broker state.
6. **No per-account identity tuple — high.** Master login is checked, but there is no robust server + terminal instance + account-mode binding and revalidation workflow.
7. **Global lock is not owner/lease based — high.** Generic `CTlock` has no account/channel namespace, owner boot ID or heartbeat lease. Timer setup failure after lock acquisition can leave the lock held until deinitialisation behaviour resolves it.
8. **No account-level aggregate risk/margin checks — high.** Max lot/copy count alone do not meet frozen risk controls.
9. **Partial close handling needs redesign — high.** Logic uses stored baseline volumes and throttling but lacks a durable confirmed allocation ledger and exact actual-fill reconciliation for every partial operation.
10. **No netting allocation model — critical.** No virtual per-source allocation ledger or conflict detection for external same-symbol exposure.
11. **No controller/dashboard command protocol — high.** It polls a plain snapshot only.
12. **No pending orders — accepted v1.0 limitation.** Prototype and v1.0 both exclude pending-order copying; this is not a blocker.
13. **Reconnect age policy differs from baseline — medium.** It has `InpMaxAgeSec` and `InpCloseMissed`; v1.0 explicitly blocks stale missed entries and requires operator-reviewed reconciliation before resume. This needs to be implemented as a defined state machine, not an input-only behaviour.

### `CloseAll.mq5`

**Critical safety mismatch:** this script closes every position on the attached account, not only copier-managed positions. It uses asynchronous close requests and up to three timed rounds but does not durably track each request to confirmed outcome. It also warns that pending orders remain. Frozen v1.0 excludes broad account-wide flattening; the replacement must close only positively identified copier-managed allocations, with explicit account scope and per-position confirmation. Do not use this script on a live account.

### `README.md`

The README accurately discloses that the source is not compiled or broker-tested and recommends demo use. It describes only hedging accounts and multiplier/fixed-lot sizing, and says all master trades including other EAs are copied. It claims 24 simulator scenarios pass, but provides no simulator source/results in the ZIP, so that claim cannot be independently validated from the supplied files. The instructions also do not satisfy the five-account, controller, risk-profile, netting or dashboard requirements.

## 4. Priority defect register

| ID | Severity | Finding | Required disposition |
|---|---|---|---|
| AUD-001 | Critical | Master copies all positions, not manual-only | Implement origin filter; unit-test CLIENT/MOBILE/WEB inclusion and EA/system exclusion |
| AUD-002 | Critical | No percentage risk / hard risk engine | Implement risk module and independent calculation tests |
| AUD-003 | Critical | Hedging-only | Implement netting guard/allocation model with v1.0 single-source-per-symbol restriction |
| AUD-004 | Critical | Ambiguous order outcome can be retried/marked incorrectly | Durable idempotency journal + broker reconciliation before retry |
| AUD-005 | Critical | CloseAll closes unrelated positions | Remove from v1.0 or replace with managed-only close workflow |
| AUD-006 | High | Snapshot-only protocol lacks IDs, sequence, checksum and journal | Implement protocol-v1 envelope, event journal, snapshots and ACKs |
| AUD-007 | High | Snapshot deleted on master EA deinit | Publish STOPPED heartbeat; preserve last valid snapshot |
| AUD-008 | High | FileMove result ignored while UI may say LIVE | Verify write/flush/move and only then publish healthy status |
| AUD-009 | High | Global lock has no lease/owner identity | Replace with per-account owner/boot/heartbeat lock |
| AUD-010 | High | Partial closes/mapping not durably reconciled | Persist allocations and actual confirmed volumes/tickets/identifiers |
| AUD-011 | High | No controller or dashboard command channel | Implement local controller, command inbox/outbox and audit |
| AUD-012 | High | No external-position conflict protection for netting | Detect and pause symbol on unmanaged exposure |
| AUD-013 | Medium | README test claims not independently evidenced | Obtain simulator and reproducible test output or mark unverified |

## 5. Reuse decision

Reuse concepts, not the current implementation: Common Files transport, timer + `OnTradeTransaction` detection, symbol mapping as a configurable feature, max-copy safeguards, and two-snapshot missing-position confirmation may inform the rewrite. Do not extend the prototype in place as the v1.0 core. Preserve it unchanged under `archive/claude-prototype/` for reference; implement against the frozen protocol and test suite in a clean project structure.

## 6. Audit conclusion

No source files were modified. No executable was produced. The prototype is **not live-safe and not Stage 1-ready**. Stage 1 should begin with the new protocol/controller skeleton and MQL5 adapter design, then replace the snapshot-only logic incrementally under demo-account tests.

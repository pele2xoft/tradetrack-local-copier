# Stage 0.2 — Validation and Go/No-Go Gates

## Goal
Resolve platform, hosting, source classification and security questions before writing production code.

## Gate 1 — Approve manual trade origin detection design (no code in Stage 0.2)
- Use the official `POSITION_REASON`, historical `ORDER_REASON` and `DEAL_REASON` definitions to classify desktop (`CLIENT`), mobile (`MOBILE`), web (`WEB`) and Expert/script (`EXPERT`) origins; use magic number only as corroborating metadata.
- Define the test matrix for MT5 desktop manual, MT5 Android manual, MT5 web manual, another EA, pending-order activation, partial fills, partial close, reversal, SL/TP modification and copied trades.
- Define how the opening order/deal is linked to the logical position across hedging and netting accounts.
- If source evidence is missing or conflicting, policy is fail closed: do not copy ambiguous trade.
- No diagnostic EA or production code is written in Stage 0.2. Demo verification becomes the first non-trading implementation test after the Stage 0.2 architecture is approved.
- Acceptance: signed-off decision table grounded in official MQL5 property definitions, with the remaining demo test explicitly scheduled before any order-execution code. No live trading.

## Gate 2 — Cloudflare technical spike (non-trading)
- Deploy a static PWA test page to Pages.
- Deploy a minimal Worker API with device pairing mock, health endpoint, short-lived command envelope and status update.
- Test Android Chrome installability, offline/stale display, reconnect, token revocation, quota/error handling and API latency from Uganda.
- Do not connect MT5 or place orders.
- Acceptance: PWA usable on Android; API can be disabled without compromising local journal; no secret stored in browser local storage beyond a carefully scoped session token.

## Gate 3 — Firebase alternative check
- Deploy the same static PWA and compare HTTPS, preview deployments, auth and database options.
- Record exact Spark/Blaze requirements, quotas, data export/backup and behaviour when quota is exceeded.
- Acceptance: a documented cost/operational comparison; no billing plan change without explicit owner approval.

## Gate 4 — Local agent feasibility
- Confirm supported Windows service/runtime options, process supervision, auto-start, secure local storage and SQLite durability.
- Confirm MT5 terminal instances can run side-by-side for one master plus four followers with separate data folders and account identities.
- Measure resource usage and restart/recovery behaviour on the actual development PC.
- Acceptance: five-terminal demo setup starts, identifies accounts and reports heartbeat; no order submission.

## Gate 5 — Broker/prop-firm rules
- Check each firm's written rules on EAs, trade copiers, cross-account copying, VPS, IP/location changes and simultaneous accounts.
- Obtain written clarification where rules are ambiguous.
- Acceptance: compatibility matrix per firm/account. A technical capability is not permission to use it.

## Gate 6 — Safety design review
- Threat-model review, command TTL, idempotency, uncertain outcome reconciliation, risk caps, account identity and netting restrictions.
- Confirm local SQLite is authoritative and cloud command queue cannot create duplicate trades.
- Acceptance: independent review by a second agent/person and all critical issues closed.

## Exit criteria for Stage 0.2
1. Manual-origin classification design is documented from official MQL5 properties; a non-trading demo verification task is scheduled before execution code.
2. PWA hosting/control-plane candidate selected with free-tier failure modes understood.
3. Local execution host and five-terminal feasibility demonstrated without placing orders.
4. Broker/prop-firm rule matrix completed for intended accounts.
5. API contract, threat model and multi-agent rules approved.
6. Owner explicitly approves Stage 1 implementation.

Until all exit criteria pass, do not write production trading code, connect live accounts or enable live trading. Research notes, architecture documents and isolated non-trading prototypes are allowed.

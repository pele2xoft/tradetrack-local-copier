# Revised Architecture — Android-first UX, local-first execution

## 1. Architecture principle

Separate the user interface, cloud control plane and trading execution plane. Android/PWA is the preferred control surface. The MT5 execution plane is an independent local service initially hosted on Windows. Cloud services may relay commands and status but cannot place MT5 trades themselves.

## 2. Logical components

1. **TradeTrack PWA** — responsive installable web app; Android-first layout; account cards, master/follower status, risk settings, command confirmation, event timeline and audit views.
2. **Optional Expo Android shell** — future integration with the existing TradeTrack Expo application. It must consume the same documented API as the PWA; it must not implement a second trading/risk engine.
3. **Cloud Control Plane (optional)** — user authentication, device registration, settings sync, short-lived command inbox/outbox, push notifications and status relay. Candidate: Cloudflare Pages + Workers; Firebase is an alternative.
4. **Local Copier Agent** — Windows service/process; outbound authenticated connection to cloud control plane; local API for LAN/local-only mode; command validation; state monitoring; orchestration.
5. **Local SQLite** — authoritative journal for execution attempts, account mappings, acknowledgements, risk snapshots, reconciliation and audit records. Backups and migrations required.
6. **MT5 Master EA** — observes eligible manual-origin positions and publishes events/snapshots; receives explicit dashboard-originated execution instructions only through the agent.
7. **MT5 Follower EA(s)** — performs follower-side order execution and modification/close actions; one instance per follower terminal/account.
8. **Risk Engine** — computes per-follower volume using configurable mode and broker contract metadata; validates caps, margin and stop-loss conditions.
9. **Reconciliation Engine** — compares expected logical positions against actual MT5 positions/orders/deals after startup, disconnects, timeouts and terminal restarts.

## 3. Data flow: manual master trade

1. User opens a trade manually in MT5 Android, web or desktop on the master account.
2. Broker records the position; the Windows master terminal connected to the same account receives the updated account state.
3. Master EA determines whether the position is eligible under MANUAL inclusion policy. Arbitrary EA-generated positions are excluded.
4. Master EA publishes an event and full snapshot to the Local Copier Agent.
5. Agent records source event, validates account identity, freshness, risk policy and follower eligibility.
6. Risk Engine computes each follower's requested volume independently.
7. Follower EA submits an order and returns request/transaction/position details.
8. Agent confirms actual position state, persists mapping and exposes results to PWA.

**Manual-source classification:** MQL5 exposes `POSITION_REASON` and historical `ORDER_REASON` / `DEAL_REASON` values that distinguish desktop (`CLIENT`), mobile, web and Expert Advisor/script (`EXPERT`) origins. The master EA should classify the opening order/deal for each logical position using these authoritative origin fields, not rely on magic number alone. A position is eligible only when its opening source is a manual client/mobile/web action. Subsequent SL/TP exits and modifications must be treated as lifecycle events for an already-eligible position, not as new manual entries. Pending-order activation, partial fills, netting reversals and broker-specific history behaviour still require demo verification. If source evidence conflicts or is missing, reject/hold for review; never guess. See the official MQL5 position, order and deal property references.

## 4. Data flow: dashboard broadcast

1. User selects master and target follower accounts, risk profile and symbol/side/SL/TP details in PWA.
2. PWA submits an authenticated command with idempotency key, expiry and explicit confirmation.
3. Cloud control plane queues a short-lived command, or local API receives it in local-only mode.
4. Local agent verifies the user/device, command signature, expiry, account identity, risk limits and current system state.
5. If configured to execute on master first, master EA executes and the resulting confirmed master position becomes the canonical source event. Followers then copy that event. If command targets selected accounts directly, each execution is an explicitly separate allocation with its own confirmation and mapping.
6. Results and audit records are returned to PWA.

No dashboard broadcast may bypass the same risk engine, deduplication and reconciliation used for manual copying.

## 5. Deployment architecture

### Preferred: hosted PWA + optional cloud relay + local Windows execution host
- Cloudflare Pages hosts static PWA.
- Cloudflare Worker provides lightweight API/command relay.
- Durable cloud state is limited to user/device config, short-lived command envelopes and status summaries.
- Local agent initiates outbound TLS connections; do not require public inbound ports at home.
- SQLite on local host is authoritative for trade execution history.

### Fallback: Firebase
- Firebase Hosting serves PWA.
- Firebase Authentication and Firestore may support identity/config/status if their plan limits are acceptable.
- Functions and other Google Cloud services must be checked against exact billing plan before selection.

### Local-only fallback
- Local PWA/API and SQLite on Windows host; phone connects over trusted LAN or private VPN.
- Cloud provider outage has no effect on local execution, provided local terminal connections remain healthy.

## 6. State and health model

Maintain separate state machines:
- Dashboard: ONLINE / OFFLINE / AUTH_EXPIRED.
- Cloud control plane: HEALTHY / DEGRADED / QUOTA_BLOCKED / UNREACHABLE.
- Local agent: STOPPED / STARTING / SYNCHRONISING / READY / PAUSED / DISCONNECTED / ERROR.
- Each MT5 terminal/account: CONNECTED / DISCONNECTED / TRADE_DISABLED / IDENTITY_MISMATCH / UNKNOWN.
- Each execution: NEW / VALIDATING / SUBMITTED / ACKNOWLEDGED / POSITION_CONFIRMED / MAPPED / RECONCILIATION_REQUIRED / REJECTED / EXPIRED / UNKNOWN_OUTCOME.

The PWA must never show a single green "online" state if any required execution dependency is offline or stale.

## 7. Platform-independent boundaries

The PWA must not know MQL5 implementation details. The MQL5 EAs must not depend on React/Expo/Firebase/Cloudflare. The Local Agent owns the adapter boundary and maps the stable domain protocol to terminal-specific execution. The risk engine and trade lifecycle rules should be testable without MT5 through interfaces and deterministic fixtures.

## 8. Existing TradeTrack project

Preserve `TradeTrack_Free_v1.0/tradetrack_free`. Do not replace or restructure it until a codebase assessment identifies the current app architecture, navigation, persistence and build constraints. First implement API contracts and a minimal PWA proof of concept in a separate branch/workspace. Later decide whether the PWA becomes the app's web target, whether Expo consumes the same backend, or both. No destructive migration without explicit approval.

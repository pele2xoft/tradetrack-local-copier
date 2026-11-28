# Platform and Hosting Feasibility

## 1. Executive conclusion

A full MT5 Expert Advisor copier cannot be hosted solely inside the official MT5 Android app or MT5 Web Terminal. MetaTrader's mobile documentation describes trading, charts, indicators, orders and account history; it does not provide an EA runtime. Broker support documentation explicitly states that EAs cannot run in MT5 Android. Therefore, Android should be treated as a control and monitoring surface, not the v1.0 MT5 execution runtime.

A responsive PWA is feasible as the preferred user interface. It can be installed on Android and opened in desktop browsers. It communicates with a separately running execution host. The host initially runs Windows MT5 terminals and copier EAs. The user may open the master trade from Android MT5; the same master account's desktop terminal observes the broker-side position and relays it to followers, provided the desktop terminal and copier are running and connected.

Free cloud platforms can host the static PWA and lightweight coordination API. They cannot replace the MT5 terminal/EA execution host. This hybrid model is the strongest no-mandatory-subscription option identified for v1.0.

## 2. Platform matrix

| Platform | User interface | MT5 EA runtime | v1.0 role |
|---|---|---|---|
| MT5 Android | Yes | No official EA runtime | Manual master trading, account observation |
| MT5 Web Terminal | Yes | No user EA runtime | Manual master trading, account observation |
| TradeTrack PWA on Android | Yes | No | Main copier dashboard and remote controls |
| TradeTrack PWA on desktop browser | Yes | No | Alternative dashboard |
| Windows MT5 desktop | Yes | Yes | Initial execution host |
| Linux + Wine/compatibility layer | Potentially, with operational caveats | Not selected for v1.0 | Future research only |
| Native broker API | Depends on broker | Could replace MT5 EA bridge if officially supported | Future option, broker-by-broker verification |

## 3. Hosting-provider comparison (checked 29 November 2026)

### Cloudflare Pages + Workers
- Pages is a strong candidate for static PWA hosting and HTTPS delivery.
- Workers Free currently documents 100,000 requests/day, 10 ms CPU per HTTP request and 128 MB memory.
- Suitable for lightweight authentication-aware API endpoints, command validation, status reads and relay metadata.
- Not suitable for running a persistent MT5 terminal, a continuously executing EA, or an always-on stateful trade engine.
- Worker execution can be interrupted/restarted; API design must be stateless/idempotent and backed by durable storage where needed.
- D1/other storage quotas and retention/backup requirements must be validated before selecting it as a durable system of record.

### Firebase
- Firebase Hosting supports production-grade static sites and PWAs with HTTPS/CDN.
- Spark offers no-cost quotas for selected services including Hosting, Authentication options and Firestore.
- Quota exhaustion can shut off the affected service until the next billing cycle. Some Google Cloud services require Blaze/billing-enabled projects.
- Good alternative for PWA hosting and user authentication; do not assume all backend functions are available without billing configuration.
- Firebase is not an MT5 EA runtime.

### Render Free
- Free web services spin down after 15 minutes without inbound traffic and take about a minute to wake.
- Free web-service filesystem is ephemeral; local SQLite data is lost on restart, redeploy or spin-down.
- Free PostgreSQL expires after 30 days.
- Render explicitly says free instances are not for production applications.
- Suitable for prototypes, preview APIs and short-lived integration tests; rejected as a live execution coordinator or durable journal.

### Recommendation
- Preferred candidate for the first PWA/control-plane technical spike: Cloudflare Pages + Workers.
- Alternative candidate: Firebase Hosting + supported Firebase services, after confirming exact plan and billing constraints.
- Render Free: development/demo only.
- Local SQLite on the execution host remains the authoritative execution journal. Cloud storage, if used, is a secondary command/status relay and must never be the sole record needed to decide whether an order has already been placed.

## 4. Three deployment modes

### Mode A — Local-only (no cloud dependency)
- PWA served locally by the execution host, or installed and connected over the local network.
- Local API, SQLite journal and MT5 terminals run on one Windows host.
- Works only while the host and network are available.
- Remote access requires a private, authenticated network path; do not expose the API publicly.

### Mode B — Cloud-hosted PWA/control plane + local execution agent (recommended)
- Static PWA hosted on Cloudflare Pages or Firebase Hosting.
- Lightweight cloud API stores user settings and short-lived, signed commands/status metadata.
- Local Windows agent maintains an outbound authenticated HTTPS/WebSocket/polling connection; no inbound home-router port forwarding is required.
- MT5 EAs and local execution service remain on the Windows host.
- Cloud outage: local agent must pause dashboard-originated commands and mark remote state stale. Manual master-copying may continue only if the local master/follower bridge is independently healthy and policy permits; this behaviour must be configured and tested. No stale remote entry command may execute after recovery.
- Local host outage: no MT5 copying occurs, even if the PWA remains available.

### Mode C — Remote Windows execution host
- A Windows VM/VPS runs MT5 terminals and EAs; dashboard remains Android/PWA.
- Technically viable, but reliable always-on Windows compute is generally not a free-tier assumption. No mandatory paid VPS is accepted for v1.0.
- Future opt-in deployment only after costs, broker terms, region/latency and credential security are assessed.

## 5. Internet/disconnection behaviour

The project is internet-dependent for broker trading. If the MT5 execution host loses broker connectivity, it must not submit new entries. On reconnection it must reconcile positions, orders, deals and copier mappings before accepting new entries. Commands must carry creation time, expiry, unique ID and target account. Expired open commands are discarded, not replayed. Protective close/modify commands require their own bounded policy and reconciliation; they must not be blindly replayed either.

A cloud dashboard being online does not mean the execution host is online. The UI must display separate statuses for dashboard/cloud, local agent, master terminal, each follower terminal and broker connection.

## 6. Broker/prop-firm compatibility gate

Before any live deployment, verify each firm's terms for EAs, trade copying, account-to-account copying, third-party signal/copy services, VPS/IP/location changes, simultaneous accounts, and trade execution methods. A broker API is not assumed to exist or be permitted. Use demo accounts for technical validation.

## 7. Manual-origin detection in MQL5

MQL5 exposes source-reason properties for positions, orders and deals. The documented values distinguish desktop terminal (`CLIENT`), mobile (`MOBILE`), web (`WEB`) and MQL5 program/EA/script (`EXPERT`) origins. This is a strong technical basis for the MANUAL-only policy. Implementation should classify the opening order/deal and preserve that eligibility for the lifetime of the logical position; SL/TP-triggered exit deals are lifecycle events, not new entries. Demo tests remain necessary for pending-order activation, partial fills, netting reversals and broker-specific history behaviour.

## 8. Sources

- MQL5 Position Properties: https://www.mql5.com/en/docs/constants/tradingconstants/positionproperties
- MQL5 Order Properties: https://www.mql5.com/en/docs/constants/tradingconstants/orderproperties
- MQL5 Deal Properties: https://www.mql5.com/en/docs/constants/tradingconstants/dealproperties
- MetaTrader 5 Mobile Trading: https://www.metatrader5.com/en/terminal/help/mobile_trading
- MetaTrader 5 Android Getting Started: https://www.metatrader5.com/en/mobile-trading/android/help/getting_started
- Axi support: Android MT5 cannot run Expert Advisors: https://dfsasupport.axi.com/en-US/axidfsa--axicorp-prod/article/SqABp3gt-can-i-use-indicators-and-expert-advisors-on-the-android-mt5-app
- Cloudflare Workers limits: https://developers.cloudflare.com/workers/platform/limits/
- Cloudflare Pages limits: https://developers.cloudflare.com/pages/platform/limits/
- Firebase pricing plans: https://firebase.google.com/docs/projects/billing/firebase-pricing-plans
- Firebase Hosting: https://firebase.google.com/docs/hosting/
- Render free services: https://render.com/docs/free

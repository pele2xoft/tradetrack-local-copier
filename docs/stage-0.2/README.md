# TradeTrack Local Copier v1.0 — Stage 0.2

**Status:** Feasibility review and revised architecture proposal. Not yet authorised for production coding or live trading.

## Product priorities
1. Android is the preferred user experience.
2. A responsive PWA/web dashboard is the first cross-platform delivery target if native Android cannot directly host MT5 execution.
3. Windows is the initial MT5 execution host, not the preferred day-to-day interface.
4. Cloud free tiers may host the dashboard and non-critical control plane; they must not be treated as an MT5 execution host.
5. No cloud/VPS subscription is mandatory for v1.0. Any free cloud dependency must fail closed.

## Frozen functional requirements carried from Stage 0.1
- Five MT5 accounts maximum: one master and four followers.
- Master inclusion policy: MANUAL trades only (manual desktop/mobile/web orders; exclude arbitrary EA-generated positions).
- Both execution workflows: copy eligible manual master trades; and explicit dashboard-originated broadcast commands routed through the authorised execution host.
- Configurable risk sizing per follower.
- Hedging and netting account support, with explicit netting allocation restrictions.
- Local-first durable execution journal and reconciliation.
- No duplicate order submission after an uncertain acknowledgement.
- Do not copy stale queued entry commands after reconnection.

## Contents
- `research/platform-feasibility.md` — Android, PWA, Windows and hosting feasibility.
- `architecture/revised-architecture.md` — recommended hybrid architecture and deployment modes.
- `api/control-plane-api.md` — proposed dashboard-to-local-agent protocol.
- `security/threat-model.md` — trust boundaries, authentication and fail-safe requirements.
- `agents/multi-agent-handbook.md` — shared repository and agent workflow rules.
- `decisions/ADR-001-platform-and-hosting.md` — proposed architecture decision.
- `planning/stage-0.2-gates.md` — validation tasks and go/no-go criteria before coding.

## Important status note
Stage 0.2 resolves the product direction provisionally. It does not certify a cloud provider's uptime, guarantee free-tier availability, or prove broker/prop-firm compatibility. A small non-trading technical spike and broker rule checks are required before implementation approval.

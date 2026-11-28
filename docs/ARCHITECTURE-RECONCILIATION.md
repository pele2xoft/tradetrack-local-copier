# Stage 0.1 / Stage 0.2 reconciliation

This note is a repository-level orientation document. It does not replace, edit, or claim to be part of the original supplied stage documents.

## Current interpretation

Stage 0.2 is a feasibility review and revised architecture proposal. Its README says the following requirements are carried forward from Stage 0.1: five-account capacity, manual-only automatic inclusion, both execution workflows, configurable follower risk, hedging/netting support with restrictions, a local durable journal, no duplicate submission after uncertain acknowledgement, and no stale entry replay after reconnect. These remain the working baseline, subject to Stage 0.2 acceptance gates.

## Differences and potentially outdated decisions

| Topic | Stage 0.1 material | Stage 0.2 material | Working interpretation |
|---|---|---|---|
| User interface and hosting | Describes a Windows service and WPF dashboard, with a later authenticated loopback API to the existing Android app. | Selects an Android-first responsive PWA, with optional cloud relay and Windows as the execution host; the existing Expo app is preserved pending assessment. | Stage 0.2 is the current direction for UX. WPF is retained as historical Stage 0.1 context, not an approved replacement for the PWA. No Expo migration is authorised. |
| Controller runtime | Specifies `.NET 10 LTS`, Windows service/process, local SQLite and MT5 Common Files IPC. | Keeps a Windows Local Copier Agent and local SQLite but leaves implementation/runtime details for feasibility validation. | Windows local agent, SQLite authority and MT5 EA boundary remain; runtime choice requires a later approved decision. |
| Network/API boundary | Future Android API is loopback-only by default, with pairing and per-command confirmation. | Defines a draft HTTPS/cloud or local API, outbound agent connection, device pairing, expiry and idempotency. | The Stage 0.2 API is a draft extension, not permission to deploy a cloud control plane. Local-only operation and fail-closed behaviour remain mandatory. |
| Dashboard-originated broadcast | Commands are sent through the master EA; the confirmed master position becomes an eligible source before followers copy it. | Allows master-first execution or explicitly separate direct allocations, each with confirmation and mapping. | Master-first remains the safer default pending an approved ADR or implementation decision. Any direct allocation must use the same risk, deduplication, audit and reconciliation controls. |
| Pending orders | Stage 0.1 v1.0 scope excludes pending-order copying and says unexpected pending orders must be surfaced. | Stage 0.2 gates include testing pending-order activation and related source classification. | Pending-order copying remains out of v1.0. Testing activation is a validation exercise, not a scope expansion. |
| Netting | At most one active source allocation per symbol per netting follower; conflicting external exposure pauses the symbol. | Repeats the restriction and calls for explicit allocation policy before aggregation. | The stricter one-source-per-symbol default remains in force; no silent aggregation. |
| Cloud providers | Stage 0.1 assumes local execution and no internet-facing listener. | Names Cloudflare Pages + Workers as a candidate and Firebase as an alternative; Render Free is prototype-only. | These are feasibility candidates only. Provider limits, outage handling, costs, terms and data durability must be validated before selection. |
| Source classification | Requires manual `CLIENT`, `MOBILE`, `WEB` origin and excludes arbitrary EA/signal/system positions. | Adds a formal Stage 0.2 gate to verify `POSITION_REASON`, `ORDER_REASON` and `DEAL_REASON` behaviour through official definitions and demo tests. | Manual-origin filtering is a critical unresolved validation gate. Missing or conflicting evidence must fail closed. |

## Open gates before implementation

Use `docs/stage-0.2/planning/stage-0.2-gates.md` as the authoritative checklist. In particular, the project still needs non-trading platform tests, Windows five-terminal feasibility, broker/prop-firm rule matrices, manual-origin demo verification, security review, and explicit owner approval of Stage 1. Until then, this repository remains documentation and architecture preparation only.

# TradeTrack Local Copier

TradeTrack Local Copier is a local-first MT5 multi-account trade copier with an Android-first PWA dashboard, configurable follower risk, and safety-focused local execution. The initial execution host is Windows running locally installed MT5 terminals; the dashboard is intended to be usable from Android and desktop browsers.

> **Current status:** Documentation and architecture preparation only. This repository is not authorised for production trading code, live-account use, or replacement of the existing TradeTrack Expo application.

## Product boundaries

The intended v1.0 shape is one master and up to four followers. Eligible manual-origin master trades may be copied to followers after source classification, account validation, risk checks, and broker-side confirmation. The system is not a trade-signal generator, hosted broker bridge, guarantee of identical fills, or substitute for broker/prop-firm permission.

The execution plane remains local-first:

```text
Android-first PWA / existing app (dashboard and control surface)
                         |
          optional authenticated cloud relay
                         |
       Windows Local Copier Agent + local SQLite journal
                         |
       MT5 terminals and account-bound Master/Follower EAs
                         |
                    Broker servers
```

The local Windows agent and SQLite journal are authoritative for execution state. Cloud services, if later approved, are optional control/status relays and must not become the sole trade journal or execution host. MT5 EAs are the only components permitted to submit orders to their bound accounts.

## Critical validation gates

Before any production implementation or live trading, the project must validate:

- manual trade-origin filtering using authoritative MT5 order/deal/position reason data, with ambiguous origin rejected;
- hedging and netting behaviour, including the default netting restriction against conflicting same-symbol exposure;
- follower-side risk sizing, hard caps, margin and broker symbol constraints;
- idempotency, timeout classification, durable journaling, reconciliation and execution recovery;
- Windows multi-terminal feasibility and restart behaviour;
- Android/PWA usability and cloud outage/offline behaviour;
- each broker or prop firm's written rules for EAs, copying, VPS/IP changes, and simultaneous accounts.

Use demo accounts only during technical validation. Live trading is disabled by default and requires explicit owner approval after all gates pass.

## Repository contents

- [`docs/stage-0.1/`](docs/stage-0.1/) — original Stage 0.1 protocol, architecture, compatibility, risk, safety, database, audit, planning, and README files.
- [`docs/stage-0.2/`](docs/stage-0.2/) — original Stage 0.2 feasibility review, revised architecture, API, threat model, ADR, gates, agent handbook, and README files.
- [`docs/ARCHITECTURE-RECONCILIATION.md`](docs/ARCHITECTURE-RECONCILIATION.md) — identified differences and current interpretation; it does not silently rewrite either stage.
- [`reference/source-archives/`](reference/source-archives/) — byte-preserved source ZIPs supplied for this setup.
- [`reference/claude-prototype/`](reference/claude-prototype/) — reserved for the earlier Claude prototype archive, which was not supplied in this task.
- [`AGENTS.md`](AGENTS.md) — rules for future AI coding agents.
- [`CONTRIBUTING.md`](CONTRIBUTING.md) — branch, pull-request, and review workflow.

## Development restriction

Until Stage 0.2 exit criteria are explicitly accepted, work is limited to documentation, research, architecture review, non-trading experiments, test fixtures, and planning. Do not start production coding, connect live accounts, submit orders, enable live trading, or merge changes that replace or restructure the existing TradeTrack Expo application. Any approved future implementation must be additive and use documented API contracts and review gates.

## Source provenance

This repository setup was performed from the supplied Stage 0.1 and Stage 0.2 ZIP archives. Their original files are preserved under their respective stage directories and the original ZIPs are retained under `reference/source-archives/`. The requested `MT5-CopyTrader(1).zip` archive was not available, so no Claude prototype source or documentation has been invented or represented as present.

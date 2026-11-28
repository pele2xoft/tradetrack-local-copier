# Security and Safety Threat Model

## Assets
- Broker/prop-firm credentials and terminal sessions.
- Authority to open, modify and close positions.
- Account identity, balance/equity and trading history.
- Risk profiles, symbol mappings and position mappings.
- Local execution journal and audit trail.
- Device credentials and cloud control-plane tokens.

## Trust boundaries
1. Android/PWA browser to cloud API.
2. Cloud API/queue to Local Agent.
3. Local Agent to MT5 terminals/EAs.
4. MT5 terminal to broker/prop-firm server.
5. Agent source repository and multi-agent development environment.

## Principal threats and controls

| Threat | Required control |
|---|---|
| Stolen phone/session | Short-lived tokens, device revocation, optional PIN/biometric gate for sensitive actions, no stored broker password |
| Forged/replayed command | TLS, device-bound credentials, signed command envelope, idempotency key, nonce, expiry and replay cache |
| Cloud provider outage/quota | Fail closed for remote commands; local journal; no stale open-command replay |
| Local host offline | Display offline; no copying; reconcile before resuming |
| Duplicate/uncertain order | Persist intent before submit; inspect order/deal/position history before retry |
| EA-generated master trade copied accidentally | Manual-origin verification using order/deal reason and magic/history; ambiguous source rejected |
| Wrong account connected | Verify login, server, account mode and expected account fingerprint before every execution session |
| Risk config tampering | Role checks, bounds, audit trail, explicit confirmation for increases |
| Malware on execution PC | Least privilege, trusted installers, OS updates, Defender/endpoint scan, separate Windows user where practical, no agent with unnecessary admin rights |
| Compromised agent/developer | Protected main branch, signed releases, review gates, no production secrets in agent context, reproducible builds |
| Database corruption | Transactional SQLite writes, WAL where appropriate, backups, integrity checks and recovery drills |
| Netting conflict | One source allocation per symbol by default; reject conflicting SL/TP; no silent aggregation |
| Emergency flatten mis-scope | Managed-position-only default; explicit account scope and confirmation; verify all positions and pending orders |

## Non-negotiable safety properties
- No new entry while broker connection is unavailable or stale.
- No new entry when account identity or trading permission is uncertain.
- No new entry while reconciliation is incomplete.
- Manual-only inclusion is enforced at the source EA and independently checked by the agent.
- No order is considered successful until actual broker-side position/order state is verified.
- A timeout is UNKNOWN_OUTCOME, not FAILED.
- No automatic retry of an uncertain order until history reconciliation proves no order was created.
- Open commands expire; they are not executed late after reconnect.
- Dashboard/cloud health and execution-host health are separate.
- Emergency pause and emergency flatten are different actions.
- The system must never claim all accounts are flat without verifying managed positions and relevant pending orders on each account.

## Operational safety
- Demo accounts only during development and acceptance testing.
- Live trading disabled by default in every new installation.
- First-run account pairing requires manual confirmation of account login/server and account type.
- Hard caps for per-trade risk, daily loss, open positions and aggregate exposure must be configurable and validated server-side/local-agent-side.
- The copier cannot override a broker's trading restrictions or a prop firm's terms.

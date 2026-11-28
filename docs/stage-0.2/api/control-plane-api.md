# Control Plane API — Draft v0.1

## 1. Purpose and boundaries

This API connects the Android/PWA dashboard to the Local Copier Agent. It is not a broker API and does not directly send orders to MT5. The Local Agent remains the policy enforcement point and local SQLite remains the authoritative execution journal.

## 2. Transport

- HTTPS REST for authentication, configuration, commands and history queries.
- WebSocket or server-sent events may be used for live status updates, but polling fallback is mandatory.
- Local-only mode uses the same logical endpoints over a loopback/LAN API protected by device pairing and TLS/private-network controls.
- Cloud-to-agent connection is outbound from the agent. No inbound home-router port forwarding.
- JSON UTF-8, explicit schema version and strict validation.

## 3. Common envelope

```json
{
  "schema_version": "1.0",
  "message_id": "uuid",
  "idempotency_key": "uuid",
  "created_at": "RFC3339 timestamp",
  "expires_at": "RFC3339 timestamp",
  "installation_id": "opaque-id",
  "device_id": "opaque-id",
  "correlation_id": "uuid",
  "payload": {}
}
```

Server and local agent must reject unsupported schema versions, invalid signatures, expired commands, duplicate IDs with mismatched payloads, malformed values and unknown account IDs.

## 4. Proposed endpoints

- `POST /v1/devices/pair` — pair a new PWA/device with local agent or account.
- `POST /v1/devices/revoke` — revoke a device token/session.
- `GET /v1/system/status` — aggregated health, with per-layer timestamps.
- `GET /v1/accounts` — registered accounts; redact login identifiers where possible.
- `POST /v1/accounts/{id}/heartbeat` — local agent publishes account health.
- `GET /v1/risk-profiles` / `PUT /v1/risk-profiles/{id}` — manage configurable risk profiles.
- `POST /v1/commands` — create an authorised, expiring command.
- `GET /v1/commands/next` — local agent retrieves next eligible command.
- `POST /v1/commands/{id}/ack` — local agent acknowledges receipt/validation.
- `POST /v1/commands/{id}/result` — publish final or intermediate result.
- `GET /v1/events?cursor=...` — retrieve status/audit events.
- `POST /v1/system/pause` and `POST /v1/system/resume` — state changes requiring role/confirmation checks.

## 5. Command schema

Allowed v1.0 command types:
- `BROADCAST_OPEN`
- `CLOSE_LOGICAL_POSITION`
- `MODIFY_PROTECTION`
- `PAUSE_ENTRIES`
- `RESUME_ENTRIES`
- `RECONCILE`

Every command contains `command_id`, `command_type`, `master_account_id`, `target_account_ids`, `logical_position_id` when applicable, `symbol`, `side`, `volume_policy`, `stop_loss`, `take_profit`, `risk_profile_id`, `created_at`, `expires_at`, `requested_by`, `confirmation_nonce`, `reason` and `schema_version` as applicable.

Open commands have a short configurable TTL. If expired before the Local Agent validates them, mark EXPIRED and never execute. The agent must check expiry again immediately before submission. A retry with the same idempotency key returns the original command result; it must not create a second trade.

## 6. Command lifecycle

`CREATED -> QUEUED -> DELIVERED -> VALIDATING -> ACCEPTED -> SUBMITTED -> POSITION_CONFIRMED -> COMPLETED`

Terminal/exception states: `REJECTED`, `EXPIRED`, `CANCELLED`, `UNKNOWN_OUTCOME`, `RECONCILIATION_REQUIRED`, `PARTIALLY_COMPLETED`.

A transport acknowledgement is not an execution acknowledgement. `COMPLETED` requires verified account state and persisted mappings. `UNKNOWN_OUTCOME` blocks automatic resubmission until reconciliation.

## 7. Security

- OIDC-based user login or equivalent managed authentication.
- Short-lived access tokens; refresh-token rotation; device revocation.
- Local agent uses a device-specific credential, not a shared hard-coded API key.
- Commands authenticated and integrity-protected; use TLS in transit.
- Never transmit MT5 account passwords, investor passwords, broker master credentials or terminal data-folder secrets through the cloud API.
- Secrets stored using OS credential storage on Windows and secure device storage on Android; no secrets in source control, logs or crash reports.
- Role-based access: owner/admin, operator, read-only observer.
- Explicit confirmation for resume, risk-profile increases, target-account changes and emergency flatten.

## 8. Offline and quota behaviour

- Dashboard may display last-known data with an explicit stale timestamp.
- If cloud API is unavailable, the PWA cannot create remote commands. Local-only mode remains available if the user is on the trusted local network.
- Local Agent must not execute expired open commands after reconnecting.
- Cloud queue is not the trade journal. Every accepted command must be imported into SQLite before execution.
- Quota exhaustion or provider suspension is treated as control-plane outage, not a reason to bypass safety checks.

# ADR-001: Android-first user experience with local-first MT5 execution

- Status: Proposed — requires Stage 0.2 acceptance.
- Date: 2026-11-29

## Context
The product owner primarily uses Android and prefers Android operation, then web/PWA, with Windows as the least preferred user interface. Official MT5 Android does not run custom Expert Advisors. Free cloud platforms can host web applications and lightweight APIs but do not provide a supported MT5 desktop terminal runtime. The product must avoid mandatory paid hosting/VPS services.

## Options considered
1. Native Android app directly executes MT5 copier logic — rejected for v1.0 because official MT5 Android has no EA runtime and no verified universal broker API is available.
2. PWA + cloud-only trading engine — rejected because generic serverless/free web hosting cannot run MT5 desktop terminals/EAs, and cloud quota/outage must not be allowed to create uncertain trade execution.
3. Windows-only UI and execution — technically simplest but conflicts with product usability priorities.
4. Android-first PWA + optional cloud control plane + local Windows MT5 execution host — selected provisionally.

## Decision
Build the user interface as a responsive installable PWA, accessible from Android and desktop browsers. Keep the execution core platform-independent at the domain/protocol level but use Windows MT5 terminals and EAs as the initial broker execution adapter. A local agent owns the authoritative SQLite execution journal and connects outbound to an optional cloud control plane. Cloudflare Pages + Workers is the first hosting candidate; Firebase is the alternative. Render Free is limited to prototypes/previews.

## Consequences
- The user can operate the dashboard from Android, but the local Windows execution host must remain running and connected for copier execution.
- Manual master trades entered through MT5 Android/Web can be observed by a connected desktop terminal on the same master account, subject to broker-side account state and origin-classification checks.
- Remote PWA controls depend on cloud connectivity; local-only control is a fallback.
- No stale entry commands execute after reconnect.
- Free cloud provider outages affect remote dashboard/control features, not the integrity of the local execution journal.
- A future official broker API adapter may reduce/remove the Windows dependency only after each broker/prop firm's API availability, terms and execution semantics are verified.

## Revisit when
- A supported broker API is confirmed for every required account.
- Official Android MT5 exposes a supported EA runtime (not currently documented).
- A reliable free always-on MT5 execution environment becomes available and is permitted by the broker/prop firm.
- Provider free-tier terms materially change.

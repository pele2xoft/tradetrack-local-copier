# Instructions for AI coding agents

## Authority and scope

Read the root `README.md`, the relevant stage documents, and accepted ADRs before proposing or changing implementation. The files under `docs/stage-0.1/` and `docs/stage-0.2/` are preserved source documents; do not silently rewrite their technical specifications. `docs/ARCHITECTURE-RECONCILIATION.md` records the current interpretation of differences.

This repository is currently in documentation and architecture preparation. Do not write production copier, MT5 EA, risk engine, execution service, cloud control-plane, or dashboard code unless the owner explicitly authorises a Stage 1 implementation task. Non-trading research, fixtures, isolated proofs of concept, and documentation are allowed only within the task's stated scope.

## Non-negotiable architecture rules

- Keep execution local-first. Windows is the initial MT5 execution host.
- Treat Android as the first dashboard experience through a PWA; do not assume Android MT5 can host EAs.
- Preserve the existing TradeTrack Expo application. Do not replace, merge, restructure, or migrate it without an approved assessment and explicit owner decision.
- Keep local SQLite authoritative for execution journaling and reconciliation. Optional cloud services may relay status or short-lived commands but must not place MT5 trades or be the sole journal.
- Enforce manual-origin filtering. Do not copy ambiguous, EA-generated, signal, dealer, or system-origin trades merely because symbol or magic data appears similar.
- Design for both hedging and netting accounts, with explicit restrictions and no silent aggregation.
- Fail closed on stale state, account mismatch, missing risk data, sequence gaps, uncertain outcomes, unsupported broker constraints, or reconciliation gaps.
- Never retry an uncertain order until broker history and positions establish whether it executed. A transport acknowledgement is not a fill.
- Never store broker credentials, tokens, private keys, or personal secrets in source, prompts, fixtures, logs, screenshots, or commits.
- Use demo accounts only during development. Never enable live trading or flatten an account as part of a test.

## Change and review rules

Every task must state the exact allowed files, forbidden files, relevant specification/ADR references, acceptance criteria, tests, and security classification. Do not have two agents edit the same files concurrently. Work on a feature branch and merge only through a reviewed pull request.

Architecture changes require an ADR describing context, options, decision, consequences, and migration impact. Any execution, risk, security, protocol, database, or account-ownership change requires review by a different agent or person. Tests and static analysis do not prove broker execution correctness; demo validation remains necessary.

Use this handoff format:

1. Task ID and specification version.
2. Summary of work.
3. Files created/changed/deleted.
4. Decisions and assumptions.
5. Exact tests and commands run.
6. Tests not run and why.
7. Known defects and risks.
8. Manual validation still required.
9. Commit hash or patch reference.

When a requirement conflicts with an earlier stage or is unclear, stop and report the conflict. Do not guess, silently update the source document, or claim that a feasibility statement is a production guarantee.

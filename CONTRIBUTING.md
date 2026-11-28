# Contributing to TradeTrack Local Copier

The project is currently preparing documentation and architecture. Contributions must preserve the local-first safety model and must not start production trading implementation without explicit owner approval.

## Branches

- `main` is protected and represents reviewed project state.
- Create a short-lived branch from the latest `main` for each task, such as `docs/...`, `research/...`, `spike/...`, or `feature/...` after implementation has been authorised.
- Never commit directly to `main`.
- Keep unrelated refactors and generated artifacts out of the branch.

## Pull requests

Each pull request must include:

1. A concise purpose and scope statement.
2. Links to the relevant stage documents and ADRs.
3. A complete changed-file summary.
4. Explicit disclosure of any conflict, assumption, missing source material, or specification change.
5. Exact validation commands and results, including tests not run and why.
6. Security and operational impact, including confirmation that no secrets or live-account data are included.
7. A statement confirming whether the existing TradeTrack Expo application was left untouched.

Documentation-only changes should preserve original supplied files verbatim unless the PR clearly adds a separate correction or reconciliation note. Do not replace source archives with regenerated or modified ZIPs.

## Required review

At least one independent reviewer must approve every pull request. A second reviewer or domain owner is required for changes involving execution, risk sizing, manual-origin classification, hedging/netting behaviour, protocol/API contracts, security, database schema, account ownership, or recovery logic. The author may not self-approve a critical execution or safety change.

Before approval, reviewers should verify:

- the change is within the declared scope;
- local SQLite remains authoritative;
- stale, duplicate, and uncertain commands fail safely;
- manual-origin filtering and broker constraints are not weakened;
- existing managed and unrelated positions cannot be confused;
- no production/live-trading capability was enabled accidentally;
- documentation and source provenance remain clear.

## Current prohibited changes

Until Stage 0.2 exit criteria are accepted, do not connect live accounts, submit broker orders, enable live trading, or merge production copier code. Do not replace or restructure the existing TradeTrack Expo application. Cloud hosting must not be treated as an MT5 execution host or durable trade journal.

## Commit guidance

Use imperative, scoped commit subjects where practical, for example `docs: organize stage archives`. Include only intentional files. Do not commit credentials, account identifiers, compiled secrets, local databases, logs, build output, or editor metadata.

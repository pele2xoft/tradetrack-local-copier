# Multi-Agent Development Handbook

## 1. One project, one source of truth

All agents (Codex, Claude, Manus, Replit or other tools) must work from the same Git repository, branch policy, architecture decisions and test suite. Chat messages and agent-generated plans are not authoritative specifications. The repository's `/docs` folder and accepted ADRs are authoritative.

## 2. Agent responsibilities

| Agent | Best-fit assignment | Must not do |
|---|---|---|
| Codex | Core implementation, repository integration, refactoring, automated tests | Change frozen architecture without ADR approval |
| Claude | MQL5 EA implementation/review, protocol review, risk and edge-case audit | Independently redesign protocol or add unapproved execution paths |
| Manus | Platform/provider research, deployment experiments, usability and workflow review | Claim provider capabilities without current official evidence |
| Replit | Isolated UI/PWA prototypes and preview deployments | Become the production source of truth or store live broker credentials |
| ChatGPT/project owner | Architecture coordination, task decomposition, cross-agent review and acceptance decisions | Treat generated code as verified without tests/review |

Assignments may change. The repository and acceptance criteria remain authoritative.

## 3. Repository structure (proposed)

```text
TradeTrack-Local-Copier/
  docs/
    architecture/
    decisions/
    protocol/
    safety/
    broker-compatibility/
    agent-handoffs/
  apps/
    pwa/
    android-shell/       # optional; reuse existing TradeTrack Expo app after assessment
  services/
    local-agent/
    control-plane/       # optional cloud API
    risk-engine/
    reconciliation/
  mt5/
    master-ea/
    follower-ea/
  packages/
    domain-contracts/
    api-client/
    test-fixtures/
  database/
    migrations/
  tests/
    unit/
    integration/
    mt5-demo/
    recovery/
  scripts/
```

## 4. Work assignment rules

Every agent task must include:
- exact files/directories it may change;
- files it must not change;
- relevant spec/ADR references;
- expected output and acceptance tests;
- build/test commands;
- security classification (no secrets in prompts);
- required handover summary and changed-file list.

Do not assign two agents to edit the same files concurrently. Use separate branches or worktrees. Merge through pull requests only.

## 5. Required agent handover format

1. Task ID and specification version.
2. Summary of implementation.
3. Files created/changed/deleted.
4. Decisions made and assumptions.
5. Tests run, exact commands and results.
6. Tests not run and why.
7. Known defects/risks.
8. Manual validation still required.
9. Commit hash or patch reference.

## 6. Code quality and security gates

- No secrets, broker passwords, account numbers or private keys in prompts, source files, screenshots or logs.
- No direct-to-main commits.
- Every MQL5 order path must have tests/fixtures for retcodes, partial fills, requotes, market closed, invalid stops, no money, timeout and disconnect.
- Every command handler must be idempotent and expiry-aware.
- Every schema change requires migration and rollback/backup plan.
- Every execution change requires review by a second agent/person.
- Static analysis and unit tests are necessary but do not prove broker execution correctness.
- Demo-account tests required before any live pilot.
- No agent is authorised to enable live trading or deploy a live build without explicit owner approval.

## 7. Agent prompt template

```text
You are working on TradeTrack Local Copier v1.0.
Read the current architecture, accepted ADRs, protocol and safety rules first.
Do not change frozen decisions. If a requirement is ambiguous or conflicts with code, stop and report the conflict rather than guessing.
Your assigned scope: [exact scope].
Allowed files: [list].
Forbidden files: [list].
Acceptance criteria: [list].
Run only the tests relevant to this task and report exact commands/results.
Do not use real broker credentials or live accounts. Do not enable live trading.
Return a handover using the required nine-part format.
```

## 8. Review and merge policy

One agent implements; a different agent reviews. The project owner accepts the merge. No agent may self-approve a critical execution, risk, security or database change. Architecture changes require an ADR with context, options, decision, consequences and migration impact.

# EHOS command workspace — governed first release

## Purpose

The Founder Gateway provides an authenticated Chief of Staff command workspace. It reads live Supabase records permitted by the current founder session and RLS. It exposes six narrowly defined workflow actions through existing or hardened database RPCs. It is not unrestricted CRUD or an autonomous execution console.

## Sections

- **Overview:** RLS-visible entity, role, task, approval, evidence, exception, gate, run and audit summaries; live execution-control posture.
- **Portfolio:** company records returned by RLS. Absence from the result is not proof of nonexistence outside the session's permitted scope.
- **Workforce:** 14 configured specialist-role definitions and any visible run history. Definitions are not represented as active autonomous workers.
- **Governance:** formal database release-gate register, feature flags, system controls and explicit operational warnings.
- **Operations:** task intake, task lifecycle transitions, submit-for-founder-review, evidence submission, independent evidence review, founder approval decisions, and the task/approval/evidence/exception registers.

## Data and authorization boundary

- Supabase JS 2.120.0 PKCE owns the browser session.
- Read operations use SELECT queries under the authenticated user's RLS policy.
- The dashboard does not issue direct table INSERT, UPDATE, UPSERT or DELETE statements.
- Workflow mutations are limited to six named RPCs. Postgres functions and triggers—not browser visibility—remain authoritative.
- Founder command access requires the configured founder email, active membership with role `founder` on the `exodus` company row, and a genuine AAL2 session for founder-controlled actions.
- Query failures are shown as unavailable rather than converted into false zero counts.
- Queue views are bounded to the latest 100 rows per queue; audit preview is limited to 10 events. These are not accounting totals or complete archives.

## Governed workflow contracts

### 1. Task intake — `ehos_create_task`

The UI requires active Exodus founder membership, AAL2, active/unpaused company, enabled/unpaused specialist role, explicit human confirmation and a cryptographic idempotency key. The database checks company role, active default workspace, global pause, integration pause, governance MFA and the current `ai_execution_enabled` rule.

The UI clears human confirmation on every task-field edit and whenever a safety blocker appears. It freezes the exact payload and idempotency key after an ambiguous transport failure. A retry sends the same request; the key is not reused with edited task content. This frozen payload is in page memory only; do not refresh or close the page while an uncertain request awaits reconciliation.

### 2. Task state progression — `ehos_transition_task`

The UI offers only the current status' allowed next states as observed in the database FSM:

| Current status | Generic next states |
|---|---|
| RECEIVED | SCOPED, CANCELLED |
| SCOPED | QUEUED, BLOCKED, CANCELLED |
| QUEUED | ASSIGNED, BLOCKED, CANCELLED |
| ASSIGNED | IN PROGRESS, BLOCKED, CANCELLED |
| IN PROGRESS | WAITING FOR DEPENDENCY, WAITING FOR REVIEW, BLOCKED, CANCELLED |
| WAITING FOR DEPENDENCY | QUEUED, BLOCKED, CANCELLED |
| WAITING FOR REVIEW | IN PROGRESS, CANCELLED |
| BLOCKED | SCOPED, QUEUED, CANCELLED |
| WAITING FOR FOUNDER | No generic transition |
| COMPLETED / CANCELLED | Terminal |

A reason is required for every transition. The UI requires AAL2 for all founder actions, even where the database only requires it for selected high-risk transitions. The server enforces the FSM, dependency checks, immutable task identity, verified evidence and independent approval rules. The UI never exposes `WAITING FOR FOUNDER` or `COMPLETED` as generic targets.

### 3. Submit for founder review — `ehos_submit_for_founder`

Available only for tasks in `IN PROGRESS` or `WAITING FOR REVIEW`. Requires AAL2, an authorised company role, a summary and a reason. The server locks the task row and checks for an existing pending request. Migration `20261206084030` adds a unique partial index for one pending approval per company/task. A repeat call by the same proposer returns the existing request with `idempotent_replay=true`; it cannot create another pending approval. A different proposer is denied while one is pending.

### 4. Evidence submission — `ehos_add_evidence`

Requires an open task, company-role authority, meaningful description, HTTPS source URL if supplied and valid SHA-256 if supplied. The UI applies an additional AAL2 founder check. New evidence remains PENDING; submission does not verify it or complete the task.

### 5. Independent evidence verification — `ehos_verify_evidence`

Only PENDING evidence submitted by another user is presented for review. The RPC requires group-founder AAL2, rejects self-verification and accepts VERIFIED or REJECTED. Rejection requires a reason. Evidence verification does not itself complete the task.

### 6. Founder decision — `ehos_decide_approval`

Only PENDING requests proposed by somebody other than the founder are eligible. The founder chooses APPROVE, REVISE, REJECT or HOLD and supplies a written rationale. The server enforces AAL2, group-founder identity, PENDING state, no-self-approval and task completion prerequisites.

No UI action exists to mutate release gates, change system controls, move money, contact customers, make credit decisions or execute AI.

## Current database state — 6 December 2026

| Data | Live count |
|---|---:|
| Companies | 4 |
| Specialist-role definitions | 14 |
| Tasks | 0 |
| Approval requests | 0 |
| Evidence items | 0 |
| Exceptions | 0 |
| Agent runs | 0 |
| Database release gates PENDING | 10 |

Therefore task intake is held by global/integration pauses; task lifecycle, evidence and founder review actions have no eligible task records; evidence review and the approval desk have no pending items. No workflow business record was created by the build.

## Formal release-gate register semantics

The Governance view reads `ehos_release_gates` from the database. It does not infer PASS from GitHub evidence. Its 10 records remain PENDING until a governed verification path records an authorised verifier, timestamp and evidence reference. This workspace does not promote gate statuses.

## Portfolio exception

The production company register contains Exodus Holdings, AION, PHUNGA and Future Ventures (template). AURA is absent. The Portfolio view flags this explicitly; it does not place AURA under AION, PHUNGA or another entity.

## Security and operations warnings

- Supabase security advisor reports leaked-password protection disabled. EHOS remains passwordless-only; no paid upgrade is authorised.
- PostgREST's internal `private` schema is not exposed through the Data API; only `public` and `graphql_public` are exposed.
- The live database has no `pg_cron` or `pg_net`; no scheduled watchdog, stale-run recovery or periodic alert job is active.
- Supabase Free can pause after seven days of low database activity; Free does not provide automatic database backups.
- The manual CLI backup requires a supported shell, Supabase CLI and Docker. It has not been executed; no backup artifact exists.
- Render static hosting has finite build and bandwidth allowances. No paid overage is authorised.

## Verification

Run from the repository root with Node.js 22 or later:

```sh
node scripts/verify-static.mjs
```

The no-dependency verifier checks HTML structure, DOM IDs/references, JavaScript syntax, all 11 dashboard SELECT projections against generated database types, pinned SDK/PKCE, founder/AAL2 gates, TOTP recovery, six approved RPCs, task FSM choices, retry behaviour and no direct table writes. It does not replace authenticated browser integration, cross-tenant RPC testing, clean migration replay, accessibility or independent security review.

## Known limitations

- Only records visible to the current authenticated RLS scope are shown.
- Counts are bounded recent-row views, not full accounting totals.
- No file upload is provided; evidence currently accepts text, HTTPS source URI and optional SHA-256.
- There is no task dependency editor, general-purpose task editor, compliance disposition UI, system-control editor, payment flow or autonomous agent runtime.
- The four workflow actions are integrated but not exercised against live business records; the current database contains no eligible tasks, evidence or approvals and the global/integration pauses remain active.


## Specialist operating standard v1.0.0

The Workforce view links to `web/specialist-operating-profiles.json`, the source-controlled playbook for all 15 configured roles. Manual work packets load the registry from the same static origin and validate the version, required role numbers/codes, role-to-database identity and entity assignment before copying. A missing or malformed registry prevents packet generation. Every packet includes universal intake, research-before-planning, evidence, analysis, collaboration, verification, delivery and learning stages, followed by the assigned role's detailed playbook and authority boundary. The Chief of Staff packet requires research and evidence analysis before creating a plan and uses the live entity-assignment list. Two decision lenses are available: Strategic Capital & Competitive Intelligence and Human Systems & Executive Coaching. They are analytical methods, not additional agents or authority grants.

Capability improvements are proposal-only. A specialist can identify a repeated gap and specify evidence, a proposed profile/code change, benefit, risk, tests and rollback. Founder approval and source-controlled review are required before a new profile version becomes authoritative. This does not change the R0 manual model, closed kill switches or human approval boundary.


## Functional department routing

Each versioned role profile carries a primary functional department from the 15-department taxonomy in `web/specialist-operating-profiles.json`. Manual packets display the department mandate, standard work, interfaces, outcomes and operating indicators alongside the role-specific playbook. Chief of Staff classifies a directive as single-department or cross-functional and proposes work packages for the correct entity-assigned specialists. Department adaptation may change research, method and collaboration, but cannot change role authority or safety boundaries. The live database has no task-level department field, so no department column is fabricated or added to the current version 1.0 task-plan contract.

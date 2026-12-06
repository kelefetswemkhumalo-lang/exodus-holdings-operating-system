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

The Workforce view links to `specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json`, the source-controlled playbook for all 15 configured roles. Manual work packets load the registry through the founder-AAL2-protected `ehos_get_specialist_operating_standard` RPC and validate the version, required role numbers/codes, role-to-database identity and entity assignment before copying. A missing or malformed registry prevents packet generation. Every packet includes universal intake, research-before-planning, evidence, analysis, collaboration, verification, delivery and learning stages, followed by the assigned role's detailed playbook and authority boundary. The Chief of Staff packet requires research and evidence analysis before creating a plan and uses the live entity-assignment list. Two decision lenses are available: Strategic Capital & Competitive Intelligence and Human Systems & Executive Coaching. They are analytical methods, not additional agents or authority grants.

Capability improvements are proposal-only. A specialist can identify a repeated gap and specify evidence, a proposed profile/code change, benefit, risk, tests and rollback. Founder approval and source-controlled review are required before a new profile version becomes authoritative. This does not change the R0 manual model, closed kill switches or human approval boundary.


## Functional department routing

Each versioned role profile carries a primary functional department from the 15-department taxonomy in `specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json`. Manual packets display the department mandate, standard work, interfaces, outcomes and operating indicators alongside the role-specific playbook. Chief of Staff classifies a directive as single-department or cross-functional and proposes work packages for the correct entity-assigned specialists. Department adaptation may change research, method and collaboration, but cannot change role authority or safety boundaries. The live database has no task-level department field, so no department column is fabricated or added to the current version 1.0 task-plan contract.

## Founder command channel and workload visibility

The Overview command channel is an **in-app text directive composer**, not an SMS gateway or an autonomous chat agent. It submits a founder instruction to the central Chief of Staff task through `ehos_create_task` using an idempotency key. A successful response means the directive was recorded; it does not mean the Chief of Staff or a specialist has completed the work.

The Overview now includes a founder-visible workload snapshot sourced from the same RLS-scoped reads as the Operations view. It reports open work items, Chief of Staff-owned tasks, specialist work packages, active manual runs and the latest founder-approved delegation plans. The Operations view remains the detailed workboard and exposes the governed task/run/evidence/review controls. Refreshing the dashboard retrieves a new database snapshot; no background agent scheduler is implied.

### First manual-only operating sequence

1. Sign in with the already provisioned founder account using the secure email link, in the same browser context that requested it.
2. Complete the registered TOTP challenge and confirm the session is AAL2.
3. In **Governance → Manual lane activation**, review the live controls and enter the exact confirmation phrase `ACTIVATE ZERO-COST MANUAL LANE` with a reason. The database function may open only the R0 human-bridged lane: global pause OFF, task intake ON and manual execution ON. Test mode and integration pause must remain ON; AI/API execution, customer messaging and finance mutations must remain OFF.
4. Return to **Overview → Message your Chief of Staff**, select the relevant Exodus entity, describe the required outcome, confirm the boundary and send the instruction. The confirmed task ID is displayed and the parent task appears in the workload snapshot and Operations queue.
5. In **Operations**, use the permitted transition controls with a written reason to move the Chief of Staff task through `SCOPED` and then `QUEUED`. Start the manual run only when the queue shows the task as ready. Copy the generated work packet into a genuinely free, user-operated model interface. Do not submit restricted or confidential business/customer data to an external model. Return the result through the EHOS completion workflow with zero-cost attestation.
6. Review the Chief of Staff's structured plan and evidence. Founder AAL2 approval is required before specialist tasks are created. The plan creates entity-assigned specialist work packages, explicit dependencies and a synthesis task. Only dependency-ready work is released.
7. Run each specialist manually, return its output and evidence, then complete the required founder review. The Chief of Staff synthesis task can be released only after its specialist dependencies are complete.

The current model is deliberately **human-bridged, not hands-off**. This workflow does not send SMS, invoke a model API, schedule background work, contact customers, move money, or make legal/credit decisions. A user-operated free model interface must be checked for actual free-tier terms and quota before each use; when free capacity is unavailable, pause rather than incur cost.

### Activation is not full production release

Opening the manual-only lane does not pass the ten formal release gates and does not turn off test mode or the integration pause. The manual activation RPC independently checks founder identity, AAL2, control-register completeness, R0/API separation, disabled external messaging and finance mutations. It does not certify the application for sensitive customer records or classified information. Full operational release still requires the formal gate evidence, authenticated browser acceptance and independent security review.

## AAL2 and R0 safety-control parity

Migration `20261206174805_ehos_require_aal2_for_task_transitions_v1` moves the generic task-state transition MFA requirement into the database boundary. When `require_mfa_for_governance` is ON, every generic task-state transition requires an AAL2 JWT claim; a missing control row fails closed. Founder-only `WAITING FOR FOUNDER` and `COMPLETED` transitions remain on their dedicated RPC paths. Migration `20261206175610_ehos_require_reason_for_task_transitions_v1` also requires a nonblank 5–1,000 character rationale for every generic state transition and stores the trimmed reason in the audit payload. The database rejects an absent or invalid rationale even when a direct RPC caller bypasses the browser form.

The Founder Gateway's manual intake, Chief of Staff command, and manual-run claim controls now read the live integration pause and all three restricted feature flags. They fail closed unless:
- `integration_pause=true`;
- `ai_execution_enabled=false` and `ai_provider_execution=false`;
- `external_customer_messaging=false`;
- `finance_mutations=false`.

The database remains authoritative and independently rechecks the same controls for task creation, manual-run claim/completion, plan acceptance/release and relevant workflow writes. Client-side disabling is usability and defence-in-depth, not the security boundary. The sign-in field is blank by default; the public HTML no longer embeds a preselected founder email address.

The workload panel remains a bounded read-only snapshot of up to the 100 latest task records visible to the authenticated session. It refreshes after the command and governed workflow actions complete, and manually through the dashboard refresh button. It is not a real-time stream, SMS inbox or background AI executor.

The browser shares a founder-identity-bound promise only while a protected registry read is in flight, then discards it immediately after success or failure. Each later packet build calls the database again, so current founder membership and AAL2 are rechecked. The cache is invalidated on every Supabase auth-state transition (including sign-in, token refresh, MFA verification and sign-out) and on explicit sign-out. A read that completes after the founder identity/AAL2 state changes is discarded; a stale request cannot clear a newer session's in-flight request. This is not secure memory erasure and does not replace endpoint-level authorisation. The cache is invalidated on every Supabase auth-state transition (including sign-in, token refresh, MFA verification and sign-out) and on explicit sign-out. A read that completes after the founder identity/AAL2 state changes is discarded; a stale request cannot clear a newer session's cache. This reduces cross-session residue in the page but is not secure memory erasure and does not replace a browser reload or endpoint-level authorisation.

The specialist profile registry is not a public web asset. It is loaded only through the authenticated `ehos_get_specialist_operating_standard` RPC, which requires active Exodus founder membership and AAL2. The source file is kept in `specs/`, outside the public publish directory. No real customer or formally classified information should be introduced until the deployment boundary and independent security review are accepted.

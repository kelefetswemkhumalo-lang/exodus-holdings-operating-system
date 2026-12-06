# EHOS command workspace — governed first release

## Purpose

The Founder Gateway includes an authenticated Chief of Staff command workspace. It reads live Supabase records permitted by the current founder session and RLS. It also exposes four narrowly defined workflow actions through existing database RPCs. It is neither unrestricted CRUD nor an autonomous execution console.

## Sections

- **Overview:** RLS-visible entity, role, task, approval, evidence, exception, gate, run and audit summaries; live execution-control posture.
- **Portfolio:** company records returned by RLS. A company not returned is not assumed nonexistent outside the session's permitted scope.
- **Workforce:** 14 configured specialist-role definitions and any visible run history. Definitions are not represented as active autonomous workers.
- **Governance:** the formal database release-gate register, feature flags, system controls and explicit operational warnings.
- **Operations:** task intake, evidence submission, evidence review, founder approval decisions, tasks, approvals, evidence and exceptions.

## Data and authorization boundary

- Supabase JS 2.120.0 PKCE owns the browser session.
- Read operations use SELECT queries under the authenticated user's RLS policy.
- The dashboard does not issue direct table INSERT, UPDATE, UPSERT or DELETE statements.
- Mutations are limited to four named RPCs. Postgres functions, not browser visibility, remain the authority.
- Founder command access requires a confirmed email, an active membership with role `founder` on the `exodus` company row, and a valid AAL2 session for governed founder actions.
- Query failures are shown as unavailable rather than converted into false zero counts.
- Queue views are bounded to the latest 100 rows per queue; audit preview is limited to 10 events. They are not accounting totals or complete archives.

## Governed workflow contracts

### 1. Task intake — `ehos_create_task`

The UI requires active Exodus founder membership, AAL2, an active unpaused company, an enabled unpaused specialist role, an explicit human confirmation and a cryptographically generated idempotency key. The server independently checks company execution role, active default workspace, global pause, integration pause, governance MFA, and the current `ai_execution_enabled` rule. The current live global and integration pauses keep this form disabled.

**Flag semantics requiring review:** the current RPC rejects task creation when `ai_execution_enabled=true` with `AI_EXECUTION_NOT_YET_APPROVED`. This observed implementation is preserved rather than silently reinterpreted. The flag is OFF in production; global and integration pauses are ON.

### 2. Evidence submission — `ehos_add_evidence`

A user with the required company execution role may submit evidence for an open task. The UI applies an additional AAL2 founder check. Evidence descriptions are required; source URIs must be HTTPS; SHA-256, when supplied, must be 64 lowercase hexadecimal characters. The result is a PENDING evidence row. Submission does not verify the evidence or complete the task.

### 3. Independent evidence verification — `ehos_verify_evidence`

The UI exposes review only for PENDING evidence submitted by a different user. The RPC requires the Exodus group founder and AAL2, rejects self-verification, locks the pending item and accepts VERIFIED or REJECTED. Rejection requires an explicit reason. The evidence decision itself does not automatically approve or complete the associated task.

### 4. Founder decision — `ehos_decide_approval`

The UI exposes decisions only for PENDING approval requests whose proposer is not the current founder. The founder must choose APPROVE, REVISE, REJECT or HOLD and supply a written rationale. The server independently enforces AAL2, active group-founder identity, PENDING status, no self-approval and the task's founder-review state. Task completion invariants remain server-enforced.

No UI action exists to mutate the formal release-gate register, change system controls, move money, contact customers, make credit decisions or execute AI.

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

Consequently:
- Task intake is held by global pause ON and integration pause ON.
- Evidence submission is unavailable because there are no open tasks.
- Evidence verification is unavailable because there are no evidence rows.
- The approval desk has no pending requests.
- No database write was performed by this build.

## Formal release-gate register semantics

The Governance view reads `ehos_release_gates` from the database. It displays the actual persisted state and does not infer PASS from the GitHub evidence register. Its 10 records remain PENDING until an authorised verification path records a named verifier, timestamp and evidence reference. This command workspace does not promote gate statuses.

## Portfolio exception

The production company register contains Exodus Holdings, AION, PHUNGA and Future Ventures (template). AURA is absent. The Portfolio view flags this explicitly; it does not place AURA under AION, PHUNGA or any other entity. Provision AURA only after the founder confirms its legal/operating classification and ownership/control model.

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

The no-dependency verifier checks HTML structure, DOM IDs/references, JavaScript syntax, all 11 dashboard SELECT projections against generated database types, pinned SDK/PKCE, founder and AAL2 gates, TOTP recovery, the four approved RPCs, workflow-specific validation and no direct table writes. It does not replace real-browser integration, authenticated cross-tenant RPC testing, clean migration replay, accessibility testing or independent application-security review.

## Known limitations

- Only records visible to the current authenticated RLS scope are shown.
- Read counts are bounded recent-row views, not complete accounting totals.
- No file upload is provided; evidence currently accepts text, HTTPS source URI and optional SHA-256.
- There is no general-purpose task editor, task transition console, compliance disposition UI, system-control UI, payment flow or agent runtime.
- The database formal release-gate register remains separate from the GitHub engineering register.
- The four workflow actions are wired but have not yet been exercised with positive live business records. The current environment has no eligible tasks, evidence or approval requests, and the global/integration pauses remain active.


### Task retry integrity
The task form creates an immutable in-memory payload and cryptographic idempotency key before calling `ehos_create_task`. When a server rejection is explicit, the transaction is treated as rolled back and the form can be corrected. When the transport outcome is ambiguous, the form freezes the exact payload and key and offers only **Retry exact same request**. The retry reuses both values; it cannot silently turn into a different task. The frozen payload exists in the current page session only. Do not refresh or close the page while an ambiguous request is awaiting reconciliation; a durable server-side request-status lookup is a later hardening item.

# EHOS commissioning evidence — 6 December 2026

## Founder identity and protected acceptance
- Founder: `khumzi101@gmail.com`.
- Active membership on Exodus Holdings: role `founder`.
- TOTP factor verified; AAL2 session established.
- Protected founder browser request to `POST /functions/v1/ehos-acceptance-tests`: HTTP 200.
- Authenticated database RPC `ehos_run_acceptance_tests`: HTTP 200.
- All 11 acceptance assertions true; rollback-only execution.
- Audit verifier checked 37 records inside the isolated test transaction; chain valid and head matched.
- Post-test state: zero residual tasks and zero temporary acceptance users; two persistent audit records.

## Real-session tenant isolation
- Founder AAL2 browser invoked tenant probe version 7 on 6 December 2026.
- Supabase function log: HTTP 200 at `2026-12-06T06:58:28.510Z`; founder subject matched configured identity; JWT AMR included `totp` and `magiclink`.
- Result JSON: `ok=true`, `TENANT_ISOLATION_VERIFIED`, all 11 assertions true.
- Two temporary Auth users and two real Auth JWTs; two temporary memberships; two sentinel exceptions.
- AION and PHUNGA each saw only their own company, membership and exception.
- Cross-company visibility denied; founder-only release gates hidden; shared agent registry readable.
- Cleanup complete with zero errors; audit records 2 before and 2 after.
- No email sent; no AI provider called; no task, approval, finance or customer workflow invoked.
- Independent SQL: zero residual test users, memberships, sentinel exceptions and tasks; audit table 2 records; chain valid; quickcheck `ok=true`.

## Tenant probe retirement
- Founder Gateway test button and runner removed.
- Edge Function version 8 deployed with JWT verification still required and inert HTTP 410 response after authentication.
- Deployed v8 source and GitHub source are byte-for-byte equal.
- Migration `20261206070335_ehos_retire_tenant_probe_revoke_service_role_grants_v1` revoked six temporary service-role table grants, dropped the two probe lock RPCs and dropped `public.commissioning_probe_locks`.
- Catalog checks: no service-role SELECT/INSERT/UPDATE/DELETE on the six probe tables; lock table and helper functions absent.

## Database
- 31 EHOS tables; all 31 RLS enabled and FORCE RLS.
- 31 SELECT policies; direct client DML denied.
- Four entity rows: Exodus Holdings, AION, PHUNGA and Future Ventures template. AURA is absent from the register.
- 14 configured specialist role definitions and 10 governed workflow RPCs.
- Foreign-key index diagnostic: zero unindexed foreign keys.
- Two persistent audit records, valid chain and matching head.
- Quickcheck: `ok=true`.

## Migration source integrity
- 19 applied migration SQL payloads committed in `supabase/migrations/`.
- Total SQL characters: 160,675.
- All 19 GitHub files retrieved and compared exactly with Supabase migration ledger statements: 19/19 exact matches.
- No historical migration replayed on production.
- Isolated clean-database replay remains outstanding.

## Frontend
- Render static URL: https://exodus-holdings-operating-system.onrender.com
- Founder Gateway uses Supabase JS 2.120.0 PKCE.
- Read-only Chief of Staff dashboard has Overview, Portfolio, Workforce, Governance and Operations views.
- Dashboard reads RLS-scoped records; no direct writes; no agent execution.
- Tenant probe UI removed and replaced with a verified status.
- Global pause ON; integrations paused; AI OFF; governance MFA required; test mode ON; R0.

## Remaining release risks
- Authenticated tenant coverage beyond the tested SELECT surfaces and all sensitive RPC/write paths.
- Isolated clean migration replay and schema diff.
- Backup export, independent restore drill and separate Auth/Storage recovery.
- Watchdog/stale-run recovery and alert schedule; `pg_cron` and `pg_net` absent.
- Independent application-security and workflow-specific legal/compliance reviews.
- Full write workflows and agent runtime not commissioned.

## Disposition
The founder acceptance path and tested tenant-isolation scope are proven. The temporary probe has been retired and its service-role permissions removed. EHOS remains on commissioning HOLD; no autonomous execution or consequential business workflow is authorised.


## Governed command-workflow integration — 6 December 2026

### Delivered UI actions
- Task intake calls `ehos_create_task` through Supabase JS; it uses a fresh `crypto.randomUUID()` idempotency key, explicit acknowledgement, selected company and specialist, priority and a work instruction.
- Evidence submission calls `ehos_add_evidence`; UI validates HTTPS source URI and optional 64-character lowercase SHA-256 digest. The resulting status remains PENDING until a separate reviewer verifies it.
- Evidence verification calls `ehos_verify_evidence`; the UI only offers review for PENDING evidence submitted by another identity, and requires VERIFIED or REJECTED. Rejection requires a reason.
- Founder approval calls `ehos_decide_approval`; the UI only offers PENDING requests proposed by a different identity, with explicit APPROVE/REVISE/REJECT/HOLD choice and written rationale.
- All four are RPC calls. The UI does not directly INSERT, UPDATE, UPSERT or DELETE EHOS tables. Database authorization and invariants remain authoritative.

### Production data and controls at build time
- Companies: 4; specialist-role definitions: 14.
- Tasks: 0; approvals: 0; evidence: 0; exceptions: 0; agent runs: 0.
- Formal database release gates: 10, all PENDING.
- Global pause ON; integration pause ON; AI execution OFF; governance MFA required; test mode ON.
- Therefore task intake remains held by server controls, evidence intake is unavailable because there are no open tasks, evidence review has no items, and approval desk has no pending requests.
- No business record, approval, evidence, control or release-gate status was changed by this frontend build.

### Design item retained for review
The live `ehos_create_task` server function rejects task creation when `ai_execution_enabled=true` with `AI_EXECUTION_NOT_YET_APPROVED`. This matches the current acceptance-test assertion but is semantically counterintuitive given the control's name. The UI mirrors the observed backend condition and does not change the flag. A reviewed migration and revised acceptance test are required before that semantic is altered.

### Release evidence boundary
The latest Render deployment is verified separately from workflow business outcomes. The four RPC paths are integrated in the browser source and static-checked; none has yet been exercised against a positive live business record because the current database contains no eligible tasks, evidence or approvals and task intake is held by kill switches. They remain integrated but not operationally commissioned.


## Task intake retry hardening — 6 December 2026

- Task request payload and idempotency key are created together and frozen before the RPC call.
- Explicit server-side PostgreSQL rejection codes clear the pending key/payload because the RPC transaction is rolled back.
- An ambiguous transport/unknown response retains the exact immutable payload and key, freezes the form and offers only an exact replay.
- Exact replay returns the prior task if the initial request committed, or remains subject to current server-side controls if it did not.
- The pending payload is held in page memory, not localStorage/sessionStorage. Page refresh/closure during an ambiguous outcome remains a limitation; a later hardening step should add a safe server-side request-status lookup without persisting confidential instruction text in browser storage.
- No task was created for this test; live task count remains zero and global/integration pauses remain ON.


## Task lifecycle and founder-review hardening — 6 December 2026

- Founder review submission is now safely replayable. Migration `20261206084030_ehos_idempotent_founder_review_submission_v1` adds a unique partial index permitting only one PENDING founder request per company/task.
- `ehos_submit_for_founder_internal` locks the task row. A same-proposer retry returns the existing pending request; a different proposer is denied; the public RPC signature and anonymous-deny/authenticated-allow boundary are preserved.
- The rollback-only database acceptance suite was expanded to 12 assertions. New assertion `founder_submission_idempotency` passed, alongside the previous 11. Audit chain validated 37 test-scope records and head matched.
- The 12/12 test was run using a simulated founder claim context in the database SQL harness. It is not a fresh authenticated browser-session HTTP run.
- Post-test residue check: zero tasks, approvals, evidence, temporary acceptance users and temporary memberships. Persistent audit chain remains valid with two records.
- Frontend includes the observed task FSM transitions, reason input and explicit submit-for-founder-review form. Both call governed RPCs; direct table mutation is not used.
- No live task was created and no controls were changed.


## Task confirmation integrity — 6 December 2026

- Task confirmation is cleared when entity, specialist, priority or work-request text changes.
- Task confirmation is cleared whenever live controls or other preconditions block intake.
- The acknowledgement checkbox must be reselected for the current request before submission.
- After an ambiguous transport response, the original payload/key pair is frozen and the exact replay remains available only under the same AAL2 founder identity.

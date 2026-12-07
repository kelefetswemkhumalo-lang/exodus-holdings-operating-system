# EHOS release gates — current state

**Last reconciled:** 7 December 2026  
**Disposition:** Commissioning HOLD. Founder identity/TOTP/AAL2 and the named AION/PHUNGA Data API SELECT-isolation scope are evidenced. Five late applied migrations have been restored to the source-reconciliation branch; merge, verifier execution and clean-database replay remain outstanding. Operational release remains blocked.

| Gate | Current state | Evidence / boundary |
|---|---|---|
| G01 Source archive | PROVISIONAL — RECONCILIATION BRANCH | 58/58 SQL payloads recovered against the live ledger; 685,864 SQL characters. Branch is not yet merged and the verifier has not been executed on a checked-out tree. |
| G02 Founder authentication | PASS | Confirmed founder identity, active Exodus membership, verified TOTP and AAL2 session |
| G03 Protected workflow acceptance | PASS — EARLIER REAL SESSION | Genuine founder browser JWT; Edge Function and DB RPC HTTP 200; earlier 11/11 assertions; rollback-only |
| G04 Tenant isolation — tested scope | PASS | Real Auth-issued AION/PHUNGA JWTs through Data API; all 11 assertions true; cleanup complete; audit count unchanged |
| G05 Temporary probe retirement | PASS | UI runner removed; tenant probe v8 JWT-required inert 410; temporary service-role grants revoked; lock RPCs/table dropped |
| G06 Database foundation | PASS — DIAGNOSTIC | 33/33 EHOS public tables RLS and FORCE RLS; 33 SELECT policies recorded; direct client DML denied; latest quickcheck expectations include 33 tables and the five-entity/15-role baseline. |
| G07 Chief of Staff command workspace | PASS — GOVERNED FIRST RELEASE | Five authenticated views; 14 RLS-scoped SELECT sources; 17 named RPC workflow routes; no direct table DML |
| G08 Task intake | INTEGRATED — HELD | `ehos_create_task`; cryptographic idempotency; frozen exact payload after ambiguous transport; AAL2/entity/agent checks; live global/integration pauses block creation |
| G09 Task lifecycle and founder submission | INTEGRATED — ROLLBACK REGRESSION PASS; LIVE BUSINESS DATA NOT USED | Dedicated rollback-only live-database regression passed 16/16 assertions for FSM validity, AAL2, immutable task identity, reason validation, blocked-state handling, dependency cycle/idempotency/hold enforcement, event trail and audit-chain validity. The founder JWT/browser workflow remains unverified for this latest regression. |
| G10 Evidence lifecycle | INTEGRATED — NOT EXERCISED | `ehos_add_evidence` and `ehos_verify_evidence`; HTTPS/SHA validation and independent-review UI; zero open tasks/evidence |
| G11 Founder approval desk | INTEGRATED — NOT EXERCISED | `ehos_decide_approval`; explicit rationale, pending-state and no-self-approval checks; zero pending requests |
| G12 Broader tenant policy coverage | PARTIAL | Real-session proof covers named company, membership, exception, release-gate and shared-agent SELECT surfaces; other relations and RPC/write paths remain untested |
| G13 Clean migration replay | BLOCKED | Source archive exact; isolated disposable database replay and schema diff not executed |
| G14 Backup/restore | BLOCKED | Manual script/runbook committed; no backup artifact or restore drill |
| G15 Watchdog/operations | BLOCKED | `pg_cron` and `pg_net` absent; no scheduled watchdog, stale-run recovery or alert schedule |
| G16 Security assurance | PARTIAL — POSTGREST PRIVATE SCHEMA BOUNDARY VERIFIED; FULL REVIEW OPEN | Runtime anonymous POST to the private health RPC with `Content-Profile: private` returned HTTP 406 / PGRST106 and reported only `public`, `graphql_public` as exposed. 30/30 audited SECURITY DEFINER routines use `search_path=''`; private tables have no direct API-role table privileges. Full routine-by-routine authorization review and independent penetration test remain outstanding |
| G17 Platform Auth warning | OPEN | Leaked-password protection warning remains; EHOS stays passwordless-only under R0 |
| G18 Legal and compliance | BLOCKED | Workflow-specific POPIA, NCA, FICA/payment and consumer obligations require legal review |
| G19 Agent runtime | OFF | 14 role definitions exist; no production autonomous workforce is commissioned |
| G20 Operational release | HOLD | Founder approval only after all applicable gates pass |

## Current live operating state

- Companies: 5 (four operating entities and one Future Ventures template); role definitions: 15 (14 specialists plus group Chief of Staff).
- Tasks: 0; approvals: 0; evidence: 0; exceptions: 0; agent runs: 0.
- Formal database release-gate rows: 10, all PENDING.
- Global pause: ON.
- Integration pause: ON.
- AI execution: OFF.
- Governance MFA: required.
- Test mode: ON.
- Incremental operating budget: R0.

## Task FSM and founder-review safety

The UI mirrors the observed database FSM. It excludes generic `WAITING FOR FOUNDER` and `COMPLETED` transitions. Founder review requires a dedicated RPC; the new migration adds a per-task pending-request unique index and same-proposer replay. The database remains authoritative for all transitions and approval decisions.

## Workflow action boundary

The task, evidence and approval UIs invoke existing or hardened database RPCs. No direct table write methods are exposed. UI integration is not the same as successful production workflow commissioning: no task, evidence or approval record exists, so the UI actions have not been exercised on positive live business data.

The 12/12 acceptance result was executed in a rollback-only database test harness with a simulated founder claim context. It proves the tested function path and rollback assertions; it is not a fresh real-browser JWT acceptance run. The earlier genuine founder browser acceptance was 11/11.

The database's formal release-gate register is separate from this GitHub evidence matrix. Its 10 rows remain PENDING; no GitHub commit, reconciliation branch, or UI action silently promotes them. The five late migration payloads are source archives only; clean replay and complete regression execution remain outstanding.

## 7 December private-schema Data API verification

A read-only anonymous request to the PostgREST Data API used `Content-Profile: private` when calling `/rest/v1/rpc/ehos_public_health_internal`. PostgREST returned HTTP **406 / PGRST106** and explicitly reported that only `public` and `graphql_public` are exposed, rejecting `private` before dispatching the RPC. This verifies the private-schema exclusion for the tested anonymous PostgREST route; it does not establish least-privilege for direct database connections or substitute for a complete SECURITY DEFINER review.

The live catalogue shows 29 private SECURITY DEFINER routines and one public SECURITY DEFINER routine; all 30 have an empty function-level search path (`search_path=''`). The public routine, `public.ehos_get_specialist_operating_standard()`, is executable by `authenticated` but not `anon`; its body requires a non-null user, active group-founder membership and AAL2 before it reads the private specialist-standard row. The two private tables retain RLS and FORCE RLS, with no direct SELECT/INSERT/UPDATE/DELETE privileges for `anon`, `authenticated` or `service_role`.

Schema USAGE on `private` and selected private-helper EXECUTE grants remain present in the PostgreSQL catalogue. They are not evidence of PostgREST exposure while the schema is not in the exposed-schema allowlist, but they remain part of the least-privilege review. Do not blanket-revoke them: the public minimal-health wrapper depends on a private helper, and changes require a dependency-safe design plus regression evidence.

Supabase documents that custom schemas must be explicitly added to the API's Exposed schemas before they can be accessed through the Data API (Supabase, n.d.).

**Reference:** Supabase (n.d.) *Using Custom Schemas*. Supabase Documentation. Available at: https://supabase.com/docs/guides/api/using-custom-schemas (Accessed: 7 December 2026).

## 7 December rollback-only task regression

The live database regression harness at `supabase/tests/ehos_fsm_dependency_regression.sql` passed 16/16 assertions in one explicit transaction followed by rollback. It exercised task-state invariants, dependency idempotency and cycle prevention, dependency-gated queueing, task-event generation and audit-chain verification. No test task or other business row persisted. The test uses transaction-local synthetic founder/AAL claims; it is not a signed-JWT, browser, multi-session concurrency or penetration test. See `docs/COMMISSIONING_EVIDENCE_2026-12-07.md`.

## 7 December source-reconciliation note

The live Supabase migration ledger contains 58 migrations (685,864 SQL characters). The main-branch source archive contained 53. The `reconcile/live-migrations-2026-12-07` branch recovers the five SQL payloads applied on 6 December after the last committed source snapshot. The recovered SQL was read directly from `supabase_migrations.schema_migrations.statements[1]` and is not a new deployment. The static verifier now asserts the 58-file inventory and the additional audit-head, quickcheck, task-transition and specialist-standard controls. The script still requires execution in a checked-out Node.js 22 environment.

The current Supabase advisor also reports a `SECURITY DEFINER` warning for `public.ehos_get_specialist_operating_standard()`. The function has an empty search path and enforces both active group-founder authority and AAL2 before reading its private source row. Keep this as a documented, narrow exception pending an independent routine-by-routine security review; do not blanket revoke or expand it.

## Design item requiring resolution

The current `ehos_create_task` RPC returns `AI_EXECUTION_NOT_YET_APPROVED` when `ai_execution_enabled=true`. The UI mirrors the observed server behaviour; the flag remains false and has not been toggled. Review semantics before changing it.

## No-go controls

No autonomous or consequential business execution is authorised. Do not relax global pause, integration pause, governance MFA, test mode or the R0 cost ceiling to make a UI test pass.

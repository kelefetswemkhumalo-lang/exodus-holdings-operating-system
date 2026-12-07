# EHOS commissioning evidence — 7 December 2026

## Scope

This record captures a live read-only inspection and rollback-only database regression of the existing EHOS project. It is an engineering evidence record, not a certification, penetration-test report, or release approval.

## Source and deployment checkpoint

- Supabase project: `hcbavldplxzeetmvtymh`.
- Live migration ledger: 58 applied migrations, 685,864 SQL characters.
- Reconciliation branch: `reconcile/live-migrations-2026-12-07`.
- Five missing migration payloads were recovered from `supabase_migrations.schema_migrations.statements[1]` and independently compared with the corresponding branch file contents. All five were exact matches.
- Draft PR #4 remains open and unmerged. The Render static site remains configured to deploy from `main`; the reconciliation branch has not been deployed.
- No live DDL was replayed and no production execution control was changed.

## Live database health

The public health RPC returned `ok=true` and `FOUNDATION_HEALTHY`. The internal quickcheck returned `ok=true` and reported:

- 33 public EHOS tables.
- 33 tables with RLS enabled and FORCE RLS.
- 33 RLS policies and zero public EHOS tables without policy coverage.
- Zero unindexed foreign keys.
- Founder bootstrap ready; the live project had one Auth user, one active Exodus founder membership, one verified TOTP factor and one recent AAL2 session.

Current switches remain fail-closed: `global_pause=true`, `integration_pause=true`, `task_intake_enabled=false`, `manual_execution_enabled=false`, `ai_execution_enabled=false`, governance MFA required, and `test_mode=true`.

## Rollback-only regression result

The test in `supabase/tests/ehos_fsm_dependency_regression.sql` was executed against the live database in an explicit transaction and rolled back. It passed **16/16 assertions**:

1. AAL1 task transition denied with `MFA_AAL2_REQUIRED`.
2. Task primary identity mutation denied.
3. `RECEIVED → COMPLETED` denied.
4. `SCOPED → IN PROGRESS` direct jump denied.
5. Valid `RECEIVED → SCOPED → QUEUED → ASSIGNED → IN PROGRESS` path accepted.
6. Generic transition into `WAITING FOR FOUNDER` denied in favour of dedicated founder governance.
7. Transition reason shorter than the minimum rejected.
8. `BLOCKED → IN PROGRESS` prohibited recovery rejected.
9. Dependency creation accepted.
10. Exact duplicate dependency request returned idempotent replay.
11. Dependency cycle rejected.
12. Self-dependency rejected.
13. Queueing a task with an incomplete prerequisite rejected.
14. Audit chain remained valid while test mutations and audit writes were present in the transaction.
15. Five successful status transitions produced five task-event rows.
16. Final task state matched the expected `BLOCKED` state.

The regression inserted five temporary tasks and temporary dependency/event/audit records. The final `ROLLBACK` removed all test data. A post-run count check confirmed zero persistent tasks, task events and dependencies.

## Interpretation and limitations

These results exercise PostgreSQL functions and triggers under transaction-local synthetic founder/AAL claims. They do not establish signed-JWT HTTP behaviour, browser integration, multi-session concurrency behaviour, external penetration resistance, clean 58-migration replay, backup/restore readiness or independent legal review.

The audit-chain trigger serializes sequence allocation through a row lock on its singleton chain head. The dependency RPC serializes graph edits with a company-scoped advisory transaction lock before recursive cycle detection. Those mechanisms were inspected in live function definitions; this single-session regression does not substitute for a dedicated concurrency stress test.

## Next release blockers

- Execute `node scripts/verify-static.mjs` on a checked-out Node.js 22 environment.
- Replay all 58 migrations in an isolated disposable database and diff schema, policies, grants, triggers, indexes and functions.
- Run the expanded acceptance suite through a genuine founder AAL2 signed-JWT browser/HTTP path.
- Complete a backup artifact and restore drill.
- Complete an independent SECURITY DEFINER/RPC review, penetration test and applicable South African legal/compliance assessment.
- Obtain explicit founder release approval only after applicable gates pass.

The database release-gate register remains 10/10 `PENDING`. EHOS remains in commissioning HOLD.

## SECURITY DEFINER and private-schema API surface — 7 December 2026

### Direct PostgREST private-schema exposure probe

A read-only anonymous request was made using the project's active legacy anon key:

- Method: `POST`
- Path: `/rest/v1/rpc/ehos_public_health_internal`
- Header: `Content-Profile: private`
- Body: `{}`
- Result: HTTP `406`, code `PGRST106`
- Response: `Only the following schemas are exposed: public, graphql_public`; `Invalid schema: private`

This is runtime evidence that the tested PostgREST Data API route rejects the private schema before function dispatch. No private function payload was returned; no state changed. This confirms the private-schema exclusion documented in `docs/COMMAND_DASHBOARD.md`.


A catalogue-level inspection covered all routines in the `public` and `private` schemas.

- 30 SECURITY DEFINER routines were present: 29 in `private` and one in `public`.
- All 30 had an empty function-level search path (`search_path=''`).
- The public routine, `public.ehos_get_specialist_operating_standard()`, is executable by `authenticated`, not `anon`. Its body checks a non-null user, active group-founder membership and AAL2 before returning the versioned specialist standard. A rollback-only probe verified AAL1 denial and AAL2 success with 15 profiles and 15 departments.
- In the private schema, one SECURITY DEFINER routine was executable by `anon` and 21 by `authenticated`; none were executable by `service_role` under the inspected grants. The anonymous helper is `private.ehos_public_health_internal()`, which returns only the minimal `ok` / `status` payload and is called by the public health wrapper.
- `anon` and `authenticated` both have schema USAGE on `private`. Neither role, nor `service_role`, has direct SELECT/INSERT/UPDATE/DELETE privileges on the two private tables. Both tables have RLS enabled and FORCE RLS, with no permissive policy.
- A live anonymous POST was sent to `/rest/v1/rpc/ehos_public_health_internal` with `Content-Profile: private`. PostgREST returned HTTP **406** with code `PGRST106` and message `Invalid schema: private`; the response explicitly stated: `Only the following schemas are exposed: public, graphql_public`. This is direct runtime evidence that `private` is not exposed through the PostgREST Data API.
- The call was read-only and returned no private function output; no database record or configuration was changed.

**Disposition:** the private-schema Data API exposure check passes for the tested anonymous PostgREST path. The existence of API-role schema USAGE and EXECUTE grants remains a least-privilege hardening consideration, but it does not make private functions callable through an unexposed PostgREST schema. Do not blanket-revoke grants: the public health wrapper depends on the private health calculation. Independent SECURITY DEFINER/RPC review remains a release gate.

Supabase documentation states that custom schemas must be explicitly added to the API's Exposed schemas before Data API access is enabled (Supabase, n.d.).

**Reference:** Supabase (n.d.) *Using Custom Schemas*. Supabase Documentation. Available at: https://supabase.com/docs/guides/api/using-custom-schemas (Accessed: 7 December 2026).

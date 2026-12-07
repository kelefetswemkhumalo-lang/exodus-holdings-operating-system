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

# Proposed EHOS governance MFA hardening

**Status:** DRAFT — proposed only; not applied to Supabase production.

## Verified finding

A live rollback-only database probe on 7 December 2026 used transaction-local founder claims with AAL1 while require_mfa_for_governance was enabled. Both authenticated public RPC routes succeeded:

- public.ehos_add_evidence(...) inserted an evidence row and returned ok=true.
- public.ehos_add_task_dependency(...) created a dependency and returned created=true.

The probe transaction was rolled back. No test evidence or dependency row persists.

Catalogue and function-definition inspection found that both SECURITY DEFINER helpers authenticate the caller and enforce an active company execution role, but do not consult the governance MFA control or the AAL2 helper. Their public SQL wrappers are executable by authenticated users. This differs from task creation, task transitions, evidence verification, and approval decisions, which enforce AAL2.

## Proposed invariant

For evidence-submission and task-dependency writes:

1. Require a non-null authenticated user.
2. Read public.ehos_system_controls.require_mfa_for_governance.
3. Require private.ehos_mfa_satisfied() unless the control is explicitly false.
4. Treat a missing control row as MFA required; this is fail-closed.
5. Preserve company-role checks, input validation, graph-cycle prevention, idempotent replay, and audit events.
6. Do not change RPC grants, expose the private schema, or relax any kill switch.

This aligns these two write paths with the existing task-transition policy while retaining its explicit configuration override.

## Proposed artifacts

- supabase/pending_migrations/20261207110000_ehos_require_aal2_for_evidence_and_dependencies_v1.sql — complete function replacement definitions for both helpers.
- supabase/tests/ehos_evidence_dependency_aal2_regression.sql — rollback-only regression covering AAL1 denial and no-write guarantees, explicit `false` override behaviour, AAL2 success, idempotent replay, missing-control fail-closed behaviour, and audit-chain validity.

The proposed migration is deliberately outside supabase/migrations/ so it cannot be mistaken for one of the 58 migration files already applied to production.

## Semantic preservation review

The two live helper definitions were compared with the proposed replacements. After removing only the new `v_mfa_required` declaration and the new `require_mfa_for_governance` check from each proposed body, both remaining SQL token streams matched the live function bodies exactly. Catalogue verification also confirmed that the existing functions are VOLATILE, non-strict, non-leakproof, PARALLEL UNSAFE, cost 100, zero estimated rows and have no default arguments; the migration relies on the same PostgreSQL defaults, which the new regression now asserts.

The live catalogue reports both functions as owned by `postgres`, marked `SECURITY DEFINER`, and configured with an empty function-level `search_path`. The proposed statements retain the same signatures and these function attributes. They contain no `GRANT`, `REVOKE`, or ownership changes. PostgreSQL `CREATE OR REPLACE FUNCTION` for the same signature is intended to preserve existing ownership and privileges; confirm this explicitly in the isolated replay.

The regression file now includes 15 named outcome markers. It creates a synthetic Auth user and Exodus founder membership inside the transaction, relying only on the migration-seeded `exodus` company and `default` workspace; it no longer depends on an existing real founder account. It tests AAL1 rejection under the enabled setting, absence of inserted rows, AAL1 writes under the explicit `false` override, restoration of the enabled setting, AAL2 write acceptance, idempotent dependency replay, audit-chain validity, and rejection with no writes after the control row is removed. The Auth fixture, membership, business rows and control edits are rolled back. The harness ends with `ROLLBACK` and contains no `COMMIT`.

## Validation boundary

The AAL1 bypass was reproduced against the live database inside a transaction and rolled back. The proposed migration and regression SQL have not been applied or executed. Node.js 22.16.0 is available in the current local environment, but the private repository is not checked out there and outbound DNS/network access is unavailable. PostgreSQL client/server binaries and Docker/Podman are also absent; an isolated database replay is therefore blocked in this environment. Before promotion they require:

1. SQL compilation and migration replay in an isolated PostgreSQL database.
2. Execution of the rollback-only regression against that migrated disposable database.
3. Signed-JWT AAL1 and AAL2 HTTP acceptance for both public RPCs.
4. Routine privilege and call-chain review with independent review.
5. A controlled release decision; this draft does not authorise production DDL.

**Production posture remains unchanged:** all execution switches stay fail-closed, all formal database release gates remain PENDING, and the operating budget remains R0.

## Read-only source-equivalence audit — 7 December 2026
The live PostgreSQL function definitions were fetched read-only and compared against the two proposed replacement bodies in this branch.

- The live `private.ehos_add_evidence_internal(uuid,text,text,text,text)` body and proposed body produce **360 matching SQL tokens** after removing only the new `require_mfa_for_governance` / `private.ehos_mfa_satisfied()` guard block and the added `v_mfa_required boolean` declaration.
- The live `private.ehos_add_task_dependency_internal(uuid,uuid)` body and proposed body produce **395 matching SQL tokens** after the same removal.
- The comparison tokenises identifiers case-insensitively and normalises formatting whitespace while preserving quoted string literals and SQL operators. No remaining business-logic token difference was found in either function.
- The live control row currently has `require_mfa_for_governance=true`. Both live functions lack the guard; both have authenticated-callable public invoker wrappers. The proposed change therefore addresses the current AAL2 bypass while preserving the explicit false override semantics in the migration.

This is a read-only source comparison, not SQL execution, migration replay, a signed-JWT HTTP test or proof that the proposed migration compiles on PostgreSQL 17. The full isolated replay and rollback-only assertions remain blocked and mandatory before promotion.
## References

PostgreSQL Global Development Group (2026a) *PostgreSQL 17 Documentation: CREATE FUNCTION*. Available at: https://www.postgresql.org/docs/17/sql-createfunction.html (Accessed: 7 December 2026).

PostgreSQL Global Development Group (2026b) *PostgreSQL 17 Documentation: 5.8 Privileges*. Available at: https://www.postgresql.org/docs/17/ddl-priv.html (Accessed: 7 December 2026).

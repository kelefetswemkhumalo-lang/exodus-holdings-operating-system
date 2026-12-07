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
- supabase/tests/ehos_evidence_dependency_aal2_regression.sql — rollback-only test covering AAL1 denial, no-write guarantees, AAL2 success, dependency replay idempotency, and audit-chain validity.

The proposed migration is deliberately outside supabase/migrations/ so it cannot be mistaken for one of the 58 migration files already applied to production.

## Validation boundary

The AAL1 bypass was reproduced against the live database inside a transaction and rolled back. The proposed migration and regression SQL have not been applied or executed. Before promotion they require:

1. SQL compilation and migration replay in an isolated PostgreSQL database.
2. Execution of the rollback-only regression against that migrated disposable database.
3. Signed-JWT AAL1 and AAL2 HTTP acceptance for both public RPCs.
4. Routine privilege and call-chain review with independent review.
5. A controlled release decision; this draft does not authorise production DDL.

**Production posture remains unchanged:** all execution switches stay fail-closed, all formal database release gates remain PENDING, and the operating budget remains R0.

# Proposed EHOS Chief of Staff wrapper privilege correction

**Status:** DRAFT — pending migration and rollback-only regression are staged on a non-production branch. No hosted database change has been applied.

## Confirmed defect — EH-INT-02

Live catalogue inspection identified exactly three authenticated-callable public SQL wrappers declared as SECURITY INVOKER. Each delegates to a private SECURITY DEFINER helper that does not grant EXECUTE to authenticated:

- public.ehos_accept_chief_of_staff_plan(uuid,jsonb,text) → private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text)
- public.ehos_founder_review_manual_result(uuid,text,text) → private.ehos_founder_review_manual_result_internal(uuid,text,text)
- public.ehos_release_ready_chief_of_staff_tasks(uuid) → private.ehos_release_ready_chief_of_staff_tasks_internal(uuid)

The originating migrations explicitly revoke EXECUTE from PUBLIC, anon and authenticated on the private helpers, but grant authenticated only on the public wrappers. PostgreSQL evaluates function EXECUTE permission for a SECURITY INVOKER wrapper using the invoker's privileges. The public wrapper therefore fails before the internal SECURITY DEFINER routine can enter its founder/AAL2 checks.

A rollback-only live database probe under SET LOCAL ROLE authenticated reproduced the exact errors:

- permission denied for function ehos_accept_chief_of_staff_plan_internal
- permission denied for function ehos_founder_review_manual_result_internal
- permission denied for function ehos_release_ready_chief_of_staff_tasks_internal

All three probes were caught inside a transaction and rolled back. No plan, review, task or audit write was performed.

## Proposed smallest correction

The pending migration preflights the exact three function signatures, postgres ownership, SECURITY DEFINER, empty search_path, existing founder/AAL2 body guards, public SECURITY INVOKER wrappers, wrapper ACLs and authenticated schema USAGE. It revokes any existing PUBLIC, anon and authenticated EXECUTE grants on the three private helpers, then grants EXECUTE only to authenticated.

It does not change:

- Public wrapper definitions or SECURITY INVOKER posture.
- Private helpers' SECURITY DEFINER attribute.
- Owner postgres.
- Empty search_path.
- Founder identity checks.
- AAL2 checks.
- Input validation, idempotency, audit writes or kill-switch logic.
- Public wrapper ACLs.
- RLS, table privileges or schema exposure.

The private schema is not intended to be PostgREST-exposed. Authenticated already has database USAGE on private. The grant makes each helper callable by the authenticated database role only. The migration and regression explicitly reject effective EXECUTE for anon, service_role and PUBLIC; every helper still performs its own founder and AAL2 authorisation. Confirm the actual API Exposed schemas configuration independently before any release.

## Regression scope

The rollback-only SQL test invokes all three public wrappers under SET LOCAL ROLE authenticated and checks:

- AAL1 reaches the internal MFA guard for all three wrappers. A permission-denied error is a test failure.
- AAL2 reaches each helper's input-validation guard.
- The private functions remain postgres-owned SECURITY DEFINER routines with empty search_path and authenticated-only EXECUTE.
- The public wrappers remain SECURITY INVOKER functions with empty search_path and authenticated-only EXECUTE.
- Audit-chain integrity remains valid.
- All synthetic Auth and membership fixtures and test rows roll back.

This regression demonstrates database-role privilege dispatch and the inner founder/AAL2 guards. It does not prove successful plan acceptance, approval, task release, genuine signed-JWT HTTP behaviour, browser integration or concurrency.

## Release boundary

Do not apply this migration to production until it passes isolated PostgreSQL 17 replay and regression, signed-JWT HTTP tests and independent review of the private-schema API boundary. Keep all production kill switches unchanged. Do not promote a release gate from this document alone.

## Read-only live catalogue preflight — 7 December 2026
A fresh read-only production catalogue query evaluated the migration's exact function/role preconditions:

- Private helper matches: **3/3**. All three expected signatures are owned by `postgres`, marked `SECURITY DEFINER`, have an empty function `search_path`, and their definitions include `auth.uid()`, `private.ehos_is_group_founder()` and `private.ehos_mfa_satisfied()`.
- Public wrapper matches: **3/3**. The expected wrappers remain `SECURITY INVOKER`, have an empty function `search_path`, grant EXECUTE to `authenticated`, and do not grant it to `anon`, `service_role` or `PUBLIC`.
- `authenticated` currently has USAGE on schema `private`.
- A separate function-privilege query confirms `authenticated` currently lacks EXECUTE on the three private helpers. That is the reproduced permission-dispatch defect; the migration is designed to grant only those exact helpers to `authenticated`.

No grants or function definitions were changed by these checks. This confirms the proposed migration's preflight predicates against the observed catalogue; it does not execute its DDL or its rollback-only SQL regression.
## References

PostgreSQL Global Development Group (2026) *PostgreSQL 17 Documentation: CREATE FUNCTION*. Available at: https://www.postgresql.org/docs/17/sql-createfunction.html (Accessed: 7 December 2026).

The PostgreSQL reference defines `SECURITY INVOKER` and `SECURITY DEFINER` function modes, documents the execution context of a security-definer routine, and recommends revoking default PUBLIC execution before selectively granting use. The proposed correction retains the existing invoker wrapper and adds only the authenticated role's exact helper EXECUTE grants after preserving the internal authorisation guards.

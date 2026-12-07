# EHOS isolated PostgreSQL 17 validation package

**Status:** validation harness proposal on a non-production branch. It has not been executed in this environment.

## Purpose

This package gives the 58-migration PR #4 source archive and the proposed PR #5 governance-MFA migration a reproducible local validation route. It deliberately does not link to, reset, migrate, or otherwise modify the hosted Supabase project.

The repository did not contain a local Supabase CLI project configuration. This branch adds a minimal supabase/config.toml with a dedicated local project ID and PostgreSQL major version 17. The local API exposes only public and graphql_public; it does not expose the private schema.

## Prerequisites

- Node.js 22.
- Supabase CLI.
- Docker-compatible container runtime.
- PostgreSQL client (psql).
- Sufficient local disk and network capacity to download the Supabase container images.

No database branch, paid CI runner, paid hosting, subscription, or paid API is used. The full local Supabase stack is containerised and may download images on its first start; those are local resources, not a hosted database service.

## Execution

From a clean checkout of this branch:

    chmod +x scripts/validate-local-postgres17.sh
    ./scripts/validate-local-postgres17.sh

The runner:

1. Requires the exact assurance branch and a clean Git working tree.
2. Refuses a linked Supabase project marker and verifies the configured local-only project ID.
3. Executes node scripts/verify-static.mjs on the 58-migration source archive.
4. Starts the dedicated local Supabase stack.
5. Confirms the resolved database URL is loopback-only.
6. Captures Auth-user, membership, EHOS task/dependency/evidence/event/audit counts, audit-head values and a system-control digest.
7. Temporarily copies the PR #5 pending migration into supabase/migrations, then runs supabase db reset with the local project as the default target.
8. Asserts PostgreSQL 17, 59 migration records, the Exodus/default-workspace fixtures, MFA control state and both replacement function definitions/ACL invariants.
9. Executes the existing PR #5 regression with psql -v ON_ERROR_STOP=1. The test file itself ends in ROLLBACK.
10. Verifies the audit chain, MFA control and full pre/post state snapshot.
11. Removes the temporary migration and resets the local project to the exact 58-migration PR #4 baseline.

The script uses explicit local-only configuration. It never invokes supabase link, supabase db push, a --remote target, a hosted connection string, or a production migration command. The CLI default db reset target is local; the runner additionally validates its returned database URL is loopback-only before any SQL is executed.

## Expected evidence

A successful run must show:

- The full Node 22 static verifier output and zero exit code.
- PostgreSQL major version 17.
- 59 applied local migration records during PR #5 regression.
- Both MFA-hardened internal functions retain their owner, SECURITY DEFINER attribute, empty search path, authenticated EXECUTE and no anon/PUBLIC EXECUTE.
- All 15 PR #5 SQL regression markers report PASS.
- The Auth users, memberships, EHOS task, dependency, evidence, task-event and audit-event counts, audit-head values and system-control digest are identical before and after the rollback-only test.
- The audit-chain verifier returns valid.
- A final clean local reset shows exactly 58 migrations and governance MFA enabled.

Preserve the terminal output with the validation date, Supabase CLI version and Git commit SHA as the evidence record. Do not mark a formal release gate from a local-only test result.

## Important boundaries

This package does not prove:

- Genuine Auth-issued AAL1 and AAL2 signed-JWT HTTP behaviour.
- PostgREST routing or browser behaviour.
- Multi-session dependency/cycle concurrency.
- Production schema parity for every grant, policy, trigger, view, sequence or default ACL.
- Backup/restore readiness or operational resilience.
- Security certification or production release readiness.

Those remain separate acceptance activities. The signed-JWT test must use real local Auth-issued sessions and invoke both public RPCs over the local HTTP Data API after this SQL regression passes. The live production database must not be used as the test environment.

## Recovery

The runner removes the temporary migration and attempts to restore the clean 58-migration local database on any failure after staging. If the container runtime is interrupted, inspect its exit output, then rerun supabase db reset from this branch to rebuild only the local project.

Stop the local services when finished:

    supabase stop

## References

- Supabase Docs, CLI configuration: https://supabase.com/docs/guides/local-development/cli/config
- Supabase Docs, CLI db reset: https://supabase.com/docs/reference/cli/supabase-db-reset
- Supabase Docs, local development prerequisites: https://supabase.com/docs/guides/local-development

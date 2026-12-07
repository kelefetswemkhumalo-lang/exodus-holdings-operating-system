# EHOS isolated PostgreSQL 17 validation package

**Status:** proposed validation harness on a non-production branch. It has not been executed in this environment.

## Purpose

The 58-migration PR #4 source archive is the replay baseline. This package adds three temporary security migrations in an isolated local Supabase project: PR #5 governance MFA hardening, the Chief of Staff wrapper permission correction (EH-INT-02), and service-role privilege minimisation (EH-SEC-03). It does not link to, reset, migrate or otherwise modify the hosted Supabase project.

The new supabase/config.toml uses a dedicated local project ID, PostgreSQL major version 17 and an API schema allow-list containing only public and graphql_public. It deliberately excludes private.

## Prerequisites

- Node.js 22.
- Supabase CLI.
- Docker-compatible container runtime.
- PostgreSQL client (psql).
- Sufficient local disk and network capacity to download Supabase container images.

No hosted database branch, paid CI runner, paid hosting, subscription or paid API is used. Supabase runs in local containers. First-time image downloads use the existing internet connection only; there is no paid fallback or hosted database involved.

## Execution

From a clean checkout of the hardening/restore-cos-wrapper-execute-2026-12-07 branch:

    chmod +x scripts/validate-local-postgres17.sh
    ./scripts/validate-local-postgres17.sh

The runner:

1. Requires the exact non-production branch and a clean Git working tree.
2. Refuses a linked Supabase project marker and verifies the distinct local project ID.
3. Validates the local Supabase configuration.
4. Executes node scripts/verify-static.mjs against the 58-migration PR #4 archive.
5. Starts the local stack and confirms the database URL resolves to loopback.
6. Performs a clean local-default supabase db reset --no-seed to establish the exact 58-migration PR #4 baseline; runs assert-pr4-local-baseline.sql before taking any state snapshot.
7. Captures Auth users, memberships, tasks, dependencies, evidence, task events, audit events, Chief of Staff plans, approval requests, agent runs and artifacts, the audit-chain head, and a system-control digest from that verified baseline.
8. Temporarily copies all three pending security migrations into supabase/migrations, then runs local-default supabase db reset --no-seed. The expected migration count during security tests is 61: 58 baseline migrations plus three proposed changes.
9. Asserts PostgreSQL 17, all three proposed migrations, baseline fixtures, PR #5 MFA function metadata, all three Chief of Staff helper/wrapper privilege boundaries, and service-role table/default-ACL restrictions.
10. Executes the PR #5 evidence/dependency MFA regression and verifies that its transaction leaves no fixture, control or audit changes.
11. Executes the Chief of Staff public-wrapper/private-helper regression. AAL1 calls must reach each internal MFA guard; AAL2 calls must reach each internal input-validation guard; authenticated-only ACL boundaries must be preserved.
12. Executes the service-role ACL regression, including a transaction-scoped table-creation probe to prove future postgres-owned public tables do not grant table privileges to service_role, anon or authenticated.
13. Compares the business-data snapshot and post-migration table/default-ACL digest after each rollback-only regression.
14. Removes all three staged security migrations and resets the local project to the exact 58-migration PR #4 baseline.

The runner does not invoke supabase link, supabase db push, a --remote target, hosted connection strings or production migration commands. The first reset intentionally discards any prior data in this dedicated local project so the snapshot always starts from a reproducible 58-migration state. Current Supabase CLI documentation says db reset works on the local database by default, requires the local development stack and applies all local migrations. Remote reset requires the explicit --remote option. This runner omits it and separately validates a loopback DB URL before issuing SQL.

## Expected evidence

A successful run must show:

- Supabase config validation passes.
- Native Node.js 22 static verifier exits 0.
- PostgreSQL major version 17.
- 61 migration records during proposed security-regression execution.
- PR #5: both evidence/dependency functions remain SECURITY DEFINER, owner postgres, empty search_path, MFA guarded and authenticated-executable; AAL1 rejection/no-write, explicit false override, AAL2 acceptance, idempotency, missing-control fail-closed and audit-chain assertions pass.
- EH-INT-02: all three public wrappers enter private helpers under SET ROLE authenticated; AAL1 is denied by each inner MFA guard; AAL2 reaches each inner input-validation guard; wrappers remain SECURITY INVOKER and helpers remain SECURITY DEFINER, postgres-owned, empty search_path and authenticated-only EXECUTE.
- No anon or PUBLIC execution path is opened by the two RPC migrations.
- EH-SEC-03: service_role has no effective CRUD, TRUNCATE, REFERENCES, TRIGGER or MAINTAIN privilege on the 33 EHOS public tables; postgres public-table defaults grant none of those privileges to service_role; the temporary future-table ACL probe passes and rolls back.
- Auth/membership and EHOS business-row counts, audit-head sequence/hash and system-control digest match the captured baseline after each rollback-only test.
- The business-data and post-migration table/default-ACL digests remain unchanged after all rollback-only tests. Final local reset restores exactly 58 migrations with governance MFA still enabled.

Preserve terminal output with the validation date, Node and Supabase CLI versions and Git commit SHA. Local-only test results do not pass formal release gates automatically.

## Boundaries

This package does not establish genuine Supabase Auth-issued AAL1/AAL2 signed-JWT HTTP behaviour, direct private-schema PostgREST reachability in production, successful completion of real valid Chief of Staff plans/reviews/releases, multi-session concurrency, complete production schema parity, backup/restore readiness, independent penetration resistance or South African legal compliance.

Those require separate acceptance activities. Signed-JWT tests should use real local Auth-issued sessions and call public RPCs over the local HTTP Data API after the SQL regressions pass. Do not use the hosted production database as a test environment.

## Recovery

If the runner fails after staging, its cleanup removes the temporary migration copies and attempts to reset the local project to the 58-migration baseline. If interrupted before cleanup, remove only the three staged test migrations from the local checkout, then run local-default supabase db reset --no-seed. Do not use remote-target commands.

Stop the local services when finished:

    supabase stop

## Current execution blocker — 7 December 2026
The isolated validation runner remains prepared but has not been executed. The current execution environment has Node.js 22 but lacks Docker/Podman, Supabase CLI and `psql`; it also has no private repository checkout and outbound GitHub DNS resolution is unavailable. A native local PostgreSQL 17 replay cannot be truthfully claimed from this environment.

The Supabase branch-cost quote for the Free organisation returned a positive hourly amount. No Supabase development branch was created because that would violate the strict R0 operating-cost constraint. No paid runner, paid hosted database, remote migration or production test was used.

The required acceptance therefore remains: run the committed runner from a clean, unlinked checkout on a genuinely isolated local PostgreSQL 17 environment, preserve its complete terminal output and confirm the exact 58 → 61 → 58 migration sequence and data/ACL rollback snapshots.

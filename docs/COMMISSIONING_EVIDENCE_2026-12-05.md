# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Source control and migration archive | PASS — SOURCE RECOVERED | All six active deployed Edge Functions match committed GitHub source; all 16 applied migration files recovered and compared byte-for-byte with the production ledger |
| G02 Static hosting | PASS — INITIAL DEPLOY | Render static site live; public HTTPS smoke tests HTTP 200 |
| G03 Database foundation | PASS — DIAGNOSTIC | 31 EHOS tables; all report RLS enabled and forced; 31 SELECT policies; direct client DML denied |
| G04 RPC and default privilege boundary | PASS — CHECKED | Anonymous EXECUTE removed from private helper RPCs not requiring it; authenticated grants preserved; future `public` object defaults for postgres no longer grant client privileges |
| G05 Founder identity/membership | PASS | Confirmed founder identity and active Exodus founder membership |
| G06 Founder TOTP/AAL2 | PASS — VERIFIED | One verified TOTP factor; Auth MFA login event; one AAL2 founder session |
| G07 Database acceptance suite | PASS — SYNTHETIC ROLLBACK | 11/11 assertions passed in SQL rollback-only execution with transaction-local synthetic claims |
| G08 Protected HTTP acceptance | PASS — GENUINE FOUNDER SESSION | Founder Android browser JWT passed Edge Function verification; database RPC and Edge Function both HTTP 200; 11 assertions true; rollback-only |
| G09 CORS / unauthenticated boundary | PASS — NEGATIVE TESTS | Approved origin preflight 204; untrusted origin 403; anonymous protected POST 401 |
| G10 Anonymous data boundary | PASS — NEGATIVE TEST | Anonymous SELECT on company table denied |
| G11 Tenant isolation | PASS — DATABASE RLS SIMULATION; REAL-SESSION TEST PENDING | Transaction-local AION and PHUNGA operator contexts under `authenticated` role saw only their own company, membership and sentinel exception; cross-company visibility and founder-only gates denied; full rollback clean. Two independent browser-issued Auth JWTs through the real Data API remain untested |
| G12 Founder Command Dashboard | PASS — READ-ONLY FIRST RELEASE | Overview, Portfolio, Workforce, Governance and Operations; RLS-scoped SELECT queries; no direct table mutation controls |
| G13 Full command workflows | BLOCKED | Task creation, evidence submission, approval actions and controlled workflow execution are not exposed in the command dashboard |
| G14 AI runtime | OFF | No commissioned runtime; strict schemas, R0 quotas, idempotency, approvals and kill-switch tests required |
| G15 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts, backup/restore and runbook not proven |
| G16 Clean migration replay | BLOCKED — SOURCE AVAILABLE | All 16 source files exact-match production ledger (143,971 SQL characters); isolated disposable-database replay and schema diff remain pending |
| G17 Security/legal assurance | BLOCKED — R0 PLATFORM LIMIT | Leaked-password protection is Pro+ only and unavailable on Free; EHOS must remain passwordless-only. Independent security review and workflow-specific legal review remain outstanding |
| G18 Operational release | HOLD | Founder release approval after all applicable gates pass |
| G19 Future public object privileges | PASS — DEFAULT ACL HARDENED | `postgres`-owned future `public` tables, sequences and functions no longer inherit privileges for PUBLIC/anon/authenticated; current EHOS client DML remains zero |
| G20 Static frontend assurance | PASS — ISOLATED V8 HARNESS | 20 source-level assertions passed; exact GitHub files tested; native Node CLI and paid CI remain unrun by design in this session |

## Active fail-closed controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`

**Release rule:** no operational or autonomous activation until gates have dated, reviewable evidence. A source file, successful schema diagnostic or synthetic test alone does not prove production readiness.


## Current database register reconciliation

The live `ehos_release_gates` table contains 10 records, all currently `PENDING`. This is intentionally not overwritten by the GitHub engineering report. The GitHub report documents evidence-based commissioning results; the database gate register is the formal application record and requires a named verifier, timestamp and evidence reference through a governed workflow before any record is changed to PASS or WAIVED.

## Additional security verification

- PostgREST private-schema exposure: negative check returned `PGRST106`, indicating only `public` and `graphql_public` are exposed.
- Supabase security advisor warning `auth_leaked_password_protection` remains open. Supabase documents the control as Pro+ only; it is unavailable on the current Free plan. Do not upgrade under the R0 budget. Keep EHOS passwordless-only and do not expose a password-login flow.


## Database gate register state — 5 December 2026

The live database `ehos_release_gates` table currently contains 10 records, all `PENDING`. The external engineering assurance and GitHub release register are evidence records only. They must not automatically rewrite database statuses. A governed verifier workflow must attach the named verifier, timestamp and evidence reference before any DB gate is promoted to PASS or WAIVED.


## Portfolio master-data exception

The current live `ehos_companies` table contains Exodus Holdings, AION, PHUNGA and Future Ventures; AURA is absent. Do not treat AURA as provisioned or route its data through another entity. Add a separate company/workspace only after the founder confirms its legal/operating classification and ownership/control model, and after membership, RLS and subsidiary isolation tests are prepared.


## Additional governance design checks

- Evidence submission and dependency preparation are role-gated operational inputs; evidence verification and approval decisions are AAL2 founder actions.
- Task dependency table uses same-company composite foreign keys on both task references; the RPC serializes dependency graph writes and rejects cycles.
- AURA is not yet provisioned in the company register. It must not be routed through another entity; separate provisioning is pending founder-confirmed legal/operating classification and ownership/control.


## Watchdog evidence boundary

The live project currently has no `pg_cron` or `pg_net` extension and no `cron.job` or `cron.job_run_details` relation. No scheduled watchdog, stale-run recovery or periodic alerting is active. The watchdog/operations gate remains BLOCKED; do not infer active monitoring from the presence of read-only quickcheck endpoints.


## Backup and recovery evidence boundary

A no-cost manual logical backup script and runbook are now committed (`scripts/backup-db.sh`, `docs/BACKUP_AND_RESTORE.md`). They have not yet been executed. No backup artifact exists in the evidence pack, and no isolated restore drill has passed. The backup/restore gate therefore remains BLOCKED. The script exports application schema/data/roles through the Supabase CLI; it does not by itself back up Supabase-managed Auth/Storage schemas, Storage object bytes, project secrets or active MFA sessions.


## Tenant-isolation simulation evidence

A transaction-local test created temporary AION and PHUNGA operator identities and sentinel records, switched into the actual `authenticated` database role with each subject's JWT claim context, and evaluated RLS on companies, memberships, exceptions and release gates. Each operator saw only its own company, own membership and own exception; neither saw the other's records or founder-only gates. Both saw the 14 group-wide agent definitions as intended. The transaction rolled back; zero test users, memberships, sentinel exceptions or tasks remained. The two-browser-Auth-JWT test is still open.


## Prepared real-Auth tenant-isolation probe — not yet executed

A temporary founder-only Edge Function `ehos-tenant-isolation-tests` version 3 is deployed with JWT verification enabled. Its one-time button is present in the Founder Gateway and is disabled unless the active user has the configured Exodus founder identity, active founder membership and AAL2 session.

The probe creates two short-lived AION/PHUNGA operator Auth users with confirmed synthetic `@example.invalid` addresses, obtains sessions using Supabase Admin `generateLink` plus `verifyOtp` (no email is sent), then runs RLS-scoped Data API reads against companies, memberships, exceptions, release gates and the shared agent registry. It checks exact company UUIDs for the two memberships and sentinel exceptions. A `finally` cleanup deletes exceptions, memberships and Auth users; a before/after audit count must match. Version 3 adds a service-role single-flight lease, bounded exact-count Data API reads and staged cleanup-error reporting. No task, AI run, customer message or finance record is created.

**Current state:** deployed and negative-tested only (approved origin preflight 204, untrusted origin 403, anonymous POST 401). It has not yet been invoked with the founder's real AAL2 token. The v3 deployment has been source-compared byte-for-byte with GitHub; the current database has zero test users, memberships, sentinels and lock rows. Database currently has zero `ehos-rls-*@example.invalid` users, zero test memberships and zero test sentinel exceptions. Keep G11 PARTIAL until the founder browser invocation returns `ok=true`, cleanup complete, audit count unchanged, and independent SQL checks confirm zero residue. After a successful run, retire the temporary endpoint (JWT-protected inert response) and remove its UI control.


## Future-object privilege hardening — 5 December 2026

Migration `20261205195332_ehos_default_privilege_hardening_v1` removes future default table, sequence and function privileges from `PUBLIC`, `anon` and `authenticated` for objects created by role `postgres` in schema `public`. The change is scoped to the EHOS migration owner and schema; it does not alter Supabase-managed Auth, Storage, GraphQL or Realtime defaults.

Post-migration evidence: no anon/authenticated/PUBLIC default ACL entries remain for `postgres`-owned `public` objects; zero current EHOS relations have client DML/TRUNCATE privileges; zero column-level client DML grants; database quickcheck remains `ok=true`.

## Real-auth tenant probe v3

The temporary `ehos-tenant-isolation-tests` function is deployed with JWT verification, checks the founder's identity, AAL2 claim and active Exodus founder membership, and creates two synthetic AION/PHUNGA Auth identities without email delivery. Version 3 adds a service-role-only database lease, rejects concurrent runs, bounds Data API result sets, verifies exact Content-Range totals to prevent truncation, catches cleanup errors stage-by-stage and releases the lease in `finally`. The lease expires after at most 15 minutes. The probe has not yet been invoked; keep G11 PARTIAL until it returns `ok=true`, audit count unchanged and zero residue is independently verified. Retire the endpoint and remove its UI button after proof.


## Current production frontend verification

The latest Render deployment for `306295719401f82585f5d4c10844012bec5e3bd3` is live. A fresh production HTML scrape returned HTTP 200 and confirmed the Founder Gateway, corrected command-dashboard notice, active Exodus membership/AAL2 gate, mobile responsive CSS and no direct dashboard mutation methods. The 19 static assertions passed in an isolated V8 harness using the exact GitHub sources; native Node CLI execution remains unclaimed.


## Tenant-isolation failure investigation and remediation
- Failure received: `EXODUS_COMPANY_LOOKUP_FAILED`.
- Live SQL confirmed one active `exodus` company row and the expected active founder membership.
- Root cause: service_role had BYPASSRLS but no ordinary SELECT grant on `ehos_companies`; likewise the probe's memberships/exceptions fixture privileges were absent.
- Applied migration `20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1` grants only the required operations; no UPDATE grants and no client DML grants were added.
- Tenant probe Edge Function deployed as version 4 with safe error classification.
- Post-migration checks: service_role grant matrix correct; authenticated table DML false; anon access remains false; global pause/integration pause/AI off unchanged.
- The real-auth tenant probe has **not yet been rerun**. Gate remains PARTIAL pending founder browser invocation and independent cleanup verification.

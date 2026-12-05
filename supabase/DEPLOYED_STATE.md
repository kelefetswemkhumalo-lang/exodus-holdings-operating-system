# Deployed Supabase state manifest

Project ref: `hcbavldplxzeetmvtymh`  
Verification date: 5 December 2026  
This is a point-in-time production inventory. It must be kept aligned with the live project.

## Applied migration history and source recovery

All 17 applied migration SQL payloads have been recovered from `supabase_migrations.schema_migrations.statements[1]`, committed to `supabase/migrations/`, then fetched back from GitHub and compared byte-for-byte.

| Version | Migration | SQL characters | Source file |
|---|---|---:|---|
| 20261205122111 | `ehos_quickcheck_foundation` | 921 | [20261205122111_ehos_quickcheck_foundation.sql](migrations/20261205122111_ehos_quickcheck_foundation.sql) |
| 20261205122453 | `ehos_foundation_v1_fail_closed` | 18,848 | [20261205122453_ehos_foundation_v1_fail_closed.sql](migrations/20261205122453_ehos_foundation_v1_fail_closed.sql) |
| 20261205122609 | `ehos_security_hardening_v1` | 13,259 | [20261205122609_ehos_security_hardening_v1.sql](migrations/20261205122609_ehos_security_hardening_v1.sql) |
| 20261205122721 | `ehos_diagnostic_assurance_v1` | 4,548 | [20261205122721_ehos_diagnostic_assurance_v1.sql](migrations/20261205122721_ehos_diagnostic_assurance_v1.sql) |
| 20261205123455 | `ehos_workforce_governance_v1` | 53,081 | [20261205123455_ehos_workforce_governance_v1.sql](migrations/20261205123455_ehos_workforce_governance_v1.sql) |
| 20261205123538 | `ehos_foreign_key_index_hardening_v1` | 2,469 | [20261205123538_ehos_foreign_key_index_hardening_v1.sql](migrations/20261205123538_ehos_foreign_key_index_hardening_v1.sql) |
| 20261205123703 | `ehos_workflow_safety_corrections_v1` | 12,740 | [20261205123703_ehos_workflow_safety_corrections_v1.sql](migrations/20261205123703_ehos_workflow_safety_corrections_v1.sql) |
| 20261205124006 | `ehos_approval_state_mapping_fix_v1` | 2,950 | [20261205124006_ehos_approval_state_mapping_fix_v1.sql](migrations/20261205124006_ehos_approval_state_mapping_fix_v1.sql) |
| 20261205124240 | `ehos_reusable_acceptance_and_quickcheck_v1` | 17,306 | [20261205124240_ehos_reusable_acceptance_and_quickcheck_v1.sql](migrations/20261205124240_ehos_reusable_acceptance_and_quickcheck_v1.sql) |
| 20261205124500 | `ehos_task_invariant_hardening_v1` | 5,237 | [20261205124500_ehos_task_invariant_hardening_v1.sql](migrations/20261205124500_ehos_task_invariant_hardening_v1.sql) |
| 20261205124546 | `ehos_rls_privilege_assurance_v1` | 7,723 | [20261205124546_ehos_rls_privilege_assurance_v1.sql](migrations/20261205124546_ehos_rls_privilege_assurance_v1.sql) |
| 20261205133936 | `ehos_web_one_time_publication_gate` | 185 | [20261205133936_ehos_web_one_time_publication_gate.sql](migrations/20261205133936_ehos_web_one_time_publication_gate.sql) |
| 20261205134141 | `ehos_web_publication_permission_cleanup` | 196 | [20261205134141_ehos_web_publication_permission_cleanup.sql](migrations/20261205134141_ehos_web_publication_permission_cleanup.sql) |
| 20261205144036 | `ehos_private_helper_anon_execute_restriction_v1` | 1,006 | [20261205144036_ehos_private_helper_anon_execute_restriction_v1.sql](migrations/20261205144036_ehos_private_helper_anon_execute_restriction_v1.sql) |
| 20261205195332 | `ehos_default_privilege_hardening_v1` | 630 | [20261205195332_ehos_default_privilege_hardening_v1.sql](migrations/20261205195332_ehos_default_privilege_hardening_v1.sql) |
| 20261205195656 | `ehos_tenant_probe_single_flight_lock_v1` | 2,872 | [20261205195656_ehos_tenant_probe_single_flight_lock_v1.sql](migrations/20261205195656_ehos_tenant_probe_single_flight_lock_v1.sql) |
| 20261205204732 | `ehos_tenant_probe_service_role_minimum_grants_v1` | 676 | [20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1.sql](migrations/20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1.sql) |\n| **Total** | **17 migrations** | **144,647** | **17/17 exact matches** |

**Verification method:** the original applied SQL text was selected directly from the Supabase migration ledger. Each committed file was retrieved from GitHub and compared with the ledger string; all 17 comparisons returned exact equality.

**Important boundary:** the SQL was recovered and committed; none of the migrations was re-executed. A clean-database replay/rebuild has not yet been performed. Migration source recovery is therefore complete; deterministic rebuild validation remains open.

The migration history includes a temporary one-file Storage publication permission and its subsequent cleanup migration. Preserve both in historical order; do not replay individual migrations out of sequence.

## Deployed Edge Functions captured

Current source snapshots are stored under `supabase/functions/`:
- `ehos-app` — legacy endpoint retired; JWT verification enabled; returns 410 after authentication.
- `ehos-console` — public, read-only assurance console.
- `ehos-founder-invite-once` — inert 410 endpoint; JWT verification enabled.
- `ehos-quickcheck` — public, read-only diagnostic; JWT verification disabled.
- `ehos-acceptance-tests` — POST-only protected rollback suite; JWT verification enabled; Supabase JS runtime pinned to 2.120.0; strict EHOS-origin CORS.
- `ehos-tenant-isolation-tests` version 7 — temporary founder AAL2-only test probe; JWT verification enabled; minimum service-role table grants; single-flight lease; bounded exact-count RLS reads; stage-safe diagnostics; retryable only for pre-fixture transient errors; no email delivery; retire after successful real-session proof.

These are source snapshots from the deployed configuration. Compare deployed versions and hashes before future function releases.

## Observed database controls

- 31 EHOS public tables report RLS enabled and FORCE RLS enabled.
- 31 RLS policies are present; observed policies are read policies.
- Direct INSERT/UPDATE/DELETE/TRUNCATE table privileges are absent for anon and authenticated roles on EHOS tables; column-level client DML grants are also absent.
- PostgreSQL default privileges for future objects created by the `postgres` migration owner in `public` revoke all table, sequence and function privileges from `PUBLIC`, `anon` and `authenticated`.
- Internal `commissioning_probe_locks` table has RLS and FORCE RLS, no client grants, and service-role-only lease functions; acquire/deny/release behaviour passed with no residual lock.
- Global pause = true.
- Integration pause = true.
- AI execution = false.
- Governance MFA requirement = true.
- Test mode = true.
- Four company/entity records and 14 specialist-role definitions are seeded.
- Ten governed workflow RPC entry points are present.
- Foreign-key index diagnostic reports zero unindexed foreign keys.
- Founder identity confirmed; active Exodus founder membership; one verified TOTP factor; one AAL2 session at last check.
- Real founder browser request to the protected acceptance Edge Function returned HTTP 200; the database RPC also returned HTTP 200.
- All 11 acceptance assertions passed in rollback-only execution; post-test database had zero test users and zero task residue.
- The public quickcheck returned `ok: true`.

## Security and operational warnings

- Supabase security advisor reports leaked-password protection disabled. Supabase documents this as Pro-plan-and-above; it is not included in Free. This cannot be enabled under the current R0 constraint. EHOS therefore keeps passwordless-only sign-in and must not introduce password-based login without a separately approved plan/security change.
- Transaction-local two-company RLS simulation passed for AION/PHUNGA operator contexts under `authenticated`; separate real browser-issued Auth JWT testing remains outstanding.
- PostgREST schema boundary tested directly: `Content-Profile: private` returned HTTP 406 `PGRST106`; the API error states that only `public` and `graphql_public` are exposed. The internal `private` schema is not exposed through the Data API.
- No clean-database migration replay, backup/restore drill, watchdog recovery proof or independent penetration test is recorded.

## Frontend

- Render static site: https://exodus-holdings-operating-system.onrender.com
- Private GitHub repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`
- Founder Gateway includes a first read-only Chief of Staff dashboard.
- Dashboard reads are RLS-scoped and use bounded query limits; no direct table mutation controls are exposed.

## Limitations

A valid migration history and exact source recovery do not prove a clean rebuild. A deployed Edge Function snapshot is not proof of a reproducible build. A diagnostic PASS is not a penetration test or production certification.


## Formal release-gate register state

The live `ehos_release_gates` table was queried on 5 December 2026: 10 rows, all `PENDING`. GitHub's engineering assurance report records separate evidence-backed commissioning results. No database gate status has been changed by inference; a named verifier, timestamp and evidence reference must be recorded through an approved governance workflow before a DB row is promoted to PASS or WAIVED.


## Scheduling / watchdog state

- `pg_stat_statements` and Supabase Vault are installed.
- `pg_cron` and `pg_net` are not installed.
- `cron.job` and `cron.job_run_details` relations are absent.
- No periodic watchdog, stale-run recovery or alert schedule is active. This release gate remains BLOCKED.


## Portfolio and audit-chain controls

- Current entity register: Exodus Holdings (`GROUP_PARENT`), AION (`OPERATING_VENTURE`), PHUNGA (`OPERATING_VENTURE`), Future Ventures (`TEMPLATE`). AURA is not seeded and must not be routed through another company.
- Audit insert trigger locks the singleton head row `FOR UPDATE` before assigning sequence, computes SHA-256 and updates the head in the same transaction. Audit rows reject UPDATE/DELETE; the private head table grants no SELECT/UPDATE to anon/authenticated.
- Last direct verification: sequence 1 `EHOS_COMMISSIONING_SELF_TEST`, sequence 2 `EHOS_FOUNDER_MEMBERSHIP_PROVISIONED`; head_seq=2 and head_hash matches the second record. Internal verifier returned valid=true, head_matches=true, records_checked=2.
- Global-read reference tables contain zero current rows in `ehos_workflow_templates`, `ehos_workflow_steps` and `ehos_provider_circuits`; do not place secret or tenant-specific configuration in globally readable tables.


## Generated contract and backup tooling

- Generated public-schema TypeScript types are committed at `src/types/database.types.ts` (45,825 characters; schema metadata only, no live row data).
- Manual logical backup script is committed at `scripts/backup-db.sh`; restore standard at `docs/BACKUP_AND_RESTORE.md`.
- The script has not been run; there is no backup artifact and no restore drill. Do not mark the backup/restore gate PASS.
- Supabase Free does not include automatic backups. Supabase CLI database dumps exclude managed Auth/Storage schemas and Storage object bytes; those require separate controlled procedures.


## Free-tier capacity snapshot

- Supabase organization plan: Free.
- PostgreSQL database size: 14,571,187 bytes (approximately 14 MB).
- Private Storage bucket `ehos-web`: one HTML object, 13,130 bytes.
- Supabase Free projects may pause after seven days of insufficient database activity.
- Automatic database backups are not included. The manual backup script requires CLI + Docker and remains unexecuted.
- Render static-site bandwidth and build usage are finite and should be monitored in the Render Dashboard; no paid overage is authorized.


## Tenant-isolation simulation

A rollback-only transaction-local RLS simulation used two synthetic operator subjects (AION and PHUNGA) under the real `authenticated` Postgres role. Each saw only its own company, own membership and own exception; neither could see the other company/exception/membership or founder-only release gates. Both saw group-wide agent reference data (14 rows). Rollback left zero synthetic users, memberships, sentinels or tasks; the audit chain remained valid with two persistent records. This is not a substitute for two independently issued browser Auth JWTs through the Data API.


## Temporary controlled test endpoint

- `ehos-tenant-isolation-tests` — current version 7; JWT verification enabled; strict Render-origin CORS; temporary founder-only two-identity RLS probe. It uses the server-side service-role secret only within the Edge Function, requires verified founder identity + AAL2 + active Exodus founder membership, creates synthetic `@example.invalid` users without email delivery, and performs automatic cleanup in a `finally` block.
- Endpoint negative checks: allowed origin preflight 204; hostile origin 403; anonymous POST 401.
- **Not yet executed with a genuine founder browser JWT.** Database inspection currently shows zero temporary users, memberships or sentinel exceptions. Retire the endpoint and remove the UI control immediately after the successful real-session test and cleanup verification.


## Deployed Edge Function source parity — 5 December 2026

All six active Edge Function entrypoints were retrieved from the live Supabase deployment and compared with the corresponding committed GitHub `index.ts` files. Result: **6/6 exact source matches**.

| Function | Live version | JWT verification | Source parity |
|---|---:|---|---|
| `ehos-app` | 4 | Required | Exact |
| `ehos-console` | 5 | Disabled — public read-only diagnostic | Exact |
| `ehos-founder-invite-once` | 2 | Required — inert 410 | Exact |
| `ehos-quickcheck` | 3 | Disabled — public read-only diagnostic | Exact |
| `ehos-acceptance-tests` | 2 | Required | Exact |
| `ehos-tenant-isolation-tests` | 7 | Required | Exact |

The public functions disclose only bounded commissioning diagnostics. They do not provide authenticated tenant data, credentials or write paths. The temporary tenant probe must be retired after a successful real-session test and independent cleanup verification.


## Tenant isolation probe service-role grants — 5 December 2026

Migration `20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1` applied. service_role now has SELECT on `ehos_companies`, `ehos_audit_events`, `ehos_agents`, `ehos_release_gates`, plus SELECT/INSERT/DELETE on `ehos_memberships` and `ehos_exceptions`. It has no UPDATE grant on those fixture tables. Anon and authenticated permissions were not expanded; zero client DML/TRUNCATE grants remain across EHOS tables. The actual two-session tenant probe still awaits rerun.


## Tenant probe v7 retry and cleanup controls — 5 December 2026

- Live tenant probe Edge Function version 6; `verify_jwt=true`; committed source synchronised with deployed source.
- Transient lookup failures before fixture creation return safe diagnostic code, upstream status, stage, `retryable=true`, and `fixtures_created=false`. A missing/inactive entity and missing founder membership remain non-retryable. The response does not contain SQL text or secrets.
- Founder Gateway protected buttons require both AAL2 and a positively verified active Exodus founder membership. Only server-declared pre-fixture errors permit an in-page retry.
- The service-role minimum table grant migration is committed. RLS/client grants are unchanged; service_role has no UPDATE privilege on temporary fixture tables.
- Exception cleanup now uses unique run-scoped descriptions and verifies zero remaining sentinel exceptions and memberships.\n- Real two-tenant Auth probe remains pending founder browser invocation.


## Tenant probe v7 cleanup contract

The current probe deletes its temporary exception rows using run-scoped sentinel descriptions, then counts remaining sentinels and memberships. Any cleanup verification error or nonzero remainder returns an unsuccessful result. Deployed source version 7 is JWT-protected and committed in Git.


## Tenant probe v7 Auth identity recovery and deletion proof

Current live Edge Function version: **7**; JWT verification required. In addition to v6 run-scoped exception and membership cleanup, the function now performs a bounded scan (maximum 10 pages × 1,000 users) for exact per-run Auth metadata plus the synthetic `ehos-rls-*@example.invalid` namespace. It recovers a temporary user whose create response may have been lost, then deletes every matching run-scoped identity and verifies its absence with `auth.admin.getUserById`. Scan limits, lookup failures, failed deletion verification or remaining users all fail the test; no cleanup success is reported by assumption. This remains a temporary test endpoint and must be retired after the founder's successful real-session isolation run.


## Tenant probe v7 Auth identity recovery

The current temporary Edge Function is **version 7**, JWT verification enabled. During cleanup it performs a bounded scan of up to 10 pages × 1,000 Auth users for the exact temporary-test metadata marker, exact run ID, company scope and `ehos-rls-*@example.invalid` namespace. This recovers a user if Auth committed a create request but the response was lost. It then deletes every run-matched user and verifies absence with `auth.admin.getUserById`. Any scan-limit, scan, deletion-verification or residual-user error fails the probe. The endpoint must be retired after the founder's successful isolation run.

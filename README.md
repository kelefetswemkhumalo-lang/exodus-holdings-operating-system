# Exodus Holdings Operating System (EHOS)

Founder-controlled operating system for Exodus Holdings Group.

## Current release posture

**Founder authentication: commissioned. First read-only command dashboard: implemented. Operational release: HOLD.**

Live application: https://exodus-holdings-operating-system.onrender.com

EHOS is the group's intended governance, coordination and management-information control plane. The current release contains a secure founder gateway and a first read-only Chief of Staff command dashboard. It is not yet the full task-orchestration platform and does not execute autonomous workers.

## Verified production foundation

- Supabase project: `hcbavldplxzeetmvtymh`
- 31 EHOS public tables with RLS enabled and FORCE RLS.
- 31 read policies; direct client table DML is denied for anon/authenticated roles.
- 4 company/entity records and 14 configured specialist role definitions. AURA is not yet present in the company register and is treated as an explicit provisioning gap, not merged into another entity.
- 10 governed workflow RPC entry points.
- Founder email confirmed, active Exodus founder membership, verified TOTP and an AAL2 session.
- Real founder browser request to the protected acceptance endpoint returned HTTP 200.
- All 11 acceptance assertions passed in a rollback-only run; audit chain checked 37 records within the test transaction.
- Post-test check: zero residual tasks, zero temporary acceptance users, two persistent audit records, valid chain head.
- Sixteen applied migration SQL payloads recovered and compared byte-for-byte with the live Supabase migration ledger.

These checks are commissioning evidence, not a penetration-test report or production certification.

## Current application capabilities

The read-only Founder Command dashboard displays RLS-permitted records from:
- Company/entity register.
- Specialist-role registry and any visible agent-run history.
- Task queue, approval requests and exceptions.
- Founder release-gate register.
- Feature flags and live system controls.
- Recent audit events.

The dashboard uses bounded recent-row queries and clearly identifies unavailable data. It does not create or approve tasks, change controls, initiate payments, contact customers, make lending decisions or execute AI.

## Specialist workforce status

The database contains 14 role definitions. They are not 14 live autonomous workers. Provider execution, dual-pass review, customer messaging and finance mutations remain disabled.

## Non-negotiable safety controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`
- R0 incremental operating budget: no paid AI/API/hosting/database/licence/add-on/overage or automatic billing.
- When free capacity is unavailable, work must queue or pause.
- Never commit service-role/secret keys, user JWTs, TOTP secrets, recovery codes or personal data.
- The Supabase publishable key is used with RLS and restricted database privileges; it is not a secret.

## Repository map

- `web/index.html` — founder authentication, MFA commissioning and read-only command dashboard.
- `supabase/migrations/` — all 16 applied migration SQL payloads recovered from the production migration ledger.
- `supabase/functions/` — source snapshots of deployed Edge Functions, including the temporary JWT-protected tenant-isolation probe (retire after successful proof).
- `supabase/DEPLOYED_STATE.md` — live state and migration inventory.
- `docs/MIGRATION_SOURCE_RECOVERY_2026-12-05.md` — byte-for-byte migration recovery evidence.
- `docs/ENGINEERING_ASSURANCE_REVIEW_2026-12-05.md` — risk register and engineering disposition.
- `docs/RELEASE_GATES.md` — release gates and evidence.
- `docs/COMMAND_DASHBOARD.md` — dashboard data and safety contract.
- `scripts/verify-static.mjs` — no-dependency frontend verification.
- `scripts/backup-db.sh` — manual R0 logical backup export script (committed, not executed).
- `docs/BACKUP_AND_RESTORE.md` — backup scope, CLI procedure, exclusions and restore-drill protocol.
- `src/types/database.types.ts` — generated public-schema TypeScript contract.

## Live diagnostics

- Read-only quickcheck: https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-quickcheck
- Read-only assurance console: https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-console

These diagnostics are not a security certification.

## Remaining before operational release

1. Replay all recovered migrations against an isolated, clean database and prove deterministic rebuild. No production migration will be replayed for this test.
2. Complete the final two-browser-Auth-JWT isolation test (a transaction-local AION/PHUNGA authenticated-role simulation has passed), including cross-company read denials and revoked membership. The internal `private` schema itself is confirmed not exposed through the Data API.
3. Complete independent review of SECURITY DEFINER functions and AAL2 classification; the `private` schema has already been confirmed outside the PostgREST exposed-schema list.
4. Keep EHOS passwordless-only under the R0 constraint. Supabase documents leaked-password protection as Pro-plan-and-above; it is not included in Free. Do not upgrade or introduce password-based login merely to clear this advisor warning.
5. Complete backup/restore, watchdog, stale-run recovery, idempotency and concurrency tests.
6. Build approved write workflows only after the read-only dashboard and tenant boundary are independently validated.
7. Commission one low-risk read-only operational pilot before any agent execution.
8. Obtain explicit founder release approval.

The full operating system remains on HOLD. Do not infer production readiness from a deployed frontend, successful login or passing acceptance suite alone.


## Backup and recovery posture

The Supabase organization is on the Free plan, which does not provide automatic database backups. A manual CLI export script and restore runbook have been committed, but no backup artifact or isolated restore drill has yet been executed. Treat backup/restore as BLOCKED until a verified, encrypted export and clean restore are evidenced. Supabase-managed Auth/Storage and project secrets require separate recovery procedures.


## Current Free-plan capacity snapshot

- Supabase organization plan: Free.
- Database size at 5 December 2026 final check: approximately 14 MB against the published 500 MB Free-plan database allowance.
- One private Storage bucket (`ehos-web`) contains one 13,130-byte HTML test object; no customer documents are stored there.
- Supabase Free projects can pause after seven days of insufficient database activity. The application should be used and monitored; this is not guaranteed uptime.
- Render static hosting is free to deploy but uses finite monthly bandwidth and build-pipeline allowances. Stop before paid overage; R0 does not authorize it.
- Supabase Free does not include automatic database backups. The manual CLI script requires a supported shell, Supabase CLI and Docker; it has not been run.


## Backup execution environment

The manual logical backup script requires a supported POSIX shell, authenticated Supabase CLI session and Docker. It has not been executed from this Android-only commissioning environment; no backup artifact exists. The release gate remains BLOCKED until the export and an isolated restore drill pass.


## RLS isolation evidence

A transaction-local simulation of separate AION and PHUNGA operators under the actual PostgreSQL `authenticated` role passed: each subject saw only its own company, membership and sentinel exception; neither could see the other company's records or founder-only release gates. The test was fully rolled back. A separate two-browser-authenticated-JWT test remains outstanding.


## Tenant-isolation commissioning status

The first two-auth probe attempt exposed a service-role table-grant gap, not missing Exodus company data. The gap is fixed by the minimum-grant migration. The probe now returns a safe diagnostic code and is ready for a founder-AAL2 rerun. Do not mark tenant isolation complete until the real probe passes and cleanup is independently verified.


The tenant-isolation probe is version 5. The Founder Gateway requires AAL2 and active Exodus founder membership for protected test actions. Only an explicit pre-fixture transient failure is retryable in-page; all uncertain fixture/cleanup states stay locked pending review.

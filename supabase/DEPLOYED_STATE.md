# Deployed Supabase state manifest

Project ref: `hcbavldplxzeetmvtymh`
Verification date: 2026-12-05
This file records observed production state; it is not a substitute for migration SQL.

## Applied migration history

| Version | Name |
|---|---|
| 20261205122111 | ehos_quickcheck_foundation |
| 20261205122453 | ehos_foundation_v1_fail_closed |
| 20261205122609 | ehos_security_hardening_v1 |
| 20261205122721 | ehos_diagnostic_assurance_v1 |
| 20261205123455 | ehos_workforce_governance_v1 |
| 20261205123538 | ehos_foreign_key_index_hardening_v1 |
| 20261205123703 | ehos_workflow_safety_corrections_v1 |
| 20261205124006 | ehos_approval_state_mapping_fix_v1 |
| 20261205124240 | ehos_reusable_acceptance_and_quickcheck_v1 |
| 20261205124500 | ehos_task_invariant_hardening_v1 |
| 20261205124546 | ehos_rls_privilege_assurance_v1 |
| 20261205133936 | ehos_web_one_time_publication_gate |
| 20261205134141 | ehos_web_publication_permission_cleanup |\n| 20261205144036 | ehos_private_helper_anon_execute_restriction_v1 |

**Source-of-truth gap:** the connected GitHub repository did not contain the SQL source files for these applied migrations when inspected. The live database records their versions and names, but the migration definitions have not yet been recovered into version control. Do not replay or recreate production schema from this manifest alone. Before further schema changes, reconstruct and independently diff the full schema, then commit an ordered, reviewed migration baseline suitable for a clean disposable database.

## Deployed Edge Functions captured

Current production source snapshots are stored under `supabase/functions/`:
- `ehos-app` (legacy endpoint retired; JWT verification enabled, returns 410 after authentication)
- `ehos-console` (read-only HTML assurance console)
- `ehos-founder-invite-once` (inert 410 endpoint; JWT verification enabled)
- `ehos-quickcheck` (public read-only diagnostic; JWT verification disabled)
- `ehos-acceptance-tests` version 2 (POST-only protected rollback suite; JWT verification enabled; SDK pinned to 2.120.0; strict EHOS-origin CORS)

Snapshots are copied from the live Supabase function configuration at the verification time. They must be compared with deployed hashes before a future deployment.

## Observed controls

- 31 EHOS public tables report RLS enabled and FORCE RLS enabled.
- Direct INSERT/UPDATE/DELETE/TRUNCATE table privileges are absent for anon and authenticated roles across the 31 EHOS tables.
- Global pause = true.
- Integration pause = true.
- AI execution = false.
- Test mode = true.
- Governance MFA requirement = true.
- Founder identity is confirmed and has an active Exodus founder membership.
- Founder TOTP factor is now verified; one AAL2 founder session was present at the 5 December 2026, 18:31:40 UTC verification.
- Supabase security advisor reported leaked-password protection disabled (warning).
- No authenticated tenant-isolation proof with two independent real users is recorded.\n- Database acceptance suite: 11/11 assertions passed in SQL rollback-only execution with transaction-local synthetic founder/AAL2 claims. This is not the protected HTTP test using the real browser JWT.\n- Protected function CORS/identity negatives: approved origin preflight 204; foreign origin 403; anonymous POST 401. Anonymous SELECT on ehos_companies denied.\n- Anonymous EXECUTE was revoked from private audit-hash, company-access, founder-check and MFA helper functions; authenticated execution remains granted. The intentionally public read-only quickcheck helper remains callable by anon. Post-change privilege checks and the database quickcheck passed.\n- Founder Gateway now applies a 60-minute local cooldown after an accepted sign-in request or HTTP 429, respecting a server Retry-After value when present.

## Limitations

A successful migration history query is not proof that migrations can recreate the database. A deployed Edge Function snapshot is not proof of a reproducible local build. A diagnostic PASS is not a penetration test or production certification.

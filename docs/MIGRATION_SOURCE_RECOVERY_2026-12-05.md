# EHOS migration source recovery record

**Date:** 5 December 2026  
**Supabase project:** `hcbavldplxzeetmvtymh`  
**Git repository:** `kelefetswemkhumalo-lang/exodus-holdings-operating-system`  
**Disposition:** Source recovery complete; clean rebuild verification pending.

## Executive result

**Current archive status (20:30 UTC): 16 of 16 applied migration files, totalling 143,971 SQL characters, are committed and compare exactly with the production migration ledger.** The first-stage 14-file recovery is preserved below as historical evidence; migrations 15 and 16 are recorded in the subsequent-migrations section.

The initial repository inspection found that the first 13 applied production migration files were not present in Git. The live Supabase migration ledger retained the original SQL in `supabase_migrations.schema_migrations.statements[1]`.

The SQL payloads were recovered directly from that ledger, committed under their original versioned filenames in `supabase/migrations/`, then fetched back from GitHub and compared against the database ledger.

**Result: 14 of 14 files match byte-for-byte; 140,469 SQL characters recovered.**

## Recovered sequence

| Order | Version | Name | SQL characters |
|---:|---|---|---:|
| 1 | 20261205122111 | `ehos_quickcheck_foundation` | 921 |
| 2 | 20261205122453 | `ehos_foundation_v1_fail_closed` | 18,848 |
| 3 | 20261205122609 | `ehos_security_hardening_v1` | 13,259 |
| 4 | 20261205122721 | `ehos_diagnostic_assurance_v1` | 4,548 |
| 5 | 20261205123455 | `ehos_workforce_governance_v1` | 53,081 |
| 6 | 20261205123538 | `ehos_foreign_key_index_hardening_v1` | 2,469 |
| 7 | 20261205123703 | `ehos_workflow_safety_corrections_v1` | 12,740 |
| 8 | 20261205124006 | `ehos_approval_state_mapping_fix_v1` | 2,950 |
| 9 | 20261205124240 | `ehos_reusable_acceptance_and_quickcheck_v1` | 17,306 |
| 10 | 20261205124500 | `ehos_task_invariant_hardening_v1` | 5,237 |
| 11 | 20261205124546 | `ehos_rls_privilege_assurance_v1` | 7,723 |
| 12 | 20261205133936 | `ehos_web_one_time_publication_gate` | 185 |
| 13 | 20261205134141 | `ehos_web_publication_permission_cleanup` | 196 |
| 14 | 20261205144036 | `ehos_private_helper_anon_execute_restriction_v1` | 1,006 |

## Verification protocol

1. Query the ordered production migration ledger for version, name and the first stored SQL statement.
2. Validate that all 14 expected versions are present in strictly increasing order.
3. Create Git blobs from the exact SQL strings and add all 14 files to the repository in one commit.
4. Fetch all 14 committed files from GitHub.
5. Compare each retrieved file with the corresponding migration-ledger SQL string using exact string equality.
6. Record per-file character length and Git blob SHA in the verification output.

All 14 exact-equality comparisons returned true.

## Safety boundary

- No recovered migration was executed during this source-recovery operation.
- No production schema or data was changed by this operation.
- The temporary Storage upload permission migration and its cleanup migration remain in their original order because they are part of the actual applied history.
- Do not cherry-pick or replay a single historical migration against production.
- Do not treat source recovery as proof of reproducible installation.

## Remaining rebuild validation

A clean replay test is still required. It must run against an isolated disposable PostgreSQL/Supabase environment, never the live production database. The replay must verify:

- All migrations apply in strict version order without manual intervention.
- The resulting tables, columns, constraints, indexes, triggers, functions, grants, policies and control defaults match the live production schema.
- All 31 EHOS tables have RLS enabled and FORCE RLS.
- The 11-assertion acceptance suite passes in a rollback-only test scope.
- The audit chain remains valid.
- Execution controls remain fail-closed.
- No secret, external provider or paid service is required.

The available connected tools do not provide a disposable PostgreSQL/Supabase database for this test. The replay has not been claimed as complete.


## Subsequent applied migrations — 5 December 2026

After the original 14-file recovery, two further migrations were applied and archived from the live Supabase migration ledger:

| Version | Name | SQL characters | Verification |
|---|---|---:|---|
| 20261205195332 | `ehos_default_privilege_hardening_v1` | 630 | Fetched from GitHub and compared byte-for-byte with the live migration ledger |
| 20261205195656 | `ehos_tenant_probe_single_flight_lock_v1` | 2,872 | Fetched from GitHub and compared byte-for-byte with the live migration ledger |

These are migrations 15 and 16 in the live sequence. Combined repository migration archive: **16 files, 143,971 SQL characters**. Source recovery does not imply that a clean disposable database replay has been completed; that rebuild gate remains blocked. Neither migration was replayed against production after application.

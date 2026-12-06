# EHOS migration source recovery record

**Date:** 6 December 2026  
**Supabase project:** `hcbavldplxzeetmvtymh`  
**Git repository:** `kelefetswemkhumalo-lang/exodus-holdings-operating-system`  
**Disposition:** Source archive complete; clean rebuild verification pending.

## Executive result

All **18 of 18** production-applied migration SQL payloads have been recovered from `supabase_migrations.schema_migrations.statements[1]`, committed under their original versioned filenames in `supabase/migrations/`, fetched back from GitHub and compared byte-for-byte with the corresponding production ledger strings.

Total source recovered: **145,271 SQL characters**.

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
| 15 | 20261205195332 | `ehos_default_privilege_hardening_v1` | 630 |
| 16 | 20261205195656 | `ehos_tenant_probe_single_flight_lock_v1` | 2,872 |
| 17 | 20261205204732 | `ehos_tenant_probe_service_role_minimum_grants_v1` | 676 |
| 18 | 20261206070335 | `ehos_retire_tenant_probe_revoke_service_role_grants_v1` | 624 |
| **Total** | **18 applied migrations** | **18/18 exact** | **145,271** |

## Verification protocol
1. Query the production migration ledger in ascending version order.
2. Read the exact stored SQL string for every applied version.
3. Validate the full expected version sequence and non-empty payloads.
4. Commit each SQL payload using its original version and migration name.
5. Fetch every file back from GitHub.
6. Compare fetched content to the exact production ledger string.

**Result: all 18 comparisons returned exact equality.** The latest file is `20261206070335_ehos_retire_tenant_probe_revoke_service_role_grants_v1.sql`.

## Safety boundary
- Source recovery did not execute SQL.
- The separate retirement migration was applied once through Supabase; it revokes temporary probe grants and drops temporary probe infrastructure.
- No historical migration was replayed against production.
- Source integrity does not prove a new environment can be rebuilt.

## Remaining rebuild validation

A clean replay must run against an isolated disposable PostgreSQL/Supabase target, never current production. It must verify all 18 migrations in strict order, full schema and security parity, 31/31 RLS + FORCE RLS, the rollback-only acceptance suite, audit validity and fail-closed controls.

No disposable PostgreSQL/Supabase target is available through the connected tools in this session. The rebuild gate remains BLOCKED.

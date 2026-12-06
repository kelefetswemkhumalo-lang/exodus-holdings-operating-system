# EHOS deployed Supabase state

**Project:** `hcbavldplxzeetmvtymh`  
**Checked:** 6 December 2026  
**Status:** Active commissioning environment; operational release HOLD.

## Applied migration archive

All 25 applied migrations are committed under `supabase/migrations/`. The prior 20 sources and the five 6 December diagnostic-hardening sources are mirrored against the exact `statements[1]` SQL payloads in `supabase_migrations.schema_migrations`.

| # | Version | Migration | SQL characters |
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
| 19 | 20261206084030 | `ehos_idempotent_founder_review_submission_v1` | 15,404 |
| 20 | 20261206085245 | `ehos_idempotent_task_dependency_audit_v1` | 13,736 |
| 21 | 20261206092524 | `ehos_add_minimal_public_health_status_v1` | 592 |
| 22 | 20261206092630 | `ehos_restrict_anonymous_diagnostic_execution_v1` | 137 |
| 23 | 20261206092754 | `ehos_isolate_public_health_definer_helper_v1` | 960 |
| 24 | 20261206093327 | `ehos_revoke_authenticated_detailed_diagnostics_v1` | 155 |
| 25 | 20261206093745 | `ehos_gate_audit_verification_to_founder_aal2_v1` | 1,150 |
| **Total** | **25 migrations** | **25/25 exact** | **177,405** |

No recovered migration was replayed against production. An isolated clean-database rebuild remains outstanding.

## Live Edge Functions

| Function | Version | JWT verification | Current purpose |
|---|---:|---|---|
| `ehos-app` | 4 | Required | Legacy endpoint, inert 410 |
| `ehos-console` | 6 | Not required | Public minimal health-only page |
| `ehos-founder-invite-once` | 2 | Required | Inert 410; no invitation logic |
| `ehos-quickcheck` | 4 | Not required | Public minimal health signal only |
| `ehos-acceptance-tests` | 2 | Required | Authenticated founder rollback-only acceptance suite |
| `ehos-tenant-isolation-tests` | 8 | Required | Retired temporary probe; inert 410 |

The temporary tenant-probe code was retired after its successful run. Its service-role grants were revoked; its lock functions and table were dropped. The retired endpoint contains no service-role key or temporary Auth-user creation logic.

## Live database checks

- 31 EHOS public tables.
- 31 tables with RLS enabled and FORCE RLS.
- 31 SELECT RLS policies.
- No direct anon/authenticated table DML grants.
- 4 company/entity records; AURA is not present in the current company register.
- 14 specialist role definitions.
- 10 governed workflow RPC entry points.
- Foreign-key index diagnostic: zero unindexed foreign keys.
- Founder identity confirmed; active Exodus founder membership; verified TOTP; AAL2 session.
- Audit table: two persistent records; chain valid and head matches.
- Post-tenant-test residue: zero temporary test users, memberships, sentinel exceptions and tasks.
- Database quickcheck: `ok=true`.
- Public health RPC: returns only `ok` and `status`; direct SQL smoke test returned `FOUNDATION_HEALTHY`.
- Detailed quick-check public and private functions: EXECUTE revoked from both `anon` and `authenticated`; database-owner execution retained for the private health calculation.
- Anonymous execution of detailed `public.ehos_quickcheck()` and `private.ehos_quickcheck_internal()` is revoked. Authenticated founder diagnostic access is retained.
- Public health wrapper is `SECURITY INVOKER`; elevated calculation is isolated in `private.ehos_public_health_internal()` with an empty search path.

## Execution controls

| Control | Live value |
|---|---|
| global_pause | true |
| integration_pause | true |
| ai_execution_enabled | false |
| require_mfa_for_governance | true |
| test_mode | true |

## Tenant-isolation result

The founder-authenticated v7 probe used two temporary Auth identities and two real Supabase JWTs through the Data API. All 11 assertions passed across the tested AION/PHUNGA company, membership, exception, release-gate and shared-agent registry visibility rules. Cleanup was complete, audit count unchanged, no email sent and no business workflow invoked.

This result validates only the tested Data API SELECT surfaces. Other company-scoped tables and every security-sensitive RPC/write path require separate tests.

## Privilege cleanup after probe

The service-role SELECT/INSERT/DELETE grants added solely for the temporary probe were revoked from `ehos_companies`, `ehos_audit_events`, `ehos_agents`, `ehos_release_gates`, `ehos_memberships` and `ehos_exceptions`. The `public.commissioning_probe_locks` table and its two helper RPCs were dropped. Catalog checks report no service-role SELECT/INSERT/UPDATE/DELETE on those six tables.

## Open risks

- Supabase security advisor warning: leaked-password protection disabled. EHOS remains passwordless-only; no paid upgrade is authorised.
- Supabase RLS advisor flags `private.ehos_audit_chain_head` because RLS is disabled. Direct catalogue checks found no anon/authenticated SELECT or DML table privileges, but private-schema API exposure is not confirmed. RLS was not automatically enabled pending review of the audit-chain function path and a policy design.
- Clean migration replay in an isolated disposable database not performed.
- Backup script not executed; no backup artifact exists; restore drill not performed.
- `pg_cron` and `pg_net` are absent; watchdog/stale-run scheduling is not active.
- Full SECURITY DEFINER and all-RPC authorisation review remains incomplete.
- Independent penetration test and workflow-specific legal/compliance review remain outstanding.
- Full Chief of Staff write workflows and agent runtime are not commissioned.

## Public diagnostic hardening — 6 December 2026

The previous public quick-check returned the full diagnostic payload and the public console displayed it. This was reduced to a minimal health-only contract. The five additional migrations bring the archive to 25/25 applied sources and 177,405 SQL characters. `ehos-quickcheck` is live at v4 and `ehos-console` at v6. The public path no longer emits company, user or agent counts, audit-chain detail, diagnostic inventory or pause/AI control values. Both anonymous and authenticated execution of the former detailed quick-check functions is denied; only the database owner retains the diagnostic path for internal health evaluation. The public health wrapper is invoker-security; the minimal health calculation sits in a private-schema helper. The public audit-chain verification RPC is now founder/AAL2-gated; the raw private audit verifier is not executable by either API role. See `docs/PUBLIC_DIAGNOSTICS_HARDENING_2026-12-06.md`.

## Audit-chain verification access

`public.ehos_verify_audit_chain()` remains an authenticated `SECURITY INVOKER` wrapper, but now delegates to a private `SECURITY DEFINER` helper which checks `auth.uid()`, group-founder membership and AAL2 before returning chain-integrity statistics. Direct execution of `private.ehos_verify_audit_chain_internal()` is revoked from `anon` and `authenticated`. Internal owner-side calls used by acceptance and health diagnostics remain available.

## Interpretation

Founder authentication, protected acceptance and the tested tenant-isolation Data API scope are verified. The governed command workspace and exact migration source archive are delivered. EHOS remains a controlled commissioning platform, not a production-ready autonomous operating system.


## Command workspace integration — 6 December 2026

The Founder Gateway exposes the authenticated Chief of Staff command workspace with 11 RLS-scoped SELECT sources and six manually invoked workflow actions:
- `ehos_create_task`: task intake with idempotency key and server-side pause/company/MFA/workspace/agent checks.
- `ehos_add_evidence`: evidence submission for open tasks; records remain PENDING.
- `ehos_verify_evidence`: AAL2 group-founder verification; self-verification denied; rejection reason required by the UI.
- `ehos_transition_task`: task-state progression through the database FSM with a mandatory reason; terminal founder states are not exposed as generic transitions.
- `ehos_submit_for_founder`: founder-review submission with task-row serialization and same-proposer idempotent replay.
- `ehos_decide_approval`: AAL2 group-founder decision; independent proposer, pending state, no-self-approval and rationale checks.

No direct table DML is exposed. The six UI actions are integrated but not positively exercised against live business records. The current database contains zero tasks, approval requests and evidence items; global and integration pauses remain ON. No workflow record or switch was changed during this build.


## Founder-review idempotency migration — 6 December 2026

- Applied migration: `20261206084030_ehos_idempotent_founder_review_submission_v1`.
- Added unique partial index `ehos_approval_requests_one_pending_per_task_idx` on `(company_id, task_id)` where `status='PENDING'`.
- Replaced `private.ehos_submit_for_founder_internal` with a task-row-locked, same-proposer idempotent replay path. A second submission for a task with a pending request returns that request; a different proposer cannot create another pending request.
- Preserved the public RPC signature and permission boundary. Authenticated execution remains allowed through the wrapper; anonymous execution is denied.
- Expanded the rollback-only acceptance suite with `founder_submission_idempotency`; all 12 assertions passed in the database test harness.
- No production task, approval, evidence or audit record was added by the migration/test. The acceptance fixtures rolled back.

# EHOS deployed Supabase state

**Project:** `hcbavldplxzeetmvtymh`  
**Checked:** 6 December 2026  
**Status:** Active commissioning environment; operational release HOLD.

## Applied migration archive

All 58 applied migrations are committed under `supabase/migrations/`. Each source was reconciled against the exact `statements[1]` SQL payload in `supabase_migrations.schema_migrations`; the migration filenames use the database's exact version identifiers.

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
| 26 | 20261206130915 | `ehos_zero_cost_manual_execution_lane_v1` | 29,627 |
| 27 | 20261206131037 | `ehos_manual_execution_acceptance_suite_v1` | 16,186 |
| 28 | 20261206131205 | `ehos_manual_run_claim_existing_in_progress_tasks_v1` | 7,346 |
| 29 | 20261206131356 | `ehos_founder_controlled_company_access_management_v1` | 5,668 |
| 30 | 20261206131636 | `ehos_harden_manual_lane_intake_and_membership_validation_v1` | 7,949 |
| 31 | 20261206132701 | `ehos_harden_manual_execution_retries_and_membership_v1` | 26,834 |
| 32 | 20261206132821 | `ehos_manual_execution_idempotency_acceptance_v1` | 18,107 |
| 33 | 20261206133427 | `ehos_founder_aal2_manual_lane_activation_and_kill_switch_v1` | 8,398 |
| 34 | 20261206133544 | `ehos_manual_lane_activation_acceptance_v1` | 19,327 |
| 35 | 20261206133905 | `ehos_index_manual_run_claimed_by_user_id_v1` | 151 |
| 36 | 20261206134627 | `ehos_require_independent_operator_for_manual_lane_v1` | 8,809 |
| 37 | 20261206134658 | `ehos_acceptance_independent_operator_and_auto_pause_v1` | 21,060 |
| 38 | 20261206134831 | `ehos_require_independent_operator_for_manual_lane_v1` | 8,705 |
| 39 | 20261206135044 | `ehos_correct_last_operator_auto_pause_acceptance_v1` | 21,893 |
| 40 | 20261206135556 | `ehos_enforce_manual_lane_safety_on_every_write_v1` | 27,052 |
| 41 | 20261206135654 | `ehos_acceptance_manual_lane_continuous_safety_guards_v1` | 24,764 |
| 42 | 20261206143949 | `ehos_founder_hierarchy_aura_chief_of_staff_and_venture_workforces_v1` | 18,128 |
| 43 | 20261206144050 | `ehos_assign_group_chief_of_staff_to_operating_ventures_v1` | 811 |
| 44 | 20261206144402 | `ehos_founder_only_manual_lane_activation_and_acceptance_v1` | 30,088 |
| 45 | 20261206144626 | `ehos_founder_review_of_manual_specialist_outputs_v1` | 9,798 |
| 46 | 20261206144854 | `ehos_assign_group_shared_specialists_to_exodus_parent_v1` | 776 |
| 47 | 20261206145042 | `ehos_acceptance_founder_only_chief_of_staff_execution_and_review_v1` | 30,111 |
| 48 | 20261206145119 | `ehos_return_founder_review_evidence_and_artifact_references_v1` | 7,979 |
| 49 | 20261206153619 | `ehos_chief_of_staff_plan_delegation_and_synthesis_v1` | 20,692 |
| 50 | 20261206153901 | `ehos_guard_chief_of_staff_release_with_all_manual_lane_switches_v1` | 4,129 |
| 51 | 20261206153959 | `ehos_acceptance_chief_of_staff_plan_dependency_release_v1` | 36,923 |
| 52 | 20261206154032 | `ehos_fix_chief_of_staff_plan_replay_jsonb_count_v1` | 14,387 |
| 53 | 20261206154227 | `ehos_consistent_chief_of_staff_plan_replay_assurance_marker_v1` | 14,437 |
| 54 | 20261206162236 | `ehos_harden_audit_chain_head_rls_and_index_plan_foreign_keys_v1` | 888 |
| 55 | 20261206162313 | `ehos_refresh_foundation_quickcheck_seed_expectations_v1` | 11,117 |
| 56 | 20261206174805 | `ehos_require_aal2_for_task_transitions_v1` | 2,338 |
| 57 | 20261206175610 | `ehos_require_reason_for_task_transitions_v1` | 2,362 |
| 58 | 20261206180707 | `ehos_protect_specialist_operating_standard_v1` | 51,619 |
| **Total** | **58 migrations** | **58/58 exact** | **685,864** |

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

- 33 EHOS public tables.
- 33 tables with RLS enabled and FORCE RLS.
- 33 SELECT RLS policies.
- No direct anon/authenticated table DML grants (verified zero tables with direct INSERT/UPDATE/DELETE privileges for either API role).
- 5 company/entity records: Exodus Holdings, AION, AURA and PHUNGA as four operating entities, plus Future Ventures as a template. AURA has an active default workspace.
- 15 configured workforce roles: 14 specialist roles plus group Chief of Staff.
- 17 founder-UI RPC call routes covering task, evidence, approval, manual execution/review, plan acceptance, dependency-ready release, command intake, lane governance and optional company membership.
- Foreign-key index diagnostic: zero unindexed foreign keys.
- Founder identity confirmed; active Exodus founder membership; verified TOTP; AAL2 session.
- Audit table: two persistent records; chain valid and head matches.
- Post-tenant-test residue: zero temporary test users, memberships, sentinel exceptions and tasks.
- Database quickcheck: `ok=true`; the detailed owner-side check returns `FOUNDATION_HEALTHY` after refreshing stale 31-table/4-entity/14-role expectations to the current 33-table/five-entity/15-role foundation.
- All 33 public tables have RLS enabled and FORCE RLS; the private audit-chain head also has RLS enabled and FORCE RLS.
- Five previously unindexed foreign keys on `ehos_chief_of_staff_plans` now have supporting indexes; the live FK diagnostic reports zero unindexed public foreign keys.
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
- The private audit-chain head has RLS enabled and FORCE RLS. It intentionally has no client RLS policy and no direct `anon`/`authenticated` table privileges; the Supabase advisor therefore reports an informational `rls_enabled_no_policy` finding, not an exposed table. Before release, verify in Supabase Dashboard → Settings → API that `private` is absent from the PostgREST Exposed schemas list. The SQL session did not expose the live PostgREST schema configuration, and several narrowly scoped private SECURITY DEFINER helpers have `EXECUTE` grants to `authenticated` for internal wrapper/policy use. Do not add a client policy or revoke those grants without tracing every caller and re-running the acceptance suite.
- Clean migration replay in an isolated disposable database not performed.
- Backup script not executed; no backup artifact exists; restore drill not performed.
- `pg_cron` and `pg_net` are absent; watchdog/stale-run scheduling is not active.
- Full SECURITY DEFINER and all-RPC authorisation review remains incomplete.
- Independent penetration test and workflow-specific legal/compliance review remain outstanding.
- General autonomous agent runtime, provider orchestration, customer communications and financial automation are not commissioned.
- One Auth user is currently present (the founder). Founder-only manual-lane activation is supported; a second Auth user is not required. Additional company memberships are optional for delegated maker-checker execution.
- Founder-only manual-lane activation controls are deployed but remain unused; current live manual switches are OFF.

## Chief of Staff plan and dependency orchestration — 6 December 2026

- Added `public.ehos_chief_of_staff_plans` with company-scoped SELECT RLS, FORCE RLS and no direct API-role DML.
- Added `ehos_accept_chief_of_staff_plan`: founder AAL2 accepts a version 1.0 structured plan from the founder's completed zero-cost role-15 manual run. The server validates 1–12 work items, each specialist's company assignment, acceptance criteria and dependency references; it creates specialist tasks plus a synthesis task, links dependency edges and records the founder's plan decision and provenance.
- Only root work items enter QUEUED after the founder approves the plan. Downstream tasks remain SCOPED until their prerequisites reach COMPLETED.
- Added `ehos_release_ready_chief_of_staff_tasks`: founder AAL2 release path rechecks global pause, intake, manual execution, integration pause and AI/provider/customer/finance kill switches. It queues only tasks whose dependencies are complete and is safe to retry.
- Plan acceptance and release are idempotent/transactional; the latest 43/43 rollback-only suite exercises a two-specialist AION plan, idempotent replay, dependency release and synthesis release.
- This orchestrates governed task graphs but does not execute an AI model. The plan is manually prepared with a free interface, and specialist work is still founder-operated through the R0 manual bridge.

## Public diagnostic hardening — 6 December 2026

The previous public quick-check returned the full diagnostic payload and the public console displayed it. This was reduced to a minimal health-only contract. The 30 migrations applied after the original 25 bring the archive to 55/55 exact sources and 629,545 SQL characters. The latest two migrations enable and FORCE RLS on the private audit-chain head, add five foreign-key indexes to the Chief of Staff plan table, and refresh the internal health baseline to the current five entities, 15 roles and 33 public tables. `ehos-quickcheck` is live at v4 and `ehos-console` at v6. The public path no longer emits company, user or agent counts, audit-chain detail, diagnostic inventory or pause/AI control values. Both anonymous and authenticated execution of the former detailed quick-check functions is denied; only the database owner retains the diagnostic path for internal health evaluation. The public health wrapper is invoker-security; the minimal health calculation sits in a private-schema helper. The public audit-chain verification RPC is now founder/AAL2-gated; the raw private audit verifier is not executable by either API role. See `docs/PUBLIC_DIAGNOSTICS_HARDENING_2026-12-06.md`.

## Audit-chain verification access

`public.ehos_verify_audit_chain()` remains an authenticated `SECURITY INVOKER` wrapper, but now delegates to a private `SECURITY DEFINER` helper which checks `auth.uid()`, group-founder membership and AAL2 before returning chain-integrity statistics. Direct execution of `private.ehos_verify_audit_chain_internal()` is revoked from `anon` and `authenticated`. Internal owner-side calls used by acceptance and health diagnostics remain available.

## R0 manual execution lane — 6 December 2026

- Added manual-only run metadata to ehos_agent_runs: execution mode, claimant, idempotency key, heartbeat, 30-minute lease, checkpoint, result summary/hash, declared ZAR cost, zero-cost attestation and metering state.
- Added four AAL2-protected manual execution RPCs: ehos_start_manual_execution, ehos_heartbeat_manual_execution, ehos_complete_manual_execution and ehos_recover_expired_manual_execution.
- A manual run is recorded as MANUAL_FREE_TIER, provider MANUAL_FREE_TIER, model USER_SELECTED_FREE_UI, zero prompt/completion tokens, NOT_METERED and declared R0.00. No model API is called.
- Completion creates a manual artifact and HUMAN_ATTESTATION evidence with PENDING status, then changes the task to WAITING FOR REVIEW. Founder-claimed manual runs use the separate `FOUNDER_REVIEW_OF_AGENT_OUTPUT` provenance path and founder AAL2 review; the audit explicitly records `independent_second_person_review=false`. This is founder acceptance, not independent assurance. When another person performs delegated work, the conventional maker-checker evidence/approval path keeps founder verification and approval separate.
- Added founder-only AAL2 membership grant/revoke for existing Auth users. No self-signup or Auth user creation is provided by EHOS.
- Added founder-only AAL2 manual-lane activation/deactivation. Activation checks test mode, governance MFA, integration pause and AI/customer/finance flags. It changes only global pause, task intake and manual execution. Deactivation raises global pause and closes both manual switches.
- The pre-founder-only manual-lane acceptance version passed 28/28 rollback-only assertions. The current founder-only and plan-orchestration acceptance suite passed 43/43 rollback-only database assertions under transaction-scoped founder/AAL2 claims. This is database-function evidence, not a signed-JWT browser/Edge Function HTTP acceptance test. Last-operator revocation remains a defence-in-depth emergency pause for delegated access.
- Added index ehos_agent_runs_claimed_by_user_id_idx to support claimant foreign-key lookups.

## Current manual-lane switches

| Control | Live state |
|---|---|
| global_pause | ON |
| task_intake_enabled | OFF |
| manual_execution_enabled | OFF |
| integration_pause | ON |
| ai_execution_enabled | OFF |
| ai_provider_execution | OFF |
| external_customer_messaging | OFF |
| finance_mutations | OFF |
| require_mfa_for_governance | ON |
| test_mode | ON |

The manual lane is commissioned but not activated. The founder must use the Governance activation card in the live UI with AAL2 and the exact phrase ACTIVATE ZERO-COST MANUAL LANE. The activation RPC must execute in the founder's authenticated browser session; an administrative database connection is not a substitute for a founder session.

## Interpretation

Founder authentication, protected acceptance and the tested tenant-isolation Data API scope are verified. The governed command workspace and exact migration source archive are delivered. EHOS remains a controlled commissioning platform, not a production-ready autonomous operating system.


## Command workspace integration — 6 December 2026

The Founder Gateway exposes the authenticated Chief of Staff command workspace with 14 RLS-scoped SELECT sources, including the company-to-specialist assignment register and founder-approved plan register, and 17 founder-UI RPC call routes covering task, evidence, approval, Chief of Staff plan orchestration, manual execution/review, command intake, lane activation and optional membership administration:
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

## Founder hierarchy and venture assignment model — 6 December 2026

The live entity and role model now reflects the founder-led structure:

- **Founder:** sole principal, strategic authority and final approval.
- **Exodus Holdings:** group parent, governance, capital allocation and group-level controls.
- **Chief of Staff:** role 15, assigned to Exodus Holdings as group executive and to AION, AURA and PHUNGA as group coordinator.
- **Shared workforce:** specialist roles 1–14 are assigned to Exodus Holdings as group-shared support.
- **Dedicated venture workforce:** specialist roles 1–14 are separately assigned to AION, AURA and PHUNGA.

The `public.ehos_company_agent_assignments` register contains 60 assignment rows. The table uses RLS/FORCE RLS and a SELECT policy based on `private.ehos_has_company_access`; its policy is included in the 33 SELECT policies. Task intake and manual run start both verify that the selected specialist is actively assigned to the selected entity.

These are configured specialist roles and assignment records, not 60 running agents or autonomous workers. The current R0 mode is human-bridged: the founder manually uses a genuinely free external interface, then records and reviews the result in EHOS. EHOS does not call a model API, browse external services on the founder's behalf, or autonomously execute business actions.

The `ehos_activate_manual_lane` RPC now accepts the authenticated group founder without a second human account, but continues to require founder identity, AAL2, test mode, governance MFA, integrations paused, and AI/API, customer-messaging and finance-mutation controls OFF. Current switches remain CLOSED.

## Founder-only acceptance and Chief of Staff plan orchestration — 6 December 2026

The protected database acceptance suite was run after the founder-only and plan/delegation additions. It returned `ok=true` with **43/43 rollback-only assertions true**, including:
- Founder-only manual-lane activation and task intake with a synthetic inactive second operator;
- Role-15 Chief of Staff task creation and founder-owned manual run;
- Version 1.0 plan validation and role-to-entity assignment checks;
- Creation of two specialist work items, a synthesis task, exact parent approval provenance and idempotent plan replay;
- Dependency hold on the downstream risk task until the root operations task is completed and founder-reviewed;
- Synthesis task held until both specialist items are completed and founder-reviewed;
- Release-time checks for global pause, task intake, manual execution, integration pause and AI/provider/customer/finance restrictions;
- Manual run zero-cost attestation, founder approval, idempotency, delegated-operator auto-pause and audit-chain integrity.

**Test boundary:** the run used transaction-scoped synthetic founder/AAL2 claim settings to invoke the protected database acceptance wrapper. It validates database function branches, task/dependency transitions and rollback behaviour. It does not verify a signed JWT, Supabase PostgREST authentication, the Edge Function HTTP path or the browser's authenticated session. A real Founder Gateway AAL2 acceptance request remains a separate commissioning test.

After the test, persistent business counts remained zero: Chief of Staff plans, tasks, runs, artifacts, approvals and evidence. Five company records and 60 assignment rows remain seeded. Two persistent audit events remain; the audit chain was valid and the acceptance transaction checked 120 audit records. Ten release gates remain PENDING. All live execution controls remain fail-closed: global pause ON, task intake OFF, manual execution OFF, integration pause ON, AI execution OFF, AI-provider execution OFF, customer messaging OFF, finance mutations OFF, governance MFA required and test mode ON.

The Founder Gateway now contains a role-15 plan review form and an approved-plan register with a dependency-ready release action. The task plan is human-prepared through a genuinely free manual interface, then founder-approved. EHOS creates the specialist task graph and synthesis task; it does not invoke a model API, run unattended agents or perform external actions. Specialist tasks and synthesis still use the human-bridged R0 workflow.



## Specialist operating standard v1.0.0 — 6 December 2026

The source-controlled role playbook is `specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json`, covering roles 1–15. Its production copy is stored in the private `private.ehos_specialist_operating_standards` table and is not served under the static web root. The authenticated Founder Gateway retrieves it through `public.ehos_get_specialist_operating_standard()`, which enforces active Exodus founder membership and AAL2; the table has RLS and FORCE RLS with no direct SELECT grants to client or service roles; missing or malformed profiles block packet generation. Every packet now carries the universal research and evidence protocol plus the assigned role's mission, expertise, routine, research focus, deliverables, acceptance checks, collaboration contract, escalation triggers and authority boundary. Chief of Staff is specifically required to research material unknowns and compare evidence/options before task decomposition. Two reusable analysis lenses cover strategic capital/competitive intelligence and human systems/executive coaching; they do not add roles or authority.

Capability evolution is proposal-only: role updates require task-linked evidence, measurable benefit, new-risk assessment, acceptance and regression tests, rollback and founder review. No runtime self-modification or privilege expansion is permitted. The native Node 22 static verifier must confirm the profile schema and packet integration before merge; this draft branch has not yet passed a native test run or been deployed.


## Functional department and adaptive playbook integration — 6 December 2026

- Added a 15-department taxonomy to `specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json`, with one primary department per configured role and mandate, standard work, interfaces, outcomes and operating indicators.
- Manual work packets now display the role's functional department and its operating context. The builder validates that profile department references exist before generating a packet.
- Chief of Staff is instructed to classify directives as single-department or cross-functional and decompose them into work packages for entity-assigned specialists with explicit ownership and dependencies.
- No task-level department column or new RPC field was added. The existing version 1.0 plan JSON and database schema remain unchanged. Department adaptation is carried in the source-controlled profile, work packet and task objective/handoff.
- The static verifier now checks all 15 role-to-department mappings, department definitions and Chief of Staff cross-functional adaptation. This verifier has not yet been executed natively under Node 22.

## Governance transition MFA hardening — 6 December 2026

Migration `20261206174805_ehos_require_aal2_for_task_transitions_v1` updates the internal task-transition RPC so that every generic task-state transition requires AAL2 whenever `require_mfa_for_governance` is ON. A missing control row fails closed. Dedicated founder-only paths remain responsible for `WAITING FOR FOUNDER` and `COMPLETED`; the existing task FSM continues to validate legal state transitions and dependencies.

A rollback-free, non-mutating claim test exercised the public transition RPC with a synthetic AAL1 founder claim and confirmed `MFA_AAL2_REQUIRED` before task lookup. A second migration now requires a nonblank 5–1,000 character reason at the database boundary and records the trimmed rationale in the audit payload. Rollback-only claims confirmed null rationale returns `VALID_TRANSITION_REASON_REQUIRED` and a valid rationale reaches `TASK_NOT_FOUND` for a random UUID. A synthetic AAL2 claim reached task lookup and returned `TASK_NOT_FOUND` for a random non-existent UUID. No task row, control, audit record or production business record was changed by this check. The migration is archived exactly as applied; no task or execution control was activated.

## Protected specialist playbooks — 6 December 2026

The machine-readable v1.0.0 source is maintained at `specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json`, outside Render's published `web/` directory. Migration `20261206180707_ehos_protect_specialist_operating_standard_v1` stores the exact registry in `private.ehos_specialist_operating_standards`. The private table has RLS enabled and FORCE RLS, and no direct SELECT grant to `anon`, `authenticated` or `service_role`.

The only application read path is `public.ehos_get_specialist_operating_standard()`. It is SECURITY DEFINER with an empty search path, requires an active Exodus group founder and AAL2, and has EXECUTE revoked from PUBLIC and `anon`; authenticated sessions may invoke the function, but the function itself enforces founder/AAL2 before returning the registry. The Founder Gateway now obtains the playbook through this RPC. The public static JSON file and public download link were removed.

The browser shares a founder-identity-bound promise only while a protected registry read is in flight, then discards it immediately after success or failure. Each later packet build calls the database again, so current founder membership and AAL2 are rechecked. The cache is invalidated on every Supabase auth-state transition (including sign-in, token refresh, MFA verification and sign-out) and on explicit sign-out. A read that completes after the founder identity/AAL2 state changes is discarded; a stale request cannot clear a newer session's in-flight request. This is not secure memory erasure and does not replace endpoint-level authorisation. The cache is invalidated on every Supabase auth-state transition (including sign-in, token refresh, MFA verification and sign-out) and on explicit sign-out. A read that completes after the founder identity/AAL2 state changes is discarded; a stale request cannot clear a newer session's cache. This reduces cross-session residue in the page but is not secure memory erasure and does not replace a browser reload or endpoint-level authorisation.

Rollback-only database checks confirmed: an AAL1 founder claim is rejected with `MFA_AAL2_REQUIRED`; a synthetic AAL2 founder claim retrieves the 15-role/15-department registry; a non-founder AAL2 claim is rejected with `GROUP_FOUNDER_REQUIRED`. Catalogue checks confirm RLS and FORCE RLS, no direct SELECT privilege for client/service roles, no anonymous RPC execution and authenticated RPC execution. These synthetic-claim checks are not a substitute for a real signed-JWT PostgREST/browser test.


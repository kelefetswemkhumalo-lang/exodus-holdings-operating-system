import { readFile, readdir } from "node:fs/promises";
import { Script } from "node:vm";
import assert from "node:assert/strict";

const read = (relative) => readFile(new URL(relative, import.meta.url), "utf8");
const [html, databaseTypes, retiredProbe, retirementMigration, backupDoc, backupScript, deployedState, quickcheckEdge, consoleEdge, publicHealthMigration, diagnosticRestrictionMigration, healthIsolationMigration, authenticatedDiagnosticRestrictionMigration, auditVerificationMigration, manualExecutionMigration, manualAcceptanceMigration, manualClaimFixMigration, membershipManagementMigration, manualIntakeHardeningMigration, manualRetryMigration, manualIdempotencyAcceptanceMigration, manualLaneActivationMigration, manualLaneActivationAcceptanceMigration, manualRunIndexMigration, independentOperatorMigration, independentOperatorAcceptanceMigration, independentOperatorRefreshMigration, correctedAutoPauseAcceptanceMigration, founderHierarchyMigration, chiefOfStaffVentureAssignmentsMigration, founderOnlyActivationMigration, founderReviewMigration, sharedSpecialistsMigration, founderCosAcceptanceMigration, founderReviewReferencesMigration, cosPlanMigration, cosReleaseSafetyMigration, cosPlanAcceptanceMigration, cosPlanReplayFixMigration, cosPlanReplayMarkerMigration, auditChainIndexRlsMigration, quickcheckRefreshMigration, taskTransitionMfaMigration, taskTransitionReasonMigration, specialistStandardProtectionMigration, specialistOperatingProfilesSource, specialistOperatingStandardDoc] = await Promise.all([
  read("../web/index.html"),
  read("../src/types/database.types.ts"),
  read("../supabase/functions/ehos-tenant-isolation-tests/index.ts"),
  read("../supabase/migrations/20261206070335_ehos_retire_tenant_probe_revoke_service_role_grants_v1.sql"),
  read("../docs/BACKUP_AND_RESTORE.md"),
  read("./backup-db.sh"),
  read("../supabase/DEPLOYED_STATE.md"),
  read("../supabase/functions/ehos-quickcheck/index.ts"),
  read("../supabase/functions/ehos-console/index.ts"),
  read("../supabase/migrations/20261206092524_ehos_add_minimal_public_health_status_v1.sql"),
  read("../supabase/migrations/20261206092630_ehos_restrict_anonymous_diagnostic_execution_v1.sql"),
  read("../supabase/migrations/20261206092754_ehos_isolate_public_health_definer_helper_v1.sql"),
  read("../supabase/migrations/20261206093327_ehos_revoke_authenticated_detailed_diagnostics_v1.sql"),
  read("../supabase/migrations/20261206093745_ehos_gate_audit_verification_to_founder_aal2_v1.sql"),
  read("../supabase/migrations/20261206130915_ehos_zero_cost_manual_execution_lane_v1.sql"),
  read("../supabase/migrations/20261206131037_ehos_manual_execution_acceptance_suite_v1.sql"),
  read("../supabase/migrations/20261206131205_ehos_manual_run_claim_existing_in_progress_tasks_v1.sql"),
  read("../supabase/migrations/20261206131356_ehos_founder_controlled_company_access_management_v1.sql"),
  read("../supabase/migrations/20261206131636_ehos_harden_manual_lane_intake_and_membership_validation_v1.sql"),
  read("../supabase/migrations/20261206132701_ehos_harden_manual_execution_retries_and_membership_v1.sql"),
  read("../supabase/migrations/20261206132821_ehos_manual_execution_idempotency_acceptance_v1.sql"),
  read("../supabase/migrations/20261206133427_ehos_founder_aal2_manual_lane_activation_and_kill_switch_v1.sql"),
  read("../supabase/migrations/20261206133544_ehos_manual_lane_activation_acceptance_v1.sql"),
  read("../supabase/migrations/20261206133905_ehos_index_manual_run_claimed_by_user_id_v1.sql"),
  read("../supabase/migrations/20261206134627_ehos_require_independent_operator_for_manual_lane_v1.sql"),
  read("../supabase/migrations/20261206134658_ehos_acceptance_independent_operator_and_auto_pause_v1.sql"),
  read("../supabase/migrations/20261206134831_ehos_require_independent_operator_for_manual_lane_v1.sql"),
  read("../supabase/migrations/20261206135044_ehos_correct_last_operator_auto_pause_acceptance_v1.sql"),
  read("../supabase/migrations/20261206143949_ehos_founder_hierarchy_aura_chief_of_staff_and_venture_workforces_v1.sql"),
  read("../supabase/migrations/20261206144050_ehos_assign_group_chief_of_staff_to_operating_ventures_v1.sql"),
  read("../supabase/migrations/20261206144402_ehos_founder_only_manual_lane_activation_and_acceptance_v1.sql"),
  read("../supabase/migrations/20261206144626_ehos_founder_review_of_manual_specialist_outputs_v1.sql"),
  read("../supabase/migrations/20261206144854_ehos_assign_group_shared_specialists_to_exodus_parent_v1.sql"),
  read("../supabase/migrations/20261206145042_ehos_acceptance_founder_only_chief_of_staff_execution_and_review_v1.sql"),
  read("../supabase/migrations/20261206145119_ehos_return_founder_review_evidence_and_artifact_references_v1.sql"),
  read("../supabase/migrations/20261206153619_ehos_chief_of_staff_plan_delegation_and_synthesis_v1.sql"),
  read("../supabase/migrations/20261206153901_ehos_guard_chief_of_staff_release_with_all_manual_lane_switches_v1.sql"),
  read("../supabase/migrations/20261206153959_ehos_acceptance_chief_of_staff_plan_dependency_release_v1.sql"),
  read("../supabase/migrations/20261206154032_ehos_fix_chief_of_staff_plan_replay_jsonb_count_v1.sql"),
  read("../supabase/migrations/20261206154227_ehos_consistent_chief_of_staff_plan_replay_assurance_marker_v1.sql"),
  read("../supabase/migrations/20261206162236_ehos_harden_audit_chain_head_rls_and_index_plan_foreign_keys_v1.sql"),
  read("../supabase/migrations/20261206162313_ehos_refresh_foundation_quickcheck_seed_expectations_v1.sql"),
  read("../supabase/migrations/20261206174805_ehos_require_aal2_for_task_transitions_v1.sql"),
  read("../supabase/migrations/20261206175610_ehos_require_reason_for_task_transitions_v1.sql"),
  read("../supabase/migrations/20261206180707_ehos_protect_specialist_operating_standard_v1.sql"),
  read("../specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json"),
  read("../docs/SPECIALIST_OPERATING_STANDARD.md")
]);

const migrationNames = (await readdir(new URL("../supabase/migrations/", import.meta.url)))
  .filter((name) => /^\d{14}_.+\.sql$/.test(name))
  .sort();
const specialistOperatingProfiles = JSON.parse(specialistOperatingProfilesSource);
const publicWebFiles = await readdir(new URL("../web/", import.meta.url));

const failures = [];
let passed = 0;
const check = (name, fn) => {
  try {
    fn();
    passed += 1;
    process.stdout.write("PASS  " + name + "\n");
  } catch (error) {
    failures.push({ name, message: error.message });
    process.stdout.write("FAIL  " + name + " — " + error.message + "\n");
  }
};

check("HTML document and viewport metadata", () => {
  assert.match(html, /^<!doctype html>/i);
  assert.match(html, /<meta name="viewport"/i);
  assert.match(html, /<title>EHOS/);
});

const ids = [...html.matchAll(/\s+id="([^"]+)"/g)].map((match) => match[1]);
check("DOM IDs are unique", () => {
  assert.equal(ids.length, new Set(ids).size, "Duplicate HTML id attributes found");
});

check("All static element references resolve", () => {
  const refs = [...html.matchAll(/\$\("([A-Za-z0-9_-]+)"\)/g)].map((match) => match[1]);
  const missing = [...new Set(refs.filter((id) => !ids.includes(id)))];
  assert.deepEqual(missing, [], "Missing static DOM IDs: " + missing.join(", "));
});

const modules = [...html.matchAll(/<script type="module">([\s\S]*?)<\/script>/g)];
check("Exactly one application module exists", () => assert.equal(modules.length, 1));

if (modules.length === 1) {
  check("Application module parses without syntax errors", () => {
    new Script("async function ehosModuleSyntaxCheck() {\n" + modules[0][1] + "\n}", {
      filename: "web/index.html#module"
    });
  });
}

check("Supabase SDK and PKCE configuration are pinned", () => {
  assert.match(html, /@supabase\/supabase-js@/);
  assert.match(html, /SDK_VERSION\s*=\s*"2\.120\.0"/);
  assert.match(html, /flowType:\s*"pkce"/);
  assert.match(html, /detectSessionInUrl:\s*true/);
  assert.match(html, /persistSession:\s*true/);
  assert.match(html, /autoRefreshToken:\s*true/);
});

check("Founder email is not hard-coded in the public frontend bundle", () => {
  assert.doesNotMatch(html, /id="email"[^>]*\bvalue=/i);
});

check("Founder identity, Exodus membership and AAL2 are jointly enforced", () => {
  assert.match(html, /supabase\.auth\.getUser\(\)/);
  assert.match(html, /async function verifyMembership\(userId\)/);
  assert.match(html, /\.from\("ehos_memberships"\)/);
  assert.match(html, /\.eq\("user_id",\s*userId\)/);
  assert.match(html, /row\.company_slug==="exodus"&&row\.role_code==="founder"/);
  assert.match(html, /founderMembershipVerified/);
  assert.match(html, /show\("workspacePanel",\s*founderMembershipVerified\)/);
  assert.match(html, /founderAal\s*!==\s*"aal2"/);
});

check("AAL claim is normalized to lowercase Supabase value", () => {
  assert.match(html, /decodeAal\(session\.access_token\)\)\.toLowerCase\(\)/);
  assert.match(html, /!==\s*"aal2"/);
});

check("TOTP pending-factor recovery is present", () => {
  assert.match(html, /data\?\.all/);
  assert.match(html, /data\?\.totp/);
  assert.match(html, /pendingRecovery/);
  assert.match(html, /replacePending/);
  assert.match(html, /verifyExisting/);
});

check("Read-only Chief of Staff dashboard sections exist", () => {
  for (const id of ["workspacePanel", "dash-overview", "dash-portfolio", "dash-workforce", "dash-governance", "dash-operations"]) {
    assert.ok(ids.includes(id), "Missing dashboard section: " + id);
  }
  for (const table of ["ehos_companies", "ehos_agents", "ehos_tasks", "ehos_approval_requests", "ehos_evidence_items", "ehos_exceptions", "ehos_release_gates", "ehos_system_controls", "ehos_feature_flags", "ehos_agent_runs", "ehos_company_agent_assignments", "ehos_chief_of_staff_plans", "ehos_audit_events"]) {
    assert.ok(html.includes(table), "Missing dashboard data source: " + table);
  }
  assert.match(html, /RLS-scoped/);
});

check("Founder-visible live workload snapshot is wired to the governed database projection", () => {
  for (const id of ["overviewWorkloadCard","overviewWorkloadMetrics","overviewWorkloadRows","overviewWorkloadPlans"]) {
    assert.ok(ids.includes(id), "Missing founder workload UI element: " + id);
  }
  assert.match(html, /function renderOverviewWorkload\(tasks,agents,runs,plans,companies,errors=\{\}\)/);
  assert.match(html, /renderOverviewWorkload\(tasks,agents,runs,plans,companies,/);
  assert.match(html, /data-dash-view="operations">Open full operations workboard/);
  assert.match(html, /No open tasks are currently recorded/);
  assert.match(html, /founder reviews the Chief of Staff output and explicitly accepts the work breakdown/);
  assert.match(html, /No AI\/API execution, external customer messaging or finance mutations are enabled/);
  assert.match(html, /latest 100 task records visible to this authenticated session/);
});

check("Dashboard projections match generated database types", () => {
  assert.equal(modules.length, 1);
  const app = modules[0][1];
  const start = app.indexOf("const specs = [");
  const end = app.indexOf("];", start);
  assert.ok(start >= 0 && end > start, "Dashboard query specifications missing");
  const specs = [...app.slice(start, end).matchAll(/\[\s*"([^"]+)"\s*,\s*"(ehos_[^"]+)"\s*,\s*"([^"]+)"/g)]
    .map((match) => ({ table: match[2], columns: match[3].split(",") }));
  assert.equal(specs.length, 14, "Expected fourteen dashboard data sources");

  for (const spec of specs) {
    const tableStart = databaseTypes.indexOf("      " + spec.table + ": {");
    assert.ok(tableStart >= 0, "Generated database type missing " + spec.table);
    const rowStart = databaseTypes.indexOf("        Row: {", tableStart);
    const rowEnd = databaseTypes.indexOf("        }\n        ComputedFields:", rowStart);
    assert.ok(rowStart >= 0 && rowEnd > rowStart, "Cannot parse Row type for " + spec.table);
    const declared = [...databaseTypes.slice(rowStart, rowEnd).matchAll(/^          ([A-Za-z_][A-Za-z0-9_]*)\s*:/gm)]
      .map((match) => match[1]);
    assert.deepEqual(spec.columns.filter((column) => !declared.includes(column)), [], "Missing selected field in " + spec.table);
  }
});

check("Governed workflow writes use only approved founder and manual-lane RPC contracts", () => {
  const rpcNames = [...new Set([...html.matchAll(/supabase\.rpc\("([^"]+)"/g)].map((match) => match[1]))].sort();
  assert.deepEqual(rpcNames, [
    "ehos_activate_manual_lane","ehos_add_evidence","ehos_complete_manual_execution","ehos_create_task",
    "ehos_deactivate_manual_lane","ehos_decide_approval","ehos_founder_review_manual_result","ehos_get_specialist_operating_standard",
    "ehos_grant_company_membership","ehos_heartbeat_manual_execution","ehos_recover_expired_manual_execution",
    "ehos_release_ready_chief_of_staff_tasks","ehos_revoke_company_membership","ehos_start_manual_execution","ehos_accept_chief_of_staff_plan","ehos_submit_for_founder",
    "ehos_transition_task","ehos_verify_evidence"
  ].sort());
  for (const required of [
    "Message your Chief of Staff",
    "Approve plan and create specialist tasks",
    "ehos_accept_chief_of_staff_plan",
    "ehos_release_ready_chief_of_staff_tasks",
    "renderChiefOfStaffPlans(plans,tasks,err(\"plans\"))",
    "dependency-ready work",
    "p_agent_number:15",
    "ehos_company_agent_assignments",
    "SPECIALIST_NOT_ASSIGNED_TO_ENTITY",
    "allowedAgentNumbers",
    "renderAssignmentRegistry(assignments,companies,agents",
    "updateChiefOfStaffCommand(companies,assignments,controls,flags",
    "Retry exact same instruction",
    "original payload and idempotency key are frozen",
    "ehos_founder_review_manual_result",
    "independent_second_person_review===false",
    "founderReviewManualResult",
    "manualExecutionState.integrationPaused",
    "External integrations must remain paused",
    "Submit result for founder review",
    "p_run_id:runId",
    "p_decision:decision"
  ]) assert.ok(html.includes(required), "Missing Chief of Staff/manual governance marker: " + required);
  assert.match(html, /supabase\.rpc\("ehos_create_task",\s*payload\)/);
  assert.match(html, /taskPendingPayload\s*=\s*Object\.freeze\(/);
  assert.match(html, /crypto\.randomUUID\(\)/);
  assert.match(html, /Self-approval is prohibited/);
  assert.match(html, /Self-verification is prohibited/);
  assert.match(html, /p_next_status:\s*nextStatus/);
  assert.match(html, /p_rejection_reason:/);
  assert.doesNotMatch(html, /\.from\([^)]+\)\.(?:insert|update|upsert|delete)\s*\(/);
});

check("Dashboard refresh contains no direct table mutations", () => {
  const start = html.indexOf("async function refreshDashboard()");
  const end = html.indexOf("function activateDashView", start);
  assert.ok(start >= 0 && end > start, "Dashboard refresh block not found");
  assert.doesNotMatch(html.slice(start, end), /\.(?:insert|update|upsert|delete)\s*\(/);
});

check("Tenant-isolation pass is recorded and temporary caller is removed", () => {
  assert.match(html, /Tenant isolation assurance/);
  assert.match(html, /AION \/ PHUNGA cross-company isolation/);
  assert.match(html, /VERIFIED/);
  assert.doesNotMatch(html, /runTenantTests|runTenantIsolationTests|functions\/v1\/ehos-tenant-isolation-tests/);
});

check("Tenant probe endpoint is inert and secret-free", () => {
  assert.match(retiredProbe, /TEST_RETIRED/);
  assert.match(retiredProbe, /status: 410/);
  assert.doesNotMatch(retiredProbe, /SUPABASE_SERVICE_ROLE_KEY|auth\.admin\.(?:createUser|deleteUser|generateLink)/);
  assert.match(deployedState, /ehos-tenant-isolation-tests/);
  assert.match(deployedState, /Retired temporary probe; inert 410/);
});

check("Temporary service-role grants and lock objects are removed", () => {
  assert.match(retirementMigration, /revoke select on table[\s\S]*ehos_companies[\s\S]*ehos_audit_events[\s\S]*ehos_agents[\s\S]*ehos_release_gates[\s\S]*from service_role/i);
  assert.match(retirementMigration, /revoke select, insert, delete on table[\s\S]*ehos_memberships[\s\S]*ehos_exceptions[\s\S]*from service_role/i);
  assert.match(retirementMigration, /drop function if exists public\.ehos_try_acquire_tenant_probe_lock/i);
  assert.match(retirementMigration, /drop function if exists public\.ehos_release_tenant_probe_lock/i);
  assert.match(retirementMigration, /drop table if exists public\.commissioning_probe_locks/i);
});

check("Public quick-check exposes only the minimal health RPC", () => {
  assert.match(quickcheckEdge, /rest\/v1\/rpc\/ehos_public_health/);
  assert.doesNotMatch(quickcheckEdge, /ehos_quickcheck_internal|ehos_quickcheck\(\)|auth_users|global_pause|integration_pause|ai_execution_enabled|audit_chain|agent_runs/);
  assert.match(quickcheckEdge, /PUBLIC_HEALTH_UNAVAILABLE/);
});

check("Public assurance console contains no internal diagnostic values", () => {
  assert.match(consoleEdge, /functions\/v1\/ehos-quickcheck/);
  assert.match(consoleEdge, /FOUNDATION HEALTHY/);
  assert.doesNotMatch(consoleEdge, /auth_users|global_pause|integration_pause|ai_execution_enabled|audit_chain|agent_runs|ehos_quickcheck_internal/);
});

check("Public health RPC uses an invoker wrapper and private helper", () => {
  assert.match(healthIsolationMigration, /private\.ehos_public_health_internal/);
  assert.match(healthIsolationMigration, /security invoker/i);
  assert.match(healthIsolationMigration, /security definer/i);
  assert.match(healthIsolationMigration, /set search_path = ''/);
  assert.match(healthIsolationMigration, /revoke all on function public\.ehos_public_health\(\) from public/i);
});

check("Detailed diagnostic RPC is unavailable to API roles", () => {
  assert.match(diagnosticRestrictionMigration, /revoke execute on function public\.ehos_quickcheck\(\) from anon/i);
  assert.match(diagnosticRestrictionMigration, /revoke execute on function private\.ehos_quickcheck_internal\(\) from anon/i);
  assert.match(authenticatedDiagnosticRestrictionMigration, /revoke execute on function public\.ehos_quickcheck\(\) from authenticated/i);
  assert.match(authenticatedDiagnosticRestrictionMigration, /revoke execute on function private\.ehos_quickcheck_internal\(\) from authenticated/i);
  assert.match(publicHealthMigration, /'ok'/);
  assert.match(publicHealthMigration, /'status'/);
});

check("Audit-chain verification requires founder AAL2", () => {
  assert.match(auditVerificationMigration, /auth\.uid\(\) is null or not private\.ehos_is_group_founder\(\)/i);
  assert.match(auditVerificationMigration, /private\.ehos_mfa_satisfied\(\)/i);
  assert.match(auditVerificationMigration, /security invoker/i);
  assert.match(auditVerificationMigration, /revoke execute on function private\.ehos_verify_audit_chain_internal\(\) from anon, authenticated/i);
});

check("R0 manual lane keeps AI APIs and external providers disabled", () => {
  assert.match(manualExecutionMigration, /'MANUAL_FREE_TIER'/);
  assert.match(manualExecutionMigration, /'USER_SELECTED_FREE_UI'/);
  assert.match(manualExecutionMigration, /prompt_tokens,completion_tokens/);
  assert.match(manualExecutionMigration, /'NOT_METERED'/);
  assert.match(manualExecutionMigration, /AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE/);
  assert.match(manualExecutionMigration, /AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED/);
  assert.match(manualExecutionMigration, /global_pause/);
  assert.match(manualExecutionMigration, /task_intake_enabled/);
  assert.match(manualExecutionMigration, /manual_execution_enabled/);
  assert.doesNotMatch(manualExecutionMigration, /https?:\/\/[^\s]+\/v1\/chat\/completions/i);
});

check("Manual run lease, heartbeat, completion and founder recovery are deployed", () => {
  for (const rpc of ["ehos_start_manual_execution","ehos_heartbeat_manual_execution","ehos_complete_manual_execution","ehos_recover_expired_manual_execution"]) {
    assert.ok(html.includes('supabase.rpc("' + rpc + '"'), "Missing UI RPC " + rpc);
  }
  assert.match(manualExecutionMigration, /interval '30 minutes'/);
  assert.match(manualExecutionMigration, /lease_expires_at/);
  assert.match(manualExecutionMigration, /HUMAN_REVIEW_REQUIRED/);
  assert.match(manualExecutionMigration, /declared_cost_zar=0/);
  assert.match(manualExecutionMigration, /MANUAL_LEASE_EXPIRED/);
  assert.match(manualExecutionMigration, /WAITING FOR REVIEW/);
  assert.match(manualExecutionMigration, /TIMED_OUT/);
});

check("Manual execution retries are payload-bound and duplicate-safe", () => {
  assert.match(manualRetryMigration, /IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_TASK_PAYLOAD/);
  assert.match(manualRetryMigration, /MANUAL_RUN_IDEMPOTENCY_KEY_REUSED_FOR_DIFFERENT_TASK/);
  assert.match(manualRetryMigration, /completion_artifact_id/);
  assert.match(manualRetryMigration, /completion_evidence_id/);
  assert.match(manualRetryMigration, /idempotent_replay/);
  assert.match(manualIdempotencyAcceptanceMigration, /manual_run_completion_idempotency/);
  assert.match(manualIdempotencyAcceptanceMigration, /manual_run_start_key_task_binding/);
  assert.match(manualIdempotencyAcceptanceMigration, /manual_run_recovery_idempotency/);
});

check("Membership grant/revoke is founder-only and cannot create new users", () => {
  assert.match(membershipManagementMigration, /private\.ehos_is_group_founder\(\)/);
  assert.match(membershipManagementMigration, /private\.ehos_mfa_satisfied\(\)/);
  assert.match(membershipManagementMigration, /AUTH_USER_NOT_PROVISIONED/);
  assert.match(membershipManagementMigration, /FOUNDER_CANNOT_GRANT_ROLE_TO_SELF/);
  assert.match(membershipManagementMigration, /FOUNDER_MEMBERSHIP_CANNOT_BE_REVOKED_HERE/);
  assert.match(html, /shouldCreateUser:\s*false/);
  assert.match(html, /grantCompanyMembership/);
  assert.match(html, /revokeCompanyMembership/);
  assert.doesNotMatch(html, /auth\.admin\.(?:createUser|inviteUserByEmail)/);
});

check("Maker-checker is preserved across operator and founder permissions", () => {
  assert.match(html, /workspaceCanOperate/);
  assert.match(html, /const canDecide=isPending&&!isSelf&&founderIsActive&&founderAal==="aal2"/);
  assert.match(html, /const canVerify=isPending&&!isSelf&&founderIsActive&&founderAal==="aal2"/);
  assert.match(html, /data-proposed-by=/);
  assert.match(html, /data-evidence-submitter=/);
});

check("Manual task UI is fail-closed and does not depend on integration pause being OFF", () => {
  assert.match(html, /manualExecutionState\.globalPaused/);
  assert.match(html, /manualExecutionState\.intakeEnabled/);
  assert.match(html, /manualExecutionState\.manualEnabled/);
  assert.match(html, /manualExecutionState\.aiEnabled/);
  assert.match(html, /manualExecutionState\.aiProviderEnabled/);
  assert.match(html, /integrationPaused/);
  assert.ok(html.includes("!manualExecutionState.integrationPaused"));
  assert.match(html, /EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED/);
  assert.match(html, /Copy work packet/);
  assert.match(html, /Claim task and start manual run/);
  assert.match(html, /Submit result for founder review/);
  assert.match(html, /Retry exact same result/);
  assert.match(html, /I attest this task used no paid\/metered API/);
  assert.match(html, /renderTaskQueue\(tasks,agents,runs,err\("tasks"\),err\("runs"\)\)/);
});

check("Generated database types include manual run fields and public RPCs", () => {
  for (const field of ["execution_mode","claimed_by_user_id","lease_expires_at","last_checkpoint","declared_cost_zar","zero_cost_attested","ehos_chief_of_staff_plans","child_task_map","acceptance_rationale"]) {
    assert.ok(databaseTypes.includes(field), "Missing database type field " + field);
  }
  for (const rpc of ["ehos_start_manual_execution","ehos_heartbeat_manual_execution","ehos_complete_manual_execution","ehos_recover_expired_manual_execution","ehos_grant_company_membership","ehos_revoke_company_membership","ehos_accept_chief_of_staff_plan","ehos_release_ready_chief_of_staff_tasks"]) {
    assert.ok(databaseTypes.includes(rpc), "Missing generated public function type " + rpc);
  }
});

check("Founder/AAL2 activation is bounded to the zero-cost manual lane", () => {
  assert.match(manualLaneActivationMigration, /ehos_activate_manual_lane_internal/);
  assert.match(manualLaneActivationMigration, /ehos_deactivate_manual_lane_internal/);
  assert.match(manualLaneActivationMigration, /GROUP_FOUNDER_REQUIRED/);
  assert.match(manualLaneActivationMigration, /MFA_AAL2_REQUIRED/);
  assert.match(manualLaneActivationMigration, /ACTIVATE ZERO-COST MANUAL LANE/);
  assert.match(manualLaneActivationMigration, /EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED/);
  assert.match(manualLaneActivationMigration, /AI_PROVIDER_API_EXECUTION_MUST_REMAIN_DISABLED/);
  assert.match(manualLaneActivationMigration, /CUSTOMER_MESSAGING_AND_FINANCE_MUTATIONS_MUST_REMAIN_DISABLED/);
  assert.match(manualLaneActivationMigration, /ZERO_COST_MANUAL_LANE_ACTIVATED/);
  assert.match(manualLaneActivationMigration, /ZERO_COST_MANUAL_LANE_DEACTIVATED/);
  assert.match(manualLaneActivationMigration, /set enabled=true[\s\S]*where key='global_pause'/i);
  assert.match(manualLaneActivationMigration, /set enabled=false[\s\S]*where key in \('task_intake_enabled','manual_execution_enabled'\)/i);
  assert.match(manualLaneActivationAcceptanceMigration, /manual_lane_founder_aal2_activation/);
  assert.match(manualLaneActivationAcceptanceMigration, /manual_lane_founder_aal2_emergency_deactivation/);
});

check("Founder Gateway exposes the audited activation and emergency stop", () => {
  assert.match(html, /id="manualLaneControlCard"/);
  assert.match(html, /ACTIVATE ZERO-COST MANUAL LANE/);
  assert.match(html, /id="manualLaneActivate"/);
  assert.match(html, /id="manualLaneDeactivate"/);
  assert.match(html, /supabase\.rpc\("ehos_activate_manual_lane"/);
  assert.match(html, /supabase\.rpc\("ehos_deactivate_manual_lane"/);
  assert.match(html, /renderManualLaneControls\(controls,flags/);
  assert.match(html, /manualLaneActivate.*addEventListener/);
  assert.match(html, /manualLaneDeactivate.*addEventListener/);
});

check("Manual lane activation is founder-only and retains AAL2 plus fail-closed controls", () => {
  assert.ok(founderOnlyActivationMigration.includes("private.ehos_is_group_founder()"));
  assert.ok(founderOnlyActivationMigration.includes("private.ehos_mfa_satisfied()"));
  assert.ok(!founderOnlyActivationMigration.includes("INDEPENDENT_OPERATOR_REQUIRED"));
  assert.ok(founderOnlyActivationMigration.includes("ACTIVATE ZERO-COST MANUAL LANE"));
  assert.ok(founderOnlyActivationMigration.includes("AI_PROVIDER_API_EXECUTION_MUST_REMAIN_DISABLED"));
  assert.ok(founderOnlyActivationMigration.includes("ZERO_COST_MANUAL_LANE_ACTIVATED"));
  assert.ok(founderOnlyActivationMigration.includes("manual_lane_founder_only_activation"));
  assert.ok(html.includes("The group founder may operate alone"));
  assert.ok(!html.includes("Provision a separate Auth user as a prerequisite"));
});

check("Revoking the last operator automatically closes the lane", () => {
  assert.match(independentOperatorMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
  assert.match(independentOperatorMigration, /update public\.ehos_system_controls set enabled=true where key='global_pause'/i);
  assert.match(independentOperatorMigration, /update public\.ehos_system_controls set enabled=false where key in \('task_intake_enabled','manual_execution_enabled'\)/i);
  assert.match(correctedAutoPauseAcceptanceMigration, /AUTO_PAUSE_PRECONDITION_ACTIVATION_FAILED/);
  assert.match(correctedAutoPauseAcceptanceMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
  assert.match(correctedAutoPauseAcceptanceMigration, /manual_lane_auto_pauses_after_last_operator_revoked/);
});

check("Founder-only Chief of Staff execution and review are rollback-tested in the protected acceptance suite", () => {
  for (const marker of [
    "founder_only_chief_of_staff_run_started",
    "founder_only_chief_of_staff_review_recorded",
    "founder_only_chief_of_staff_review_idempotent",
    "founder_only_review_not_misrepresented_as_independent",
    "founder_only_chief_of_staff_task_completed"
  ]) assert.ok(founderCosAcceptanceMigration.includes("'" + marker + "'"), "Missing protected acceptance marker " + marker);
  assert.ok(founderReviewMigration.includes("FOUNDER_REVIEW_OF_AGENT_OUTPUT"));
  assert.ok(founderReviewMigration.includes("GROUP_FOUNDER_REQUIRED"));
  assert.ok(founderReviewMigration.includes("MFA_AAL2_REQUIRED"));
  assert.ok(founderReviewMigration.includes("private.ehos_decide_approval_internal"));
  assert.ok(founderReviewMigration.includes("independent_second_person_review"));
  assert.ok(founderReviewReferencesMigration.includes("completion_evidence_id"));
  assert.ok(founderReviewReferencesMigration.includes("completion_artifact_id"));
});

check("Last-eligible operator revocation retains automatic emergency pause as a defence-in-depth rule", () => {
  assert.match(independentOperatorMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
  assert.match(correctedAutoPauseAcceptanceMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
  assert.match(founderOnlyActivationMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
});

check("Current founder-only acceptance suite contains the 43 expected rollback assertions", () => {
  const expected = [
    "global_pause_blocks_task_creation",
    "task_intake_control_blocks_task_creation",
    "integration_pause_does_not_block_internal_manual_intake",
    "ai_execution_flag_blocks_manual_intake",
    "manual_execution_control_blocks_run_start",
    "manual_run_idempotency",
    "manual_run_heartbeat",
    "manual_run_zero_cost_completion_and_pending_evidence",
    "manual_run_completion_idempotency",
    "manual_run_start_key_task_binding",
    "task_idempotency_payload_binding",
    "manual_run_independent_founder_approval",
    "expired_manual_run_recovery",
    "manual_run_recovery_idempotency",
    "manual_lane_founder_only_activation",
    "manual_lane_founder_aal2_activation",
    "founder_only_chief_of_staff_run_started",
    "founder_only_chief_of_staff_review_recorded",
    "founder_only_chief_of_staff_review_idempotent",
    "founder_only_review_not_misrepresented_as_independent",
    "founder_only_chief_of_staff_task_completed",
    "manual_lane_auto_pauses_after_last_operator_revoked",
    "task_intake_requires_integration_pause",
    "manual_start_requires_integration_pause",
    "manual_heartbeat_requires_integration_pause",
    "manual_completion_requires_integration_pause",
    "manual_lane_founder_aal2_emergency_deactivation",
    "company_access_predicate_isolation",
    "idempotency_replay",
    "founder_submission_idempotency",
    "dependency_cycle_rejected",
    "dependency_addition_idempotent",
    "unfinished_dependency_blocks_queue",
    "verified_evidence_and_independent_approval_complete_task",
    "completed_parent_releases_child",
    "founder_self_approval_rejected",
    "chief_of_staff_plan_acceptance_creates_task_graph",
    "chief_of_staff_plan_acceptance_is_idempotent",
    "chief_of_staff_plan_founder_approval_completes_parent",
    "chief_of_staff_root_task_queued_and_dependencies_held",
    "chief_of_staff_dependency_released_after_root_completion",
    "chief_of_staff_synthesis_released_after_all_specialists",
    "audit_chain_valid"
  ];
  assert.equal(expected.length, 43);
  for (const marker of expected) {
    assert.ok(founderCosAcceptanceMigration.includes("'" + marker + "'"), "Missing acceptance assertion " + marker);
  }
});

check("Chief of Staff plan delegation creates a validated, dependency-gated work graph", () => {
  assert.ok(cosPlanMigration.includes("create table if not exists public.ehos_chief_of_staff_plans"));
  assert.ok(cosPlanMigration.includes("enable row level security"));
  assert.ok(cosPlanMigration.includes("force row level security"));
  assert.ok(cosPlanMigration.includes("SPECIALIST_NOT_ASSIGNED_TO_ENTITY"));
  assert.ok(cosPlanMigration.includes("CHIEF_OF_STAFF_DEPENDENCY_REFERENCE_UNKNOWN_OR_SELF"));
  assert.ok(cosPlanMigration.includes("cos-plan-"));
  assert.ok(cosPlanMigration.includes("cos-synthesis-"));
  assert.ok(cosPlanMigration.includes("ehos_founder_review_manual_result"));
  assert.ok(cosPlanMigration.includes("independent_second_person_review"));
  assert.ok(html.includes("ehos_accept_chief_of_staff_plan"));
  assert.ok(html.includes("ehos_release_ready_chief_of_staff_tasks"));
  assert.ok(html.includes("data-cos-plan-accept"));
  assert.ok(html.includes("data-release-cos-plan"));
  assert.ok(html.includes("defaultChiefOfStaffPlanTemplate"));
  assert.ok(html.includes("CHIEF OF STAFF — FOUNDER-REVIEWED PLAN OUTPUT"));
  assert.ok(html.includes("const definitiveSqlState=/^(?:42501|22023|55000|P0002|23502|23503|23514|22P02)$/.test(code);"));
  assert.ok(html.includes("Preserve the exact frozen plan across timeouts, gateway failures and unknown"));
  assert.ok(html.includes("const definitive=definitiveSqlState||/CHIEF_OF_STAFF_"));
  assert.ok(html.includes("The original JSON, rationale and run key are frozen; retry will submit exactly the same plan."));
  assert.ok(!html.includes("const definitive=!!code||!!error?.status"));
});

check("Governance task transitions enforce configured AAL2 at the database boundary", () => {
  assert.match(taskTransitionMfaMigration, /require_mfa_for_governance/);
  assert.match(taskTransitionMfaMigration, /v_mfa_required IS DISTINCT FROM false/);
  assert.match(taskTransitionMfaMigration, /NOT private\.ehos_mfa_satisfied\(\)/);
  assert.match(taskTransitionMfaMigration, /MFA_AAL2_REQUIRED/);
  assert.match(taskTransitionReasonMigration, /p_reason IS NULL/);
  assert.match(taskTransitionReasonMigration, /length\(btrim\(p_reason\)\)<5/);
  assert.match(taskTransitionReasonMigration, /length\(p_reason\)>1000/);
  assert.match(taskTransitionReasonMigration, /VALID_TRANSITION_REASON_REQUIRED/);
  assert.match(taskTransitionReasonMigration, /\x27reason\x27,btrim\(p_reason\)/);
  assert.match(html, /customerMessagingEnabled:flagMap\.get\("external_customer_messaging"\)!==false/);
  assert.match(html, /financeMutationsEnabled:flagMap\.get\("finance_mutations"\)!==false/);
  assert.match(html, /manualExecutionState\.integrationPaused/);
  assert.match(html, /manualExecutionState\.customerMessagingEnabled/);
  assert.match(html, /manualExecutionState\.financeMutationsEnabled/);
  assert.match(html, /flagMap\.get\("external_customer_messaging"\)!==false\)blockers\.push\("External customer messaging must remain disabled\."/);
  assert.match(html, /flagMap\.get\("finance_mutations"\)!==false\)blockers\.push\("Finance mutations must remain disabled\."/);
});

check("Chief of Staff task release rechecks all kill switches and dependency completion", () => {
  for (const marker of [
    "global_pause","task_intake_enabled","manual_execution_enabled","integration_pause",
    "ai_execution_enabled","ai_provider_execution","external_customer_messaging","finance_mutations",
    "dependency.status<>'COMPLETED'","CHIEF_OF_STAFF_PLAN_PARENT_NOT_COMPLETED"
  ]) assert.ok(cosReleaseSafetyMigration.includes(marker), "Missing release safety guard " + marker);
  assert.ok(cosPlanAcceptanceMigration.includes("chief_of_staff_dependency_released_after_root_completion"));
  assert.ok(cosPlanAcceptanceMigration.includes("chief_of_staff_synthesis_released_after_all_specialists"));
  assert.ok(cosPlanReplayFixMigration.includes("jsonb_array_length(v_existing.plan_json->'work_items')"));
  assert.ok(!cosPlanReplayFixMigration.includes("jsonb_object_length"));
  assert.ok(cosPlanReplayMarkerMigration.includes("'independent_second_person_review',false"));
});

check("Founder → Exodus → Chief of Staff → dedicated ventures hierarchy is provisioned", () => {
  assert.ok(founderHierarchyMigration.includes("values('aura','AURA','OPERATING_VENTURE'"));
  assert.match(founderHierarchyMigration, /'chief-of-staff'/);
  assert.match(founderHierarchyMigration, /'GROUP_EXECUTIVE'/);
  assert.match(founderHierarchyMigration, /'DEDICATED_SPECIALIST'/);
  assert.match(chiefOfStaffVentureAssignmentsMigration, /'GROUP_COORDINATION'/);
  assert.match(sharedSpecialistsMigration, /'GROUP_SHARED_SPECIALIST'/);
  assert.match(founderHierarchyMigration, /SPECIALIST_NOT_ASSIGNED_TO_ENTITY/);
  assert.match(html, /Message your Chief of Staff/);
  assert.match(html, /ehos_company_agent_assignments/);
  assert.match(html, /dashAssignments/);
  const cosStart=html.indexOf("function updateChiefOfStaffCommand(");
  const cosEnd=html.indexOf("async function submitChiefOfStaffCommand()",cosStart);
  const cosFunction=html.slice(cosStart,cosEnd);
  assert.ok(cosFunction.indexOf("const assignmentAvailable")>=0);
  assert.ok(cosFunction.indexOf("if(select.value&&!assignmentAvailable)")>cosFunction.indexOf("const assignmentAvailable"), "Chief of Staff assignment must be computed before it is tested");
});

check("Manual-run owner foreign key is indexed", () => {
  assert.match(manualRunIndexMigration, /create index if not exists ehos_agent_runs_claimed_by_user_id_idx/i);
  assert.match(manualRunIndexMigration, /on public\.ehos_agent_runs\(claimed_by_user_id\)/i);
});

check("Current foundation diagnostics and audit-head controls match the deployed schema", () => {
  assert.match(auditChainIndexRlsMigration, /alter table private\.ehos_audit_chain_head[\s\S]*enable row level security/i);
  assert.match(auditChainIndexRlsMigration, /force row level security/i);
  for (const indexName of [
    "ehos_chief_of_staff_plans_accepted_by_idx",
    "ehos_chief_of_staff_plans_approval_request_id_idx",
    "ehos_chief_of_staff_plans_company_parent_run_idx",
    "ehos_chief_of_staff_plans_company_parent_task_idx",
    "ehos_chief_of_staff_plans_synthesis_task_id_idx"
  ]) assert.ok(auditChainIndexRlsMigration.includes(indexName), "Missing foreign-key index " + indexName);
  assert.match(quickcheckRefreshMigration, /v_expected integer := 33/i);
  for (const entity of ["aion","aura","exodus","future-ventures","phunga"])
    assert.ok(quickcheckRefreshMigration.includes("'" + entity + "'"), "Missing foundation entity " + entity);
  for (const role of ["operations","application-admin","document-integrity","compliance-red-team","risk-controls","finance-records","customer-support","collections-admin","security-qa","product-process","regulatory-monitor","independent-audit","reporting-intelligence","knowledge-procedures","chief-of-staff"])
    assert.ok(quickcheckRefreshMigration.includes("'" + role + "'"), "Missing workforce role " + role);
  assert.match(quickcheckRefreshMigration, /audit_head_rls/);
  assert.match(quickcheckRefreshMigration, /foreign_key_indexes/);
});

check("All applied production migration sources are present", () => {
  assert.equal(migrationNames.length, 58, "Expected exactly 58 applied production migration files");
  assert.ok(migrationNames.includes("20261206084030_ehos_idempotent_founder_review_submission_v1.sql"));
  assert.ok(migrationNames.includes("20261206085245_ehos_idempotent_task_dependency_audit_v1.sql"));
  assert.ok(migrationNames.includes("20261206092524_ehos_add_minimal_public_health_status_v1.sql"));
  assert.ok(migrationNames.includes("20261206092630_ehos_restrict_anonymous_diagnostic_execution_v1.sql"));
  assert.ok(migrationNames.includes("20261206092754_ehos_isolate_public_health_definer_helper_v1.sql"));
  assert.ok(migrationNames.includes("20261206093327_ehos_revoke_authenticated_detailed_diagnostics_v1.sql"));
  assert.ok(migrationNames.includes("20261206093745_ehos_gate_audit_verification_to_founder_aal2_v1.sql"));
  assert.ok(migrationNames.includes("20261206130915_ehos_zero_cost_manual_execution_lane_v1.sql"));
  assert.ok(migrationNames.includes("20261206131037_ehos_manual_execution_acceptance_suite_v1.sql"));
  assert.ok(migrationNames.includes("20261206131205_ehos_manual_run_claim_existing_in_progress_tasks_v1.sql"));
  assert.ok(migrationNames.includes("20261206131356_ehos_founder_controlled_company_access_management_v1.sql"));
  assert.ok(migrationNames.includes("20261206131636_ehos_harden_manual_lane_intake_and_membership_validation_v1.sql"));
  assert.ok(migrationNames.includes("20261206132701_ehos_harden_manual_execution_retries_and_membership_v1.sql"));
  assert.ok(migrationNames.includes("20261206132821_ehos_manual_execution_idempotency_acceptance_v1.sql"));
  assert.ok(migrationNames.includes("20261206133427_ehos_founder_aal2_manual_lane_activation_and_kill_switch_v1.sql"));
  assert.ok(migrationNames.includes("20261206133544_ehos_manual_lane_activation_acceptance_v1.sql"));
  assert.ok(migrationNames.includes("20261206133905_ehos_index_manual_run_claimed_by_user_id_v1.sql"));
  assert.ok(migrationNames.includes("20261206134627_ehos_require_independent_operator_for_manual_lane_v1.sql"));
  assert.ok(migrationNames.includes("20261206134658_ehos_acceptance_independent_operator_and_auto_pause_v1.sql"));
  assert.ok(migrationNames.includes("20261206134831_ehos_require_independent_operator_for_manual_lane_v1.sql"));
  assert.ok(migrationNames.includes("20261206135044_ehos_correct_last_operator_auto_pause_acceptance_v1.sql"));
  assert.ok(migrationNames.includes("20261206143949_ehos_founder_hierarchy_aura_chief_of_staff_and_venture_workforces_v1.sql"));
  assert.ok(migrationNames.includes("20261206144050_ehos_assign_group_chief_of_staff_to_operating_ventures_v1.sql"));
  assert.ok(migrationNames.includes("20261206144402_ehos_founder_only_manual_lane_activation_and_acceptance_v1.sql"));
  assert.ok(migrationNames.includes("20261206144626_ehos_founder_review_of_manual_specialist_outputs_v1.sql"));
  assert.ok(migrationNames.includes("20261206144854_ehos_assign_group_shared_specialists_to_exodus_parent_v1.sql"));
  assert.ok(migrationNames.includes("20261206145042_ehos_acceptance_founder_only_chief_of_staff_execution_and_review_v1.sql"));
  assert.ok(migrationNames.includes("20261206145119_ehos_return_founder_review_evidence_and_artifact_references_v1.sql"));
  assert.ok(migrationNames.includes("20261206153619_ehos_chief_of_staff_plan_delegation_and_synthesis_v1.sql"));
  assert.ok(migrationNames.includes("20261206153901_ehos_guard_chief_of_staff_release_with_all_manual_lane_switches_v1.sql"));
  assert.ok(migrationNames.includes("20261206153959_ehos_acceptance_chief_of_staff_plan_dependency_release_v1.sql"));
  assert.ok(migrationNames.includes("20261206154032_ehos_fix_chief_of_staff_plan_replay_jsonb_count_v1.sql"));
  assert.ok(migrationNames.includes("20261206154227_ehos_consistent_chief_of_staff_plan_replay_assurance_marker_v1.sql"));
  assert.ok(migrationNames.includes("20261206162236_ehos_harden_audit_chain_head_rls_and_index_plan_foreign_keys_v1.sql"));
  assert.ok(migrationNames.includes("20261206162313_ehos_refresh_foundation_quickcheck_seed_expectations_v1.sql"));
  assert.ok(migrationNames.includes("20261206174805_ehos_require_aal2_for_task_transitions_v1.sql"));
  assert.ok(migrationNames.includes("20261206175610_ehos_require_reason_for_task_transitions_v1.sql"));
  assert.ok(migrationNames.includes("20261206180707_ehos_protect_specialist_operating_standard_v1.sql"));
  assert.match(deployedState, /58\/58 exact/);
  assert.match(deployedState, /685,864/);
  assert.match(deployedState, /33 EHOS public tables/);
  assert.match(deployedState, /33 tables with RLS enabled and FORCE RLS/);
  assert.match(deployedState, /33 SELECT RLS policies/);
});

check("All fifteen EHOS role playbooks are versioned, complete and aligned to the database roster", () => {
  assert.equal(specialistOperatingProfiles.standard_id, "EHOS-SPECIALIST-OPERATING-STANDARD");
  assert.equal(specialistOperatingProfiles.standard_version, "1.0.0");
  const expectedCodes = [
    "operations","application-admin","document-integrity","compliance-red-team","risk-controls",
    "finance-records","customer-support","collections-admin","security-qa","product-process",
    "regulatory-monitor","independent-audit","reporting-intelligence","knowledge-procedures","chief-of-staff"
  ];
  assert.deepEqual(Object.keys(specialistOperatingProfiles.profiles).map(Number).sort((a,b)=>a-b), Array.from({length:15},(_,i)=>i+1));
  for (let i = 1; i <= 15; i += 1) {
    const profile = specialistOperatingProfiles.profiles[String(i)];
    assert.equal(profile.agent_number, i);
    assert.equal(profile.code, expectedCodes[i-1]);
    assert.ok(profile.title && profile.mission, "Role " + i + " is missing its title or mission");
    assert.ok(Array.isArray(profile.expertise) && profile.expertise.length >= 3, "Role " + i + " lacks expertise domains");
    assert.ok(Array.isArray(profile.deliverables) && profile.deliverables.length >= 3, "Role " + i + " lacks defined deliverables");
    assert.ok(Array.isArray(profile.acceptance || profile.acceptance_checks), "Role " + i + " lacks acceptance checks");
    assert.ok(Array.isArray(profile.lenses), "Role " + i + " lacks an explicit decision-lens list");
    assert.ok(profile.lenses.every(lens => specialistOperatingProfiles.decision_lenses[lens]), "Role " + i + " references an unknown decision lens");
    assert.ok(profile.department_code && specialistOperatingProfiles.departments[profile.department_code], "Role " + i + " has no valid department mapping");
    assert.ok(Array.isArray(specialistOperatingProfiles.departments[profile.department_code].standard_work), "Department standard work missing for role " + i);
    assert.ok(Array.isArray(profile.collaborates) || Array.isArray(profile.collaboration_contract), "Role " + i + " lacks collaboration rules");
    assert.ok(profile.boundaries || profile.authority_boundaries, "Role " + i + " lacks authority boundaries");
  }
  assert.ok(Array.isArray(specialistOperatingProfiles.doctrine.sequence) && specialistOperatingProfiles.doctrine.sequence.length === 8);
  assert.ok(Array.isArray(specialistOperatingProfiles.doctrine.research_protocol.rules));
  assert.equal(specialistOperatingProfiles.doctrine.authority.incremental_budget_zar, 0);
  assert.equal(specialistOperatingProfiles.doctrine.capability_evolution.mode, "PROPOSAL_ONLY");
  assert.equal(specialistOperatingProfiles.department_adaptation.mode, "TASK_AND_DEPARTMENT_ADAPTIVE");
  assert.equal(Object.keys(specialistOperatingProfiles.departments).length, 15);
  assert.ok(specialistOperatingProfiles.department_adaptation.rules.length >= 5);
  assert.ok(specialistOperatingStandardDoc.includes("Research before planning"));
  assert.ok(specialistOperatingStandardDoc.includes("Controlled capability evolution"));
});

check("Specialist playbooks are not statically published and use founder-AAL2 protected storage", () => {
  assert.ok(!publicWebFiles.includes("specialist-operating-profiles.json"), "Specialist registry must not be in the published web root");
  assert.ok(specialistOperatingProfilesSource.length > 10000, "Source-controlled specialist registry is missing");
  assert.match(specialistStandardProtectionMigration, /CREATE TABLE IF NOT EXISTS private\.ehos_specialist_operating_standards/);
  assert.match(specialistStandardProtectionMigration, /ENABLE ROW LEVEL SECURITY/);
  assert.match(specialistStandardProtectionMigration, /FORCE ROW LEVEL SECURITY/);
  assert.match(specialistStandardProtectionMigration, /REVOKE ALL ON TABLE private\.ehos_specialist_operating_standards/);
  assert.match(specialistStandardProtectionMigration, /private\.ehos_is_group_founder\(\)/);
  assert.match(specialistStandardProtectionMigration, /private\.ehos_mfa_satisfied\(\)/);
  assert.match(specialistStandardProtectionMigration, /GRANT EXECUTE ON FUNCTION public\.ehos_get_specialist_operating_standard\(\)\s+TO authenticated/);
  assert.match(specialistStandardProtectionMigration, /REVOKE ALL ON FUNCTION public\.ehos_get_specialist_operating_standard\(\)\s+FROM PUBLIC, anon/);
  assert.match(html, /supabase\.rpc\("ehos_get_specialist_operating_standard"\)/);
  assert.match(html, /function invalidateSpecialistOperatingStandard\(\)/);
  assert.match(html, /specialistOperatingStandardOwnerId !== requestingFounderId/);
  assert.match(html, /founderUserId !== requestingFounderId/);
  assert.match(html, /specialistOperatingStandardPromise === requestPromise/);
  assert.match(html, /\.finally\(\(\) => \{[\s\S]*?Each later packet rebuild rechecks current server-side membership\/AAL2[\s\S]*?invalidateSpecialistOperatingStandard\(\)/);
  assert.match(databaseTypes, /ehos_get_specialist_operating_standard:\s*\{\s*Args: Record<PropertyKey, never>\s*Returns: Json\s*\}/);
  assert.match(html, /supabase\.auth\.onAuthStateChange\(\(event, session\) => \{\s*\/\/ Invalidate every session-derived permission[\s\S]*?const eventGeneration = \+\+authSessionGeneration[\s\S]*?invalidateSpecialistOperatingStandard\(\)/);
  assert.match(html, /async function signOut\(\)[\s\S]*?invalidateSpecialistOperatingStandard\(\)/);
  assert.match(html, /verifiedAuthSessionGeneration !== authSessionGeneration/);
  assert.match(html, /authSessionGeneration !== requestingAuthGeneration/);
  assert.match(html, /const renderGeneration = \+\+renderSessionGeneration/);
  assert.match(html, /if \(!isCurrentSessionRender\(\)\) return/);
  assert.match(html, /const refreshGeneration = \+\+dashRefreshGeneration/);
  assert.match(html, /if \(!isCurrentRefresh\(\)\) return/);
  assert.match(html, /if \(!supabase \|\| !workspaceAccess \|\| verifiedAuthSessionGeneration !== authSessionGeneration\) return/);
  assert.match(html, /if \(session && session\.access_token\)/);
  assert.match(html, /currentFactorId = null;[\s\S]*pendingFactorId = null;[\s\S]*activeChallengeId = null/);
  assert.match(html, /taskPendingPayload = null;[\s\S]*taskSubmitting = false;[\s\S]*manualIdempotencyKeys\.clear\(\)/);
  assert.match(html, /cosPlanPendingPayloads\.clear\(\)[\s\S]*cosPlanSubmitting\.clear\(\)[\s\S]*manualExecutionBusy\.clear\(\)/);
  assert.match(html, /manualExecutionState = \{\s*globalPaused:true, intakeEnabled:false, manualEnabled:false,[\s\S]*financeMutationsEnabled:true/);
  assert.doesNotMatch(html, /specialist-operating-profiles\.json/);
});

check("Manual work packets load and validate assigned role playbooks before copy", () => {
  assert.match(html, /async function loadSpecialistOperatingStandard\(\)/);
  assert.match(html, /supabase\.rpc\("ehos_get_specialist_operating_standard"\)/);
  assert.match(html, /!supabase \|\| !founderIsActive \|\| founderAal !== "aal2" \|\| !founderUserId/);
  assert.doesNotMatch(html, /fetch\("\.\/specialist-operating-profiles\.json"/);
  assert.match(html, /standard_version !== "1\.0\.0"/);
  assert.match(html, /profile\.code !== agent\.code/);
  assert.match(html, /profile\.department_code/);
  assert.match(html, /standard\.departments/);
  assert.match(html, /Department mandate:/);
  assert.match(html, /Department standard work:/);
  assert.match(html, /department_code: specialistProfile\.department_code/);
  assert.match(html, /!roleAssignment/);
  assert.match(html, /No work packet was generated/);
  assert.match(html, /const packet = await buildManualWorkPacket\(task\)/);
  assert.match(html, /specialistOperatingStandardPromise = null/);
  assert.match(html, /Operating standard: \" \+ standard\.standard_id/);
  assert.match(html, /Role authority boundary:/);
});

check("Chief of Staff must research before planning and use both decision lenses", () => {
  const cos = specialistOperatingProfiles.profiles["15"];
  assert.ok(cos.research_before_planning?.some(step => step.includes("Do not create the final plan immediately")));
  assert.ok(cos.research_before_planning?.some(step => step.includes("primary sources")));
  assert.ok(cos.orchestration?.some(step => step.includes("Inspect the selected entity")));
  assert.ok(cos.plan_contract?.some(step => step.includes("acceptance criteria")));
  assert.deepEqual(cos.lenses, [
    "strategic_capital_competitive_intelligence",
    "human_systems_executive_coaching"
  ]);
  assert.match(cos.research_before_planning.join("\\n"), /primary sources/i);
  assert.match(cos.research_before_planning.join("\\n"), /disconfirming evidence/i);
  assert.match(cos.orchestration.join("\\n"), /assigned to that entity/i);
  assert.match(cos.plan_contract.join("\\n"), /acceptance criteria/i);
  assert.ok(specialistOperatingProfiles.decision_lenses.strategic_capital_competitive_intelligence);
  assert.ok(specialistOperatingProfiles.decision_lenses.human_systems_executive_coaching);
  assert.match(html, /CHIEF OF STAFF — RESEARCH BEFORE PLANNING — MANDATORY/);
  assert.match(html, /DEPARTMENT AND CROSS-FUNCTIONAL ADAPTATION — MANDATORY/);
  assert.match(html, /APPLICABLE EXECUTIVE ANALYSIS LENSES/);
  assert.match(html, /PLAN JSON TEMPLATE/);
  assert.match(html, /CAPABILITY EXTENSION PROPOSAL — SEPARATE FROM THE PLAN JSON/);
});

check("Specialist capability evolution is founder-controlled and cannot self-grant authority", () => {
  const evolution = specialistOperatingProfiles.doctrine.capability_evolution;
  assert.equal(evolution.mode, "PROPOSAL_ONLY");
  assert.ok(evolution.proposal_fields.includes("acceptance and regression tests"));
  assert.ok(evolution.approval_path.some(step => step.includes("Founder reviews")));
  assert.ok(evolution.prohibitions.some(step => step.includes("No runtime self-editing")));
  assert.ok(evolution.prohibitions.some(step => step.includes("No self-granted permissions")));
  assert.match(html, /Capability evolution: proposal-only/);
  assert.match(html, /Do not self-edit prompts, permissions, assignments, controls or database schema/);
  assert.match(html, /Versioned source-controlled role playbooks/);
});

check("Browser HTML contains no privileged Supabase keys", () => {
  assert.doesNotMatch(html, /SUPABASE_SERVICE_ROLE_KEY|service_role|sb_secret_[A-Za-z0-9_-]{12,}/i);
});

check("Backup is accurately marked unexecuted", () => {
  assert.match(backupScript, /has NOT been executed/i);
  assert.match(backupScript, /umask 077/);
  assert.match(backupScript, /SHA256SUMS/);
  assert.match(backupDoc, /no backup artifact currently exists/i);
  assert.match(backupDoc, /BLOCKED/);
});

check("Visible execution posture remains fail-closed and R0", () => {
  assert.match(html, /Global execution/);
  assert.match(html, /Integrations/);
  assert.match(html, /AI execution/);
  assert.match(html, /Incremental operating budget/);
  assert.match(html, /PAUSED/);
  assert.match(html, /R0/);
});

if (failures.length) {
  process.stderr.write("\n" + failures.length + " check(s) failed out of " + (passed + failures.length) + ".\n");
  process.exitCode = 1;
} else {
  process.stdout.write("\nAll " + passed + " EHOS static verification checks passed. No package install or network access required.\n");
}

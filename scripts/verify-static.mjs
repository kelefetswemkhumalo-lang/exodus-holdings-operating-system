import { readFile, readdir } from "node:fs/promises";
import { Script } from "node:vm";
import assert from "node:assert/strict";

const read = (relative) => readFile(new URL(relative, import.meta.url), "utf8");
const [html, databaseTypes, retiredProbe, retirementMigration, backupDoc, backupScript, deployedState, quickcheckEdge, consoleEdge, publicHealthMigration, diagnosticRestrictionMigration, healthIsolationMigration, authenticatedDiagnosticRestrictionMigration, auditVerificationMigration, manualExecutionMigration, manualAcceptanceMigration, manualClaimFixMigration, membershipManagementMigration, manualIntakeHardeningMigration, manualRetryMigration, manualIdempotencyAcceptanceMigration, manualLaneActivationMigration, manualLaneActivationAcceptanceMigration, manualRunIndexMigration, independentOperatorMigration, independentOperatorAcceptanceMigration, independentOperatorRefreshMigration, correctedAutoPauseAcceptanceMigration] = await Promise.all([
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
  read("../supabase/migrations/20261206135044_ehos_correct_last_operator_auto_pause_acceptance_v1.sql")
]);

const migrationNames = (await readdir(new URL("../supabase/migrations/", import.meta.url)))
  .filter((name) => /^\d{14}_.+\.sql$/.test(name))
  .sort();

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

check("Founder identity, Exodus membership and AAL2 are jointly enforced", () => {
  assert.match(html, /FOUNDER_EMAIL\s*=\s*"khumzi101@gmail\.com"/);
  assert.match(html, /supabase\.auth\.getUser\(\)/);
  assert.match(html, /\.from\("ehos_companies"\)/);
  assert.match(html, /\.eq\("slug",\s*"exodus"\)/);
  assert.match(html, /\.eq\("company_id",\s*group\.id\)/);
  assert.match(html, /\.eq\("role_code",\s*"founder"\)/);
  assert.match(html, /const isFounder = data\.length === 1/);
  assert.match(html, /runTests"\)\.disabled\s*=\s*aal\s*!==\s*"aal2"\s*\|\|\s*!isFounder/);
  assert.match(html, /show\("workspacePanel",\s*isFounder\)/);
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
  for (const table of ["ehos_companies", "ehos_agents", "ehos_tasks", "ehos_approval_requests", "ehos_evidence_items", "ehos_exceptions", "ehos_release_gates", "ehos_system_controls", "ehos_feature_flags", "ehos_agent_runs", "ehos_audit_events"]) {
    assert.ok(html.includes(table), "Missing dashboard data source: " + table);
  }
  assert.match(html, /RLS-scoped/);
});

check("Dashboard projections match generated database types", () => {
  assert.equal(modules.length, 1);
  const app = modules[0][1];
  const start = app.indexOf("const specs = [");
  const end = app.indexOf("];", start);
  assert.ok(start >= 0 && end > start, "Dashboard query specifications missing");
  const specs = [...app.slice(start, end).matchAll(/\[\s*"([^"]+)"\s*,\s*"(ehos_[^"]+)"\s*,\s*"([^"]+)"/g)]
    .map((match) => ({ table: match[2], columns: match[3].split(",") }));
  assert.equal(specs.length, 11, "Expected eleven dashboard data sources");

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

check("Governed workflow writes use only the approved RPC contracts", () => {
  const rpcNames = [...html.matchAll(/supabase\.rpc\("([^"]+)"/g)].map((match) => match[1]).sort();
  assert.deepEqual(rpcNames, ["ehos_add_evidence", "ehos_create_task", "ehos_decide_approval", "ehos_submit_for_founder", "ehos_transition_task", "ehos_verify_evidence"].sort());
  assert.match(html, /p_idempotency_key:\s*taskIdempotencyKey/);
  assert.match(html, /invalidateTaskConfirmation/);
  assert.match(html, /for \(const fieldId of \["taskCompany","taskAgent","taskPriority","taskInstruction"\]\)/);
  assert.match(html, /if \(blockers\.length\) \$\("taskConfirm"\)\.checked = false/);
  assert.match(html, /let taskPendingPayload = null/);
  assert.match(html, /taskPendingPayload = Object\.freeze\(/);
  assert.match(html, /supabase\.rpc\("ehos_create_task",\s*payload\)/);
  assert.match(html, /Retry exact same request/);
  assert.match(html, /original payload and idempotency key are frozen/);
  assert.match(html, /taskPendingPayload = null/);

  assert.match(html, /crypto\.randomUUID\(\)/);
  assert.match(html, /GLOBAL_PAUSE_ACTIVE/);
  assert.match(html, /INTEGRATION_PAUSE_ACTIVE/);
  assert.match(html, /ai_execution_enabled/);
  assert.match(html, /founderAal\s*!==\s*"aal2"/);
  assert.match(html, /p_task_id:\s*taskId/);
  assert.match(html, /p_evidence_type:\s*evidenceType/);
  assert.match(html, /https:\\\/\\\//);
  assert.match(html, /\[0-9a-f\]\{64\}/);
  assert.match(html, /verification_status\|\|"PENDING"/);
  assert.match(html, /ehos_decide_approval/);
  assert.match(html, /p_request_id:\s*requestId/);
  assert.match(html, /p_decision:\s*decision/);
  assert.match(html, /Self-approval is prohibited/);
  assert.match(html, /p_rationale:\s*rationale/);
  assert.match(html, /supabase\.rpc\("ehos_verify_evidence"/);
  assert.match(html, /p_evidence_id:\s*evidenceId/);
  assert.match(html, /p_rejection_reason:/);
  assert.match(html, /Self-verification is prohibited/);
  assert.match(html, /TASK_TRANSITIONS = Object\.freeze/);
  assert.match(html, /RECEIVED:\s*\["SCOPED","CANCELLED"\]/);
  assert.match(html, /"IN PROGRESS":\s*\["WAITING FOR DEPENDENCY","WAITING FOR REVIEW","BLOCKED","CANCELLED"\]/);
  assert.match(html, /p_next_status:\s*nextStatus/);
  assert.match(html, /p_reason:\s*reason/);
  assert.match(html, /supabase\.rpc\("ehos_submit_for_founder"/);
  assert.match(html, /p_summary:\s*summary/);
  assert.match(html, /p_why:\s*why/);
  assert.match(html, /idempotent_replay/);
  assert.doesNotMatch(html, /value="WAITING FOR FOUNDER"/);
  assert.doesNotMatch(html, /value="COMPLETED"/);
  assert.match(html, /data-proposed-by=/);
  assert.match(html, /data-evidence-submitter=/);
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
  assert.match(html, /Copy work packet/);
  assert.match(html, /Claim task and start manual run/);
  assert.match(html, /Submit result for independent verification/);
  assert.match(html, /Retry exact same result/);
  assert.match(html, /I attest this task used no paid\/metered API/);
  assert.match(html, /renderTaskQueue\(tasks,agents,runs,err\("tasks"\),err\("runs"\)\)/);
});

check("Generated database types include manual run fields and public RPCs", () => {
  for (const field of ["execution_mode","claimed_by_user_id","lease_expires_at","last_checkpoint","declared_cost_zar","zero_cost_attested"]) {
    assert.ok(databaseTypes.includes(field), "Missing database type field " + field);
  }
  for (const rpc of ["ehos_start_manual_execution","ehos_heartbeat_manual_execution","ehos_complete_manual_execution","ehos_recover_expired_manual_execution","ehos_grant_company_membership","ehos_revoke_company_membership"]) {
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

check("Manual lane activation requires independent operator membership", () => {
  assert.match(independentOperatorMigration, /INDEPENDENT_OPERATOR_REQUIRED/);
  assert.match(independentOperatorMigration, /m\.user_id<>v_actor/);
  assert.match(independentOperatorMigration, /m\.role_code in \('operator','company_admin'\)/);
  assert.match(html, /INDEPENDENT_OPERATOR_REQUIRED/);
  assert.match(html, /separate active Operator or Company Administrator/i);
});

check("Revoking the last operator automatically closes the lane", () => {
  assert.match(independentOperatorMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
  assert.match(independentOperatorMigration, /update public\.ehos_system_controls set enabled=true where key='global_pause'/i);
  assert.match(independentOperatorMigration, /update public\.ehos_system_controls set enabled=false where key in \('task_intake_enabled','manual_execution_enabled'\)/i);
  assert.match(correctedAutoPauseAcceptanceMigration, /AUTO_PAUSE_PRECONDITION_ACTIVATION_FAILED/);
  assert.match(correctedAutoPauseAcceptanceMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
  assert.match(correctedAutoPauseAcceptanceMigration, /manual_lane_auto_pauses_after_last_operator_revoked/);
});

check("Independent operator negative/auto-pause assertions are in the acceptance suite", () => {
  assert.match(independentOperatorAcceptanceMigration, /manual_lane_requires_separate_operator/);
  assert.match(independentOperatorAcceptanceMigration, /manual_lane_auto_pauses_after_last_operator_revoked/);
  assert.match(independentOperatorRefreshMigration, /INDEPENDENT_OPERATOR_REQUIRED/);
  assert.match(independentOperatorRefreshMigration, /MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR/);
});

check("Manual-run owner foreign key is indexed", () => {
  assert.match(manualRunIndexMigration, /create index if not exists ehos_agent_runs_claimed_by_user_id_idx/i);
  assert.match(manualRunIndexMigration, /on public\.ehos_agent_runs\(claimed_by_user_id\)/i);
});

check("All applied production migration sources are present", () => {
  assert.ok(migrationNames.length >= 39, "Expected at least 39 applied migration source files");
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
  assert.match(deployedState, /39\/39 exact/);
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

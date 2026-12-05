import { readFile } from "node:fs/promises";
import { Script } from "node:vm";
import assert from "node:assert/strict";

const html = await readFile(new URL("../web/index.html", import.meta.url), "utf8");
const databaseTypes = await readFile(new URL("../src/types/database.types.ts", import.meta.url), "utf8");
const backupDoc = await readFile(new URL("../docs/BACKUP_AND_RESTORE.md", import.meta.url), "utf8");
const backupScript = await readFile(new URL("./backup-db.sh", import.meta.url), "utf8");
const tenantTestSource = await readFile(new URL("../supabase/functions/ehos-tenant-isolation-tests/index.ts", import.meta.url), "utf8");
const defaultPrivilegeMigration = await readFile(new URL("../supabase/migrations/20261205195332_ehos_default_privilege_hardening_v1.sql", import.meta.url), "utf8");
const tenantLockMigration = await readFile(new URL("../supabase/migrations/20261205195656_ehos_tenant_probe_single_flight_lock_v1.sql", import.meta.url), "utf8");
const tenantServiceGrantMigration = await readFile(new URL("../supabase/migrations/20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1.sql", import.meta.url), "utf8");
const failures = [];
const check = (name, fn) => {
  try { fn(); process.stdout.write("PASS  " + name + "\n"); }
  catch (error) { failures.push({ name, message: error.message }); process.stdout.write("FAIL  " + name + " — " + error.message + "\n"); }
};

check("HTML document and viewport metadata", () => {
  assert.match(html, /^<!doctype html>/i);
  assert.match(html, /<meta name="viewport"/i);
  assert.match(html, /<title>EHOS/);
});

const ids = [...html.matchAll(/\bid="([^"]+)"/g)].map((match) => match[1]);
check("DOM IDs are unique", () => {
  assert.equal(ids.length, new Set(ids).size, "Duplicate HTML id attributes found");
});

check("All statically referenced gateway elements exist", () => {
  const refs = [...html.matchAll(/\$\("([A-Za-z0-9_-]+)"\)/g)].map((match) => match[1]);
  const missing = [...new Set(refs.filter((id) => !ids.includes(id)))];
  assert.deepEqual(missing, [], "Missing DOM IDs: " + missing.join(", "));
});

const moduleScripts = [...html.matchAll(/<script type="module">([\s\S]*?)<\/script>/g)];
check("Exactly one application module exists", () => assert.equal(moduleScripts.length, 1));
if (moduleScripts.length === 1) {
  check("Application JavaScript parses without syntax errors", () => {
    new Script("async function ehosApplicationModuleSyntaxCheck() {\n" + moduleScripts[0][1] + "\n}", { filename: "web/index.html#module" });
  });
}

check("Dashboard SELECT columns match generated live database types", () => {
  assert.equal(moduleScripts.length, 1);
  const app = moduleScripts[0][1];
  const specsStart = app.indexOf("const specs = [");
  const specsEnd = app.indexOf("];", specsStart);
  assert.ok(specsStart >= 0 && specsEnd > specsStart, "Dashboard query specifications not found");
  const specs = [...app.slice(specsStart, specsEnd).matchAll(/\[\s*"([^"]+)"\s*,\s*"(ehos_[^"]+)"\s*,\s*"([^"]+)"/g)]
    .map((match) => ({ table: match[2], columns: match[3].split(",") }));
  assert.equal(specs.length, 10, "Expected exactly 10 dashboard data sources");
  for (const spec of specs) {
    const tableAnchor = "      " + spec.table + ": {";
    const tableStart = databaseTypes.indexOf(tableAnchor);
    assert.ok(tableStart >= 0, "Generated types missing table " + spec.table);
    const rowStart = databaseTypes.indexOf("        Row: {", tableStart);
    const rowEnd = databaseTypes.indexOf("        }\n        ComputedFields:", rowStart);
    assert.ok(rowStart >= 0 && rowEnd > rowStart, "Could not parse Row contract for " + spec.table);
    const rowBlock = databaseTypes.slice(rowStart, rowEnd);
    const declared = [...rowBlock.matchAll(/^          ([A-Za-z_][A-Za-z0-9_]*)\s*:/gm)].map((match) => match[1]);
    const missing = spec.columns.filter((column) => !declared.includes(column));
    assert.deepEqual(missing, [], spec.table + " selects fields missing from generated types");
  }
});

check("Official Supabase SDK is pinned", () => {
  assert.match(html, /@supabase\/supabase-js@/);
  assert.match(html, /SDK_VERSION\s*=\s*"2\.120\.0"/);
  assert.match(html, /flowType:\s*"pkce"/);
  assert.match(html, /detectSessionInUrl:\s*true/);
  assert.match(html, /persistSession:\s*true/);
});

check("Founder identity, Exodus membership and AAL2 are jointly enforced", () => {
  assert.match(html, /FOUNDER_EMAIL\s*=\s*"khumzi101@gmail\.com"/);
  assert.match(html, /getUser\(\)/);
  assert.match(html, /toLowerCase\(\)/);
  assert.match(html, /\.from\("ehos_companies"\)/);
  assert.match(html, /\.eq\("slug",\s*"exodus"\)/);
  assert.match(html, /\.eq\("company_id",\s*group\.id\)/);
  assert.match(html, /\.eq\("role_code",\s*"founder"\)/);
  assert.match(html, /\.eq\("is_active",\s*true\)/);
  assert.match(html, /const isFounder = membership\.isFounder === true/);
  assert.match(html, /runTests"\)\.disabled\s*=\s*aal\s*!==\s*"aal2"\s*\|\|\s*!isFounder/);
  assert.match(html, /show\("workspacePanel",\s*isFounder\)/);
  assert.match(html, /let founderMembershipVerified = false/);
  assert.match(html, /runTenantTests"\)\.disabled\s*=\s*aal\s*!==\s*"aal2"\s*\|\|\s*!isFounder\s*\|\|\s*tenantTestStarted/);
  assert.match(html, /if \(!founderMembershipVerified\)/);
  assert.match(html, /body\.retryable === true && body\.fixtures_created === false/);
  assert.match(html, /!founderMembershipVerified/);
});

check("Free-plan Auth warning preserves passwordless-only sign-in", () => {
  assert.match(html, /leaked-password protection is disabled/i);
  assert.match(html, /available only on Pro and above/i);
  assert.match(html, /EHOS exposes passwordless email-link sign-in only/i);
  assert.doesNotMatch(html, /signInWithPassword\s*\(/);
});

check("TOTP pending-factor recovery is present", () => {
  assert.match(html, /data\?\.all/);
  assert.match(html, /data\?\.totp/);
  assert.match(html, /pendingRecovery/);
  assert.match(html, /replacePending/);
  assert.match(html, /verifyExisting/);
});

check("One-time real-session tenant-isolation probe is founder-gated and self-cleaning", () => {
  assert.match(html, /id="runTenantTests"/);
  assert.match(html, /functions\/v1\/ehos-tenant-isolation-tests/);
  assert.match(html, /tenantTestStarted/);
  assert.match(html, /generates their sessions without sending email/i);
  assert.match(html, /does not create business tasks, invoke AI, send messages or move money/i);
  assert.match(html, /runTenantTests"\)\.disabled\s*=\s*aal\s*!==\s*"aal2"\s*\|\|\s*!isFounder\s*\|\|\s*tenantTestStarted/);
  assert.match(tenantTestSource, /SUPABASE_SERVICE_ROLE_KEY/);
  assert.match(tenantTestSource, /claims\?\.aal !== "aal2"/);
  assert.match(tenantTestSource, /getUser\(founderToken\)/);
  assert.match(tenantTestSource, /auth\.admin\.createUser/);
  assert.match(tenantTestSource, /auth\.admin\.generateLink/);
  assert.match(tenantTestSource, /auth\.verifyOtp/);
  assert.match(tenantTestSource, /ownCompanyId/);
  assert.match(tenantTestSource, /company_id === ownCompanyId/);
  assert.match(tenantTestSource, /finally \{/);
  assert.match(tenantTestSource, /auth\.admin\.deleteUser/);
  assert.match(tenantTestSource, /auditCountBefore !== null/);
  assert.doesNotMatch(tenantTestSource, /signInWithOtp\(|sendEmail\(/);
  assert.match(tenantTestSource, /ehos_try_acquire_tenant_probe_lock/);
  assert.match(tenantTestSource, /ehos_release_tenant_probe_lock/);
  assert.match(tenantTestSource, /TENANT_PROBE_ALREADY_RUNNING/);
  assert.match(tenantTestSource, /RESULT_TRUNCATED/);
  assert.match(tenantTestSource, /content-range/);
  assert.match(tenantTestSource, /CLEANUP_THROW/);
  assert.match(tenantTestSource, /PROBE_LOCK_RELEASE/);
});

check("Future public database objects fail closed by default", () => {
  assert.match(defaultPrivilegeMigration, /ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public\s+REVOKE ALL ON TABLES FROM anon, authenticated/i);
  assert.match(defaultPrivilegeMigration, /ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public\s+REVOKE ALL ON SEQUENCES FROM anon, authenticated/i);
  assert.match(defaultPrivilegeMigration, /ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public\s+REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated/i);
});

check("Tenant-probe single-flight lock is isolated and service-role only", () => {
  assert.match(tenantLockMigration, /commissioning_probe_locks/);
  assert.match(tenantLockMigration, /ENABLE ROW LEVEL SECURITY/i);
  assert.match(tenantLockMigration, /FORCE ROW LEVEL SECURITY/i);
  assert.match(tenantLockMigration, /REVOKE ALL ON TABLE public\.commissioning_probe_locks FROM public, anon, authenticated/i);
  assert.match(tenantLockMigration, /GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public\.commissioning_probe_locks TO service_role/i);
  assert.match(tenantLockMigration, /lease_expires_at/);
  assert.match(tenantLockMigration, /GRANT EXECUTE ON FUNCTION public\.ehos_try_acquire_tenant_probe_lock\(uuid, integer\) TO service_role/i);
  assert.match(tenantLockMigration, /GRANT EXECUTE ON FUNCTION public\.ehos_release_tenant_probe_lock\(uuid\) TO service_role/i);
});

check("Tenant probe service-role grants are minimal and client roles stay read-only", () => {
  assert.match(tenantServiceGrantMigration, /GRANT SELECT ON TABLE[\s\S]*ehos_companies[\s\S]*ehos_audit_events[\s\S]*ehos_agents[\s\S]*ehos_release_gates TO service_role/i);
  assert.match(tenantServiceGrantMigration, /GRANT SELECT, INSERT, DELETE ON TABLE[\s\S]*ehos_memberships[\s\S]*ehos_exceptions TO service_role/i);
  assert.doesNotMatch(tenantServiceGrantMigration, /GRANT[^;]*UPDATE/i);
  assert.doesNotMatch(tenantServiceGrantMigration, /GRANT[^;]*TO\s+(?:anon|authenticated|PUBLIC)/i);
  assert.match(tenantTestSource, /retryable: true,[\s\S]*fixtures_created: false/);
  assert.match(tenantTestSource, /EXODUS_COMPANY_NOT_FOUND_OR_INACTIVE/);
  assert.match(tenantTestSource, /EXODUS_FOUNDER_MEMBERSHIP_LOOKUP_FAILED/);
  assert.match(tenantTestSource, /sentinelDescriptions/);
  assert.match(tenantTestSource, /EXCEPTION_CLEANUP_REMAINS_/);
  assert.match(tenantTestSource, /MEMBERSHIP_CLEANUP_REMAINS_/);
  assert.match(tenantTestSource, /auth\.admin\.listUsers/);
  assert.match(tenantTestSource, /metadata\.ehos_temporary_rls_test === true/);
  assert.match(tenantTestSource, /metadata\.run_id === runId/);
  assert.match(tenantTestSource, /AUTH_USER_RECOVERY_SCAN_LIMIT_REACHED/);
  assert.match(tenantTestSource, /auth\.admin\.getUserById/);
  assert.match(tenantTestSource, /AUTH_USER_CLEANUP_REMAINS/);
  assert.match(tenantTestSource, /auth\.admin\.listUsers/);
  assert.match(tenantTestSource, /metadata\.run_id === runId/);
  assert.match(tenantTestSource, /AUTH_USER_RECOVERY_SCAN_LIMIT_REACHED/);
  assert.match(tenantTestSource, /auth\.admin\.getUserById/);
  assert.match(tenantTestSource, /AUTH_USER_CLEANUP_REMAINS/);
});

check("Chief of Staff read-only dashboard exists", () => {
  for (const id of ["workspacePanel","dash-overview","dash-portfolio","dash-workforce","dash-governance","dash-operations"]) {
    assert.ok(ids.includes(id), "Missing dashboard section: " + id);
  }
  for (const table of ["ehos_companies","ehos_agents","ehos_tasks","ehos_approval_requests","ehos_exceptions","ehos_release_gates","ehos_system_controls","ehos_feature_flags","ehos_agent_runs","ehos_audit_events"]) {
    assert.ok(html.includes(table), "Dashboard data source missing: " + table);
  }
  assert.match(html, /RLS-scoped/);
  assert.match(html, /does not execute agents, approve work, change controls, contact customers or move money/i);
  assert.match(html, /AURA is not present in the current EHOS company register/);
  assert.ok(ids.includes("dashGateRegisterNotice"), "Formal release-register notice missing");
  assert.match(html, /must only change through a governed verification workflow/i);
  assert.match(html, /leaked-password protection(?: is)? disabled/i);
  assert.match(html, /scheduled watchdog is NOT COMMISSIONED/i);
  assert.match(html, /pg_cron/);
  assert.match(html, /pg_net/);
  assert.match(html, /Supabase may pause a Free project after seven days/i);
  assert.match(html, /no automatic database backups/i);
  assert.match(html, /no paid overage is authorised/i);
  assert.match(html, /lower.startsWith\("not "\)/);
  assert.match(html, /inactive/);
});

check("Dashboard refresh path contains no direct database mutations", () => {
  const start = html.indexOf("async function refreshDashboard()");
  const end = html.indexOf("function activateDashView", start);
  assert.ok(start >= 0 && end > start, "Dashboard refresh function not found");
  const block = html.slice(start, end);
  assert.doesNotMatch(block, /\.from\([^)]*\)\s*\.(?:insert|update|upsert|delete)\s*\(/);
});

check("No service-role or secret API key is embedded", () => {
  assert.doesNotMatch(html, /service_role|sb_secret_[A-Za-z0-9_-]{12,}/i);
  assert.doesNotMatch(html, /SUPABASE_SERVICE_ROLE_KEY/);
});

check("Generated public database types exist and cover live EHOS contracts", () => {
  assert.match(databaseTypes, /export type Database/);
  assert.match(databaseTypes, /ehos_companies/);
  assert.match(databaseTypes, /ehos_run_acceptance_tests/);
  assert.match(databaseTypes, /ehos_task_dependencies/);
});

check("Backup script is no-cost, split-scope and secret-safe", () => {
  assert.match(backupScript, /supabase db dump/);
  assert.match(backupScript, /supabase init --force/);
  assert.match(backupScript, /supabase link --project-ref/);
  assert.match(backupScript, /supabase db dump --schema=public,private/);
  assert.match(backupScript, /--data-only/);
  assert.doesNotMatch(backupScript, /--remote/);
  assert.match(backupScript, /SHA256SUMS/);
  assert.doesNotMatch(backupScript, /--role-only/);
  assert.match(backupScript, /umask 077/);
  assert.match(backupScript, /SUPABASE_PROJECT_REF/);
  assert.match(backupScript, /docker info/);
  assert.doesNotMatch(backupScript, /SUPABASE_DB_URL/);
  assert.doesNotMatch(backupScript, /sb_secret_[A-Za-z0-9_-]{16,}|service_role[=:][A-Za-z0-9_-]{16,}/i);
});

check("Backup runbook records incomplete backup and restore state", () => {
  assert.match(backupDoc, /has NOT been executed/i);
  assert.match(backupDoc, /no backup artifact/i);
  assert.match(backupDoc, /isolated disposable/i);
  assert.match(backupDoc, /Auth, Storage and extension-owned schemas/i);
  assert.match(backupDoc, /BLOCKED/);
  assert.match(backupDoc, /SUPABASE_PROJECT_REF/);
  assert.match(backupDoc, /Docker daemon/);
});

check("Execution remains fail-closed in the visible commissioning posture", () => {
  assert.match(html, /Global execution/);
  assert.match(html, /Integrations/);
  assert.match(html, /AI execution/);
  assert.match(html, /Incremental operating budget/);
  assert.match(html, /PAUSED/);
  assert.match(html, /R0/);
});

if (failures.length) {
  process.stderr.write("\n" + failures.length + " static verification check(s) failed.\n");
  process.exitCode = 1;
} else {
  process.stdout.write("\nAll static EHOS checks passed. No package installation or network access was required.\n");
}

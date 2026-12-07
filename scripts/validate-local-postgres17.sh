#!/usr/bin/env bash
# EHOS isolated local PostgreSQL 17 validation: PR4 baseline + PR5 MFA + COS wrapper grants.
# Local-only: never link, push, migrate or reset a hosted Supabase project.
set -Eeuo pipefail

readonly EXPECTED_BRANCH="hardening/restore-cos-wrapper-execute-2026-12-07"
readonly PR5_PENDING="supabase/pending_migrations/20261207110000_ehos_require_aal2_for_evidence_and_dependencies_v1.sql"
readonly PR5_STAGED="supabase/migrations/20261207110000_ehos_require_aal2_for_evidence_and_dependencies_v1.sql"
readonly COS_PENDING="supabase/pending_migrations/20261207113000_ehos_restore_authenticated_execute_cos_helpers_v1.sql"
readonly COS_STAGED="supabase/migrations/20261207113000_ehos_restore_authenticated_execute_cos_helpers_v1.sql"
readonly SR_PENDING="supabase/pending_migrations/20261207120000_ehos_minimise_service_role_table_privileges_v1.sql"
readonly SR_STAGED="supabase/migrations/20261207120000_ehos_minimise_service_role_table_privileges_v1.sql"
readonly PR5_TEST="supabase/tests/ehos_evidence_dependency_aal2_regression.sql"
readonly COS_TEST="supabase/tests/ehos_cos_wrapper_execute_regression.sql"
readonly SR_TEST="supabase/tests/ehos_service_role_privilege_regression.sql"
readonly PR5_REPLAY_ASSERT="scripts/assurance/assert-pr5-local-replay.sql"
readonly COS_REPLAY_ASSERT="scripts/assurance/assert-cos-wrapper-local-replay.sql"
readonly SR_REPLAY_ASSERT="scripts/assurance/assert-service-role-local-replay.sql"
readonly PR5_ROLLBACK_ASSERT="scripts/assurance/assert-pr5-rollback.sql"
readonly COS_ROLLBACK_ASSERT="scripts/assurance/assert-cos-wrapper-rollback.sql"
readonly BASELINE_ASSERT="scripts/assurance/assert-pr4-local-baseline.sql"

fail() {
  printf 'BLOCKED: %s\n' "$*" >&2
  exit 2
}

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || fail "Run inside the EHOS Git checkout."
cd "$ROOT"

BRANCH="$(git branch --show-current)"
[[ "$BRANCH" == "$EXPECTED_BRANCH" ]] || fail "Expected branch $EXPECTED_BRANCH; current branch is $BRANCH."
[[ -z "$(git status --porcelain)" ]] || fail "Working tree must be clean before validation."
[[ ! -e "$PR5_STAGED" && ! -e "$COS_STAGED" && ! -e "$SR_STAGED" ]] || fail "A temporary security migration is already staged in supabase/migrations."
[[ -f "$PR5_PENDING" && -f "$PR5_TEST" ]] || fail "PR #5 migration or regression file is missing."
[[ -f "$COS_PENDING" && -f "$COS_TEST" ]] || fail "Chief of Staff wrapper migration or regression file is missing."
[[ -f "$SR_PENDING" && -f "$SR_TEST" && -f "$SR_REPLAY_ASSERT" ]] || fail "Service-role privilege migration, regression or replay assertion is missing."
[[ -f "supabase/config.toml" ]] || fail "Dedicated local Supabase configuration is missing."
grep -Fq 'project_id = "ehos-local-assurance"' supabase/config.toml || fail "Unexpected project_id; refusing to reset an unidentified local stack."
[[ ! -f "supabase/.temp/project-ref" ]] || fail "This checkout contains a Supabase link marker; use a clean, unlinked clone."

command -v node >/dev/null 2>&1 || fail "Node.js 22 is required."
command -v supabase >/dev/null 2>&1 || fail "Supabase CLI is required."
command -v docker >/dev/null 2>&1 || fail "Docker-compatible runtime is required."
command -v psql >/dev/null 2>&1 || fail "PostgreSQL client (psql) is required."
NODE_MAJOR="$(node -p 'Number(process.versions.node.split(".")[0])')"
[[ "$NODE_MAJOR" == "22" ]] || fail "Expected Node.js 22; found $(node --version)."
printf 'Node: %s\nSupabase CLI: %s\n' "$(node --version)" "$(supabase --version)"
docker info >/dev/null 2>&1 || fail "Docker-compatible container runtime is not available."

printf '\n[1/10] Validate the local Supabase configuration\n'
supabase config validate

printf '\n[2/10] Run native static verifier against the unmodified 58-migration archive\n'
node scripts/verify-static.mjs

printf '\n[3/10] Start the dedicated local Supabase stack\n'
supabase start

DB_URL="$(supabase status --output env | awk -F= '$1 == "DB_URL" { sub(/^[^=]*=/, ""); gsub(/^"/, ""); gsub(/"$/, ""); print; exit }')"
[[ -n "$DB_URL" ]] || fail "Could not obtain DB_URL from the local Supabase status output."
node - "$DB_URL" <<'NODE'
const value = process.argv[2];
const url = new URL(value);
const localHosts = new Set(["localhost", "127.0.0.1", "::1", "[::1]"]);
if (!localHosts.has(url.hostname)) {
  process.stderr.write("Refusing non-loopback database host: " + url.hostname + "\n");
  process.exit(2);
}
if (url.pathname !== "/postgres") {
  process.stderr.write("Unexpected database name: " + url.pathname + "\n");
  process.exit(2);
}
NODE

capture_state() {
  psql "$DB_URL" -X -A -t -F '|' -v ON_ERROR_STOP=1 <<'SQL'
SELECT
  (SELECT count(*)::text FROM auth.users),
  (SELECT count(*)::text FROM public.ehos_memberships),
  (SELECT count(*)::text FROM public.ehos_tasks),
  (SELECT count(*)::text FROM public.ehos_task_dependencies),
  (SELECT count(*)::text FROM public.ehos_evidence_items),
  (SELECT count(*)::text FROM public.ehos_task_events),
  (SELECT count(*)::text FROM public.ehos_audit_events),
  (SELECT count(*)::text FROM public.ehos_chief_of_staff_plans),
  (SELECT count(*)::text FROM public.ehos_approval_requests),
  (SELECT count(*)::text FROM public.ehos_agent_runs),
  (SELECT count(*)::text FROM public.ehos_agent_artifacts),
  (SELECT last_seq::text FROM private.ehos_audit_chain_head WHERE singleton=true),
  (SELECT last_hash FROM private.ehos_audit_chain_head WHERE singleton=true),
  (SELECT md5(string_agg(key || '=' || enabled::text, ',' ORDER BY key)) FROM public.ehos_system_controls);
SQL
}

capture_security_state() {
  psql "$DB_URL" -X -A -t -F '|' -v ON_ERROR_STOP=1 <<'SQL'
SELECT md5(
  coalesce((
    SELECT string_agg(c.relname || '=' || coalesce(c.relacl::text, '<null>'), E'\\n' ORDER BY c.relname)
    FROM pg_catalog.pg_class c
    JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND left(c.relname, 5) = 'ehos_'
      AND c.relkind IN ('r', 'p')
  ), '') || E'\\n' ||
  coalesce((
    SELECT string_agg(d.defaclobjtype || '=' || d.defaclacl::text, E'\\n' ORDER BY d.defaclobjtype)
    FROM pg_catalog.pg_default_acl d
    JOIN pg_catalog.pg_namespace n ON n.oid = d.defaclnamespace
    WHERE d.defaclrole = 'postgres'::regrole
      AND n.nspname = 'public'
      AND d.defaclobjtype = 'r'
  ), '')
);
SQL
}

printf '\n[4/10] Establish and verify the clean 58-migration PR #4 local baseline\n'
supabase db reset --no-seed
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$BASELINE_ASSERT"

BASELINE_STATE="$(capture_state)"
printf 'Captured local row counts, audit-head and system-control digests after the verified baseline reset.\n'

PR5_STAGED_FLAG=0
COS_STAGED_FLAG=0
SR_STAGED_FLAG=0
RESTORE_BASELINE=0
cleanup() {
  local rc=$?
  if [[ "$PR5_STAGED_FLAG" == "1" && -f "$PR5_STAGED" ]]; then
    rm -f "$PR5_STAGED"
  fi
  if [[ "$COS_STAGED_FLAG" == "1" && -f "$COS_STAGED" ]]; then
    rm -f "$COS_STAGED"
  fi
  if [[ "$SR_STAGED_FLAG" == "1" && -f "$SR_STAGED" ]]; then
    rm -f "$SR_STAGED"
  fi
  if [[ "$RESTORE_BASELINE" == "1" ]]; then
    printf '\nCleanup: restoring the clean 58-migration local baseline.\n' >&2
    supabase db reset --no-seed >&2 || printf 'WARNING: automatic local baseline restoration failed; run supabase db reset --no-seed from this unlinked branch.\n' >&2
  fi
  exit "$rc"
}
trap cleanup EXIT

printf '\n[5/10] Stage three pending security migrations and replay 61 migrations locally\n'
cp "$PR5_PENDING" "$PR5_STAGED"
PR5_STAGED_FLAG=1
cp "$COS_PENDING" "$COS_STAGED"
COS_STAGED_FLAG=1
cp "$SR_PENDING" "$SR_STAGED"
SR_STAGED_FLAG=1
RESTORE_BASELINE=1
supabase db reset --no-seed

printf '\n[6/10] Assert PostgreSQL 17, 61 migrations and all three security corrections\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$PR5_REPLAY_ASSERT"
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$COS_REPLAY_ASSERT"
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$SR_REPLAY_ASSERT"
SECURITY_STATE="$(capture_security_state)"

printf '\n[7/10] Execute PR #5 evidence/dependency MFA regression and rollback checks\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$PR5_TEST"
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$PR5_ROLLBACK_ASSERT"
AFTER_PR5_STATE="$(capture_state)"
[[ "$AFTER_PR5_STATE" == "$BASELINE_STATE" ]] || fail "Database snapshot changed after PR #5 rollback-only test."
[[ "$(capture_security_state)" == "$SECURITY_STATE" ]] || fail "Table/default ACL state changed after PR #5 rollback-only test."

printf '\n[8/10] Execute Chief of Staff wrapper permission/MFA regression and rollback checks\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$COS_TEST"
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$COS_ROLLBACK_ASSERT"
AFTER_COS_STATE="$(capture_state)"
[[ "$AFTER_COS_STATE" == "$BASELINE_STATE" ]] || fail "Database snapshot changed after Chief of Staff rollback-only test."
[[ "$(capture_security_state)" == "$SECURITY_STATE" ]] || fail "Table/default ACL state changed after Chief of Staff rollback-only test."

printf '\n[9/10] Execute service-role privilege regression and verify rollback isolation\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$SR_TEST"
AFTER_SR_STATE="$(capture_state)"
[[ "$AFTER_SR_STATE" == "$BASELINE_STATE" ]] || fail "Database snapshot changed after service-role rollback-only test."
[[ "$(capture_security_state)" == "$SECURITY_STATE" ]] || fail "Table/default ACL state changed after service-role rollback-only test."

printf '\n[10/10] Remove all temporary migrations and restore the exact 58-migration PR #4 baseline\n'
rm -f "$PR5_STAGED" "$COS_STAGED" "$SR_STAGED"
PR5_STAGED_FLAG=0
COS_STAGED_FLAG=0
SR_STAGED_FLAG=0
supabase db reset --no-seed
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$BASELINE_ASSERT"
RESTORE_BASELINE=0
[[ -z "$(git status --porcelain)" ]] || fail "Validation left tracked or untracked source changes."
printf 'PASS: static verifier, 58-migration baseline, 61-migration replay, all three security regressions, data/ACL rollback snapshots and 58-migration restoration completed.\n'
printf 'The local stack remains running. Stop it with: supabase stop\n'
printf 'This does not establish genuine signed-JWT HTTP behaviour, concurrency, full production schema parity or release readiness.\n'

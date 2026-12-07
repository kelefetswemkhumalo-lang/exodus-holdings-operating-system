#!/usr/bin/env bash
# EHOS PR #4 + PR #5 isolated local Supabase/PostgreSQL 17 validation.
# This script never links to Supabase Platform and never uses --remote.
set -Eeuo pipefail

readonly EXPECTED_BRANCH="assurance/isolated-pg17-pr4-pr5-validation-2026-12-07"
readonly PENDING_MIGRATION="supabase/pending_migrations/20261207110000_ehos_require_aal2_for_evidence_and_dependencies_v1.sql"
readonly STAGED_MIGRATION="supabase/migrations/20261207110000_ehos_require_aal2_for_evidence_and_dependencies_v1.sql"
readonly PR5_TEST="supabase/tests/ehos_evidence_dependency_aal2_regression.sql"
readonly REPLAY_ASSERT="scripts/assurance/assert-pr5-local-replay.sql"
readonly ROLLBACK_ASSERT="scripts/assurance/assert-pr5-rollback.sql"
readonly BASELINE_ASSERT="scripts/assurance/assert-pr4-local-baseline.sql"

fail() {
  printf 'BLOCKED: %s\n' "$*" >&2
  exit 2
}

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || fail "Run this script from inside the EHOS Git checkout."
cd "$ROOT"

BRANCH="$(git branch --show-current)"
[[ "$BRANCH" == "$EXPECTED_BRANCH" ]] || fail "Expected branch $EXPECTED_BRANCH; current branch is $BRANCH."
[[ -z "$(git status --porcelain)" ]] || fail "Working tree must be clean before validation."
[[ ! -e "$STAGED_MIGRATION" ]] || fail "Temporary PR #5 migration already exists in supabase/migrations."
[[ -f "$PENDING_MIGRATION" && -f "$PR5_TEST" ]] || fail "PR #5 migration or regression file is missing."
[[ -f "supabase/config.toml" ]] || fail "Dedicated local Supabase configuration is missing."
grep -Fq 'project_id = "ehos-local-assurance"' supabase/config.toml || fail "Unexpected local project_id; refusing to reset a different local stack."
[[ ! -f "supabase/.temp/project-ref" ]] || fail "This checkout contains a Supabase link marker. Use a clean clone; this runner is local-only."

command -v node >/dev/null 2>&1 || fail "Node.js 22 is required."
command -v supabase >/dev/null 2>&1 || fail "Supabase CLI is required."
command -v docker >/dev/null 2>&1 || fail "Docker CLI is required for the documented local Supabase runtime."
command -v psql >/dev/null 2>&1 || fail "PostgreSQL client (psql) is required."
NODE_MAJOR="$(node -p 'Number(process.versions.node.split(".")[0])')"
[[ "$NODE_MAJOR" == "22" ]] || fail "Expected Node.js 22; found $(node --version)."
printf 'Node: %s\nSupabase CLI: %s\n' "$(node --version)" "$(supabase --version)"
docker info >/dev/null 2>&1 || fail "Docker-compatible container runtime is not available."

printf '\n[1/8] Static repository verifier (58-migration source baseline)\n'
node scripts/verify-static.mjs

printf '\n[2/8] Start the dedicated local Supabase project\n'
supabase start

DB_URL="$(supabase status --output env | awk -F= '$1 == "DB_URL" { sub(/^[^=]*=/, ""); gsub(/^"/, ""); gsub(/"$/, ""); print; exit }')"
[[ -n "$DB_URL" ]] || fail "Could not obtain the local DB_URL from supabase status."
node - "$DB_URL" <<'NODE'
const value = process.argv[2];
const url = new URL(value);
const localHosts = new Set(["localhost", "127.0.0.1", "::1", "[::1]"]);
if (!localHosts.has(url.hostname)) {
  process.stderr.write("Refusing non-loopback database host: " + url.hostname + "\n");
  process.exit(2);
}
if (url.pathname !== "/postgres") {
  process.stderr.write("Unexpected local database name: " + url.pathname + "\n");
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
  (SELECT last_seq::text FROM private.ehos_audit_chain_head WHERE singleton=true),
  (SELECT last_hash FROM private.ehos_audit_chain_head WHERE singleton=true),
  (SELECT md5(string_agg(key || '=' || enabled::text, ',' ORDER BY key)) FROM public.ehos_system_controls);
SQL
}

BASELINE_STATE="$(capture_state)"
printf 'Local state snapshot captured (counts and audit/control digests only).\n'

STAGED=0
RESTORE_BASELINE=0
cleanup() {
  local rc=$?
  if [[ "$STAGED" == "1" && -f "$STAGED_MIGRATION" ]]; then
    rm -f "$STAGED_MIGRATION"
  fi
  if [[ "$RESTORE_BASELINE" == "1" ]]; then
    printf '\nCleanup: restoring the clean 58-migration local baseline.\n' >&2
    supabase db reset >&2 || printf 'WARNING: automatic local baseline restoration failed; run supabase db reset after correcting the reported issue.\n' >&2
  fi
  exit "$rc"
}
trap cleanup EXIT

printf '\n[3/8] Stage PR #5 migration temporarily and replay 59 migrations locally\n'
cp "$PENDING_MIGRATION" "$STAGED_MIGRATION"
STAGED=1
RESTORE_BASELINE=1
supabase db reset

printf '\n[4/8] Assert PostgreSQL 17, 59 migrations, seeded fixtures and MFA function metadata\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$REPLAY_ASSERT"

printf '\n[5/8] Execute the PR #5 rollback-only SQL regression\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$PR5_TEST"

printf '\n[6/8] Verify the test transaction left no persistent fixture/control/audit changes\n'
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$ROLLBACK_ASSERT"
AFTER_STATE="$(capture_state)"
[[ "$AFTER_STATE" == "$BASELINE_STATE" ]] || fail "Database state snapshot changed across the rollback-only regression."

printf '\n[7/8] Remove the temporary migration and rebuild the exact 58-migration PR #4 baseline\n'
rm -f "$STAGED_MIGRATION"
STAGED=0
supabase db reset
psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f "$BASELINE_ASSERT"
RESTORE_BASELINE=0

printf '\n[8/8] Final working-tree and migration-inventory check\n'
[[ -z "$(git status --porcelain)" ]] || fail "Validation left tracked or untracked source changes."
printf 'PASS: static verifier, 58-migration baseline, 59-migration PR #5 replay, PR #5 SQL regression, rollback snapshot and 58-migration restoration completed.\n'
printf 'The local Supabase stack remains running. Stop it with: supabase stop\n'
printf 'This does not validate signed-JWT HTTP behaviour, concurrency, production schema parity or release readiness.\n'

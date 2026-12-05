#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

# EHOS manual logical backup using the official Supabase CLI.
# This script has NOT been executed against the production project yet.
#
# Usage:
#   SUPABASE_DB_URL='postgresql://...' ./scripts/backup-db.sh
#
# The URL contains a password. Never commit it, paste it into chat,
# store it in this repository, or allow it into shell logs.

if [[ -z "${SUPABASE_DB_URL:-}" ]]; then
  echo "ERROR: SUPABASE_DB_URL is required." >&2
  exit 2
fi

case "$SUPABASE_DB_URL" in
  postgresql://*|postgres://*) ;;
  *) echo "ERROR: SUPABASE_DB_URL must be a PostgreSQL URL." >&2; exit 2 ;;
esac

command -v supabase >/dev/null 2>&1 || {
  echo "ERROR: Supabase CLI is required." >&2
  exit 127
}
command -v sha256sum >/dev/null 2>&1 || {
  echo "ERROR: sha256sum is required." >&2
  exit 127
}

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
ROOT="${EHOS_BACKUP_DIR:-$HOME/ehos-backups}"
OUT="$ROOT/$STAMP"
mkdir -p "$OUT"
chmod 700 "$OUT"

echo "Creating schema export..."
supabase db dump --remote="$SUPABASE_DB_URL" --schema=public,private --file="$OUT/schema.sql"

echo "Creating application data export..."
supabase db dump --remote="$SUPABASE_DB_URL" --schema=public,private --data-only --use-copy --file="$OUT/data.sql"

echo "Creating custom-role export..."
supabase db dump --remote="$SUPABASE_DB_URL" --role-only --file="$OUT/roles.sql"

(
  cd "$OUT"
  sha256sum schema.sql data.sql roles.sql > SHA256SUMS
)

cat > "$OUT/README.txt" <<EOF
EHOS logical backup
Created UTC: $STAMP
Expected source project: hcbavldplxzeetmvtymh

Files:
- schema.sql
- data.sql
- roles.sql
- SHA256SUMS

Supabase-managed Auth and Storage schemas and Storage object bytes are excluded
from the database dump. This is not a full Supabase platform image and has not
been restore-tested.

Never commit this directory to Git. Encrypt before off-device storage.
EOF

chmod 600 "$OUT/"*
echo "Logical exports and SHA-256 manifest created at: $OUT"
echo "NEXT: encrypt, store off-device, and complete an isolated restore drill."
echo "This script does not claim that the backup is restorable."

#!/usr/bin/env bash
set -Eeuo pipefail
set +x
umask 077

# EHOS manual logical backup using the official Supabase CLI.
# This script has NOT been executed against the production project yet.
#
# Prerequisites:
# - Supabase CLI installed and authenticated (supabase login)
# - Docker daemon available (Supabase CLI runs pg_dump in a container)
# - Project database password available for the CLI's interactive link prompt
#
# Usage:
#   SUPABASE_PROJECT_REF=hcbavldplxzeetmvtymh ./scripts/backup-db.sh
#
# Never put a database password, access token or connection URL in Git,
# chat, shell history, the script, or process arguments.

PROJECT_REF="${SUPABASE_PROJECT_REF:-hcbavldplxzeetmvtymh}"
if [[ ! "$PROJECT_REF" =~ ^[a-z0-9]{20}$ ]]; then
  echo "ERROR: SUPABASE_PROJECT_REF must be a valid project reference." >&2
  exit 2
fi

command -v supabase >/dev/null 2>&1 || {
  echo "ERROR: Supabase CLI is required." >&2
  exit 127
}
command -v docker >/dev/null 2>&1 || {
  echo "ERROR: Docker is required by the Supabase CLI dump workflow." >&2
  exit 127
}
docker info >/dev/null 2>&1 || {
  echo "ERROR: Docker daemon is not running or accessible." >&2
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

# Isolate Supabase CLI project metadata in a temporary workspace.
# The app repository's config and migration directory are never modified.
WORKDIR="$(mktemp -d)"
cleanup() {
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

cd "$WORKDIR"
supabase init --force

echo "Linking to Supabase project: $PROJECT_REF"
echo "The CLI may request the database password interactively. Do not paste it into chat or logs."
supabase link --project-ref "$PROJECT_REF"

echo "Creating application schema export..."
supabase db dump --schema=public,private --file="$OUT/schema.sql"

echo "Creating application data export..."
supabase db dump --schema=public,private --data-only --use-copy --file="$OUT/data.sql"

(
  cd "$OUT"
  sha256sum schema.sql data.sql > SHA256SUMS
)

cat > "$OUT/README.txt" <<EOF
EHOS logical backup
Created UTC: $STAMP
Source project ref: $PROJECT_REF

Files:
- schema.sql
- data.sql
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

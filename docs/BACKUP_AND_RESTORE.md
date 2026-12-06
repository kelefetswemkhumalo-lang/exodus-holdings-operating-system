# EHOS Backup and Restore Standard

**Status:** Manual backup procedure documented; no backup artifact or restore drill exists. Migration archive is 18/18 exact-matched.
**Cost rule:** R0 incremental operating cost. No paid backup add-on, PITR, storage, runner, database or monitoring service.

## 1. Platform reality

Supabase Free does not provide automatic daily backups. Supabase recommends manual logical exports using the Supabase CLI. Daily backups and Point-in-Time Recovery are paid-plan features. Official references:
- Supabase backup guide: https://supabase.com/docs/guides/platform/backups
- Free-plan backup FAQ: https://supabase.com/kb/faqs/platform/free-plan-backups

Supabase Free projects can also pause after seven days of low database activity. A pause is not a backup and does not prove disaster recovery. See https://supabase.com/docs/guides/platform/free-project-pausing.

Render static hosting protects the frontend source and deployment, not Supabase data.

## 2. Backup scope

The repository contains exact migration source and Edge Function source snapshots. These protect source reproducibility, not production data.

The manual logical backup has two SQL exports plus an integrity manifest:

| Artifact | Export | Purpose |
|---|---|---|
| schema.sql | Application-owned schema and definitions | Tables, policies, functions, triggers, indexes |
| data.sql | Application-owned records | EHOS operational data |

| SHA256SUMS | SHA-256 manifest | Integrity validation |

The official Supabase CLI reference states that db dump excludes Supabase-managed schemas, including Auth, Storage and extension-owned schemas. Schema and data are exported separately. The current production role catalogue contains only Supabase-managed roles, so this backup intentionally does not dump or restore raw PostgreSQL roles. See https://supabase.com/docs/reference/cli/supabase-db-dump.

Consequently, this logical export is not a complete Supabase platform image. It does not back up:
- Auth users, TOTP factors, sessions or provider settings.
- Storage object bytes (database metadata is not the file content).
- Edge Function secrets or project secrets.
- Dashboard Auth URLs, OAuth secrets, SMTP credentials or other environment variables.

Those require separate controlled configuration and identity recovery. Never export or commit user passwords, access tokens, refresh tokens, TOTP seeds or recovery codes as ordinary application data.

## 3. R0 backup script

The repository includes scripts/backup-db.sh.

It requires a Supabase project reference, an authenticated Supabase CLI session and Docker. It initialises a temporary CLI workspace, links the target project with `supabase link --project-ref`, then runs linked `supabase db dump` schema and data exports. The database password is requested interactively by the CLI and is never passed as a process argument. The application repository's config is not modified. It sets restrictive file permissions and generates a SHA-256 manifest. It does not export Supabase-managed PostgreSQL roles. It writes outside the Git repository and does not upload files to any service.

Run from a trusted POSIX shell with the Supabase CLI authenticated by `supabase login` and a running Docker daemon:

    SUPABASE_PROJECT_REF=hcbavldplxzeetmvtymh ./scripts/backup-db.sh

The CLI may request the database password in its interactive terminal prompt. The project reference is passed to `supabase link`; no password-bearing connection URL or `--remote` flag is used. Do not pass a full connection URL or password as a command-line argument, put it in shell history, shared chat, GitHub, a public issue or the backup archive. Never paste credentials to the assistant. The script checks that Docker is running before starting.

The script has been committed but has NOT been executed. No backup artifact currently exists.

## 4. Storage and Auth recovery

If EHOS starts storing documents or files, export Storage objects separately. Preserve a manifest containing bucket, object path, content type, size and SHA-256 digest. A database dump is not a file-object backup.

Auth identity recovery is separate from copying database rows. After a disaster, users must reauthenticate; MFA factors and active sessions must not be copied or disclosed as ordinary application data. Document how authorised users will re-enrol MFA under controlled identity recovery.

## 5. Restore drill — mandatory before production data

A restore drill must run against an isolated disposable Supabase/Postgres target. It must never be attempted against the current production project.

Before restore:
1. Confirm the target is isolated and disposable.
2. Verify the target project reference and region.
3. Confirm no production connection string, service key or credential is present in shell history or logs.
4. Verify the backup SHA256SUMS file.
5. Review schema and role export.
6. Revoke broad target default privileges before restoring schema. Supabase documents this requirement because objects created in the target may inherit target defaults:

    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated;

Restore order:
1. Custom roles, reviewed against target platform-managed roles.
2. Application schema.
3. Application data.
4. Required extensions and grants, reviewed against the target.
5. Edge Functions from committed source, with secrets configured separately.
6. Auth URL and provider settings configured separately; test identities reauthenticate and re-enrol MFA.

After restore, prove:
- All 31 EHOS tables exist with RLS and FORCE RLS.
- Policies, grants, RPCs, triggers, indexes and composite foreign keys match expected source.
- No direct client DML has been introduced by target default privileges.
- Audit chain verifies and head matches.
- All 11 acceptance assertions pass using a test identity.
- Kill switches remain global pause ON, integration pause ON, AI execution OFF, governance MFA required ON and test mode ON.
- Auth, Storage objects, Function secrets and required environment settings are separately restored and tested.
- Backup hashes verify.

Record a dated restore report with source backup hash, target reference, schema-diff result, acceptance result, audit result and approver.

## 6. R0 retention rule

A backup is useful only if it can be restored. The minimum proposed policy is:
- Maintain encrypted, dated logical exports outside the repository.
- Keep multiple generations only where free/offline storage capacity permits.
- Retain the SHA-256 manifest with each backup.
- Test restoration to a disposable environment before calling the backup verified.
- If no secure, no-cost off-device storage or isolated restore target is available, record the control as BLOCKED rather than using a paid service or exposing data.

## 7. Current status

| Control | State |
|---|---|
| Migration source archive | PASS — 18/18 exact matches; 145,271 SQL characters |
| Generated public TypeScript database contract | COMMITTED |
| Manual backup script | COMMITTED, NOT EXECUTED |
| Backup artifact | NOT CREATED |
| Isolated restore drill | NOT PERFORMED |
| Supabase-managed Auth/Storage recovery | NOT COMMISSIONED |
| Backup/restore release gate | BLOCKED |

No statement in this document should be read as proof of a completed backup or restore.


## Execution environment limitation

The manual script requires a Supabase CLI installation and Docker because the CLI dump command runs pg_dump in a container. The current EHOS commissioning workflow is operated from an Android device and the connected tool environment does not provide a Docker-backed database dump. The script has therefore been committed but not executed. Do not attempt an incomplete SQL-editor export and call it a full backup.


## Role export decision

A live query of pg_roles found only Supabase-managed PostgreSQL roles (for example anon, authenticated, service_role, authenticator, pgbouncer and supabase_* platform roles). No custom EHOS PostgreSQL roles were found. Do not export or restore this managed role catalogue; it can contain platform-specific privileges and password material. EHOS business roles are stored in public.ehos_roles and memberships in public.ehos_memberships, both part of the application data export.


## 8. Current migration-source status — 6 December 2026

The production migration archive contains 18 applied migrations (145,271 SQL characters), all committed and byte-for-byte matched to the Supabase migration ledger. This improves source recovery but does not change backup status: no logical backup file has been created and no isolated restore drill has been completed. The backup/restore gate remains BLOCKED.

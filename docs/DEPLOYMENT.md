# EHOS frontend deployment

## Live deployment

- URL: https://exodus-holdings-operating-system.onrender.com
- Provider: Render Static Site
- Service ID: `srv-dca1hkgjo6nc739tgak0`
- Repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`
- Branch: `main`
- Publish directory: `web`
- Build command: blank (plain HTML/CSS/JavaScript)
- Supabase project: `hcbavldplxzeetmvtymh`

Render's static-site plan is used because it does not require a paid web service or dedicated database. Included bandwidth/build capacity is finite; monitor it and pause work before any paid overage. No paid add-ons, web services or databases are authorized.

## Frontend release

The current static app contains:
- Founder passwordless sign-in using the official Supabase JavaScript SDK (pinned version 2.120.0) and PKCE.
- TOTP enrollment/recovery and AAL2 session checks.
- Protected rollback-only acceptance-suite invocation.
- First read-only Chief of Staff dashboard with Overview, Portfolio, Workforce, Governance and Operations sections.

The dashboard reads only. It does not expose task creation, evidence submission, approval decisions, system-control changes, financial mutations, customer messaging or AI execution.

## Supabase Auth redirect

Supabase Auth accepted the exact production redirect URL in a passwordless request:
- Site URL: `https://exodus-holdings-operating-system.onrender.com`
- Additional Redirect URL: `https://exodus-holdings-operating-system.onrender.com/`

Keep those values aligned with the canonical Render URL. Magic links must be opened in the same browser profile that requested them so the PKCE verifier is available.

## Verification

From the repository root, run:

```sh
node scripts/verify-static.mjs
```

This is a dependency-free static check; it does not install packages or call external services. No hosted CI runner has been enabled because private GitHub Actions usage beyond the included allowance can be billable, contrary to the R0 rule.

## Supabase backend

All 14 applied migration SQL files have been restored into `supabase/migrations/` and verified byte-for-byte against the live migration ledger. A clean-database replay is still outstanding and must be performed only in an isolated disposable environment, never against production.

## Safety posture

- Global pause ON
- Integration pause ON
- AI execution OFF
- Governance MFA required
- Test mode ON
- Incremental operating budget R0

## Rollback

Render can be rolled back to a previous successful static deployment or the last known-good Git commit. Do not delete Supabase production data or disable audit protections as a rollback shortcut.


## Backup and recovery constraint

The Supabase organization is on the Free plan. Supabase does not provide automatic daily backups on this plan. The repository contains a manual logical export script and restore runbook, but neither has been executed. Do not describe production data as backed up or recoverable until an encrypted export is created and restored successfully to an isolated target. The Supabase CLI dump excludes managed Auth/Storage schemas and Storage file bytes; see docs/BACKUP_AND_RESTORE.md.


## Free-plan continuity and usage limits

- Supabase Free projects may pause after seven days of insufficient database activity. Continued use helps, but Supabase does not guarantee a specific request count will prevent pausing. The founder must monitor Supabase notification emails and restore the project from the Dashboard if paused.
- Supabase Free provides no automatic database backups. The committed manual CLI export script requires a supported shell, Supabase CLI and Docker. It has not been run; no backup exists yet.
- Render static sites are free to deploy but consume the workspace's included outbound bandwidth and build-pipeline allowance. Monitor usage in the Render Dashboard and stop before a paid overage. No paid overage is authorised.

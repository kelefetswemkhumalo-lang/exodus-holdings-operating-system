# EHOS frontend deployment

## Live deployment

- URL: https://exodus-holdings-operating-system.onrender.com
- Provider: Render Static Site
- Service ID: `srv-dca1hkgjo6nc739tgak0`
- Repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`
- Branch: `main`; publish directory: `web`; no build command.
- Supabase project: `hcbavldplxzeetmvtymh`

Render static hosting is used without a paid web service or dedicated database. Bandwidth and build-pipeline allowances are finite; stop before paid overage. R0 does not authorise a paid fallback.

## Frontend

- Founder passwordless authentication using pinned Supabase JS 2.120.0 with PKCE.
- Persistent sessions, TOTP enrollment/recovery and AAL2 checks.
- Protected rollback-only acceptance suite.
- Read-only Chief of Staff dashboard: Overview, Portfolio, Workforce, Governance and Operations.
- Non-interactive tenant-isolation assurance status; one-time test runner removed after a successful real-session test.

The dashboard uses RLS-scoped SELECT queries. It does not expose task creation, evidence submission, approvals, system-control changes, financial mutations, customer messaging or AI execution.

## Authentication

Supabase Auth redirect:
- Site URL: `https://exodus-holdings-operating-system.onrender.com`
- Additional Redirect URL: `https://exodus-holdings-operating-system.onrender.com/`

Magic links must be opened in the same browser profile that requested them so the PKCE verifier remains available. Protected operations require TOTP and a genuine AAL2 session.

## Tenant-probe retirement

The one-time `ehos-tenant-isolation-tests` Edge Function completed the real-session AION/PHUNGA Data API test and has been retired as version 8. JWT verification remains enabled; authenticated requests receive an inert HTTP 410 response. The frontend runner is removed. The retirement migration revoked the probe-only service-role table grants and dropped its lock table and RPCs.

## Source and verification

- All 18 applied Supabase migrations are committed under `supabase/migrations/` and exact-matched to the production migration ledger.
- Six current Edge Function entrypoints are snapshotted under `supabase/functions/`.
- Run static checks from repository root with Node.js 22 or later:

```sh
node scripts/verify-static.mjs
```

No package installation or network access is required. No hosted CI runner is enabled because private-runner compute beyond included quotas may be billable. Static checks do not replace authenticated RLS testing, clean migration replay, browser integration, accessibility or independent security review.

## Current backend evidence

- Founder protected acceptance: 11/11 pass in rollback-only run.
- Real-session tenant test: 11/11 assertions pass for tested Data API SELECT/RLS surfaces; cleanup verified; audit unchanged.
- Tenant probe endpoint retired and temporary service-role privileges removed.
- Database quickcheck: `ok=true`.
- Migration archive: 18/18 exact matches, 145,271 SQL characters.
- Clean rebuild, backup/restore, watchdog and broader RPC tenant coverage remain open.

## Active safeguards

Global pause ON; integration pause ON; AI execution OFF; governance MFA required; test mode ON; incremental operating budget R0.

## Rollback

Render can be rolled back to a previous successful static deployment or known-good Git commit. Do not delete Supabase production data or disable audit protections as a rollback shortcut.

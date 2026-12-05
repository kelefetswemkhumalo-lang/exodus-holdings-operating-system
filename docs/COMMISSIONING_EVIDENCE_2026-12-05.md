# EHOS commissioning evidence — 5 December 2026

## Identity and protected acceptance
- Founder identity `khumzi101@gmail.com`: confirmed.
- Exodus membership: active, role `founder`.
- One verified TOTP factor and one AAL2 founder session.
- Genuine founder Android browser request to `POST /functions/v1/ehos-acceptance-tests`: HTTP 200.
- Authenticated database RPC `ehos_run_acceptance_tests`: HTTP 200.
- Returned suite: `ok=true`; all 11 assertions true; rollback-only execution; audit chain valid; 37 records checked inside test scope.
- Post-test state: zero residual tasks, zero temporary acceptance users, two persistent audit records, verified chain head.

## Database
- 31 EHOS tables with RLS enabled and FORCE RLS.
- 31 read policies.
- No direct client table INSERT/UPDATE/DELETE/TRUNCATE privileges detected for anon/authenticated.
- Four seeded entities; 14 specialist role definitions; 10 workflow RPCs.
- Quickcheck: `ok=true`.
- Active controls: global pause true, integration pause true, AI execution false, governance MFA required true, test mode true.

## Migration source recovery
- 14 applied migration SQL payloads recovered from the Supabase migration ledger.
- 140,469 SQL characters committed to `supabase/migrations/`.
- All 14 GitHub files retrieved and compared exactly with the corresponding ledger values: **14/14 exact matches**.
- No recovered migration was executed during recovery.
- Clean replay against an isolated disposable database remains outstanding.

## Frontend
- Render static URL: https://exodus-holdings-operating-system.onrender.com
- Founder Gateway uses official Supabase JS v2.120.0 with PKCE and persistent session management.
- First read-only Chief of Staff command dashboard committed; deployment follows latest repository commit.
- Dashboard is RLS-scoped and exposes no direct table mutations or AI execution.
- Static verification script added; no paid CI runner enabled.

## Outstanding release risks
- Two-user authenticated tenant-isolation test.
- Clean migration replay and schema diff.
- Two-user authenticated tenant-isolation test.
- Leaked-password protection warning.
- Backup/restore and watchdog/stale-run recovery.
- Independent application-security and workflow-specific legal/compliance reviews.
- Full operational workflows and agent runtime are not commissioned.

## Interpretation
The founder's authenticated acceptance path is proven. Migration source recovery and the first read-only dashboard are delivered. EHOS remains on commissioning HOLD; autonomous execution and consequential business workflows remain disabled.


## Additional assurance checks
- PostgREST negative schema test: requesting `Content-Profile: private` returned HTTP 406 `PGRST106`; only `public` and `graphql_public` are exposed. The internal private schema is not available through the public Data API.
- Database formal release register: 10 gate records, all `PENDING` at the time of query. The GitHub assurance report is a separate evidence register and does not change database gate status.
- Supabase security advisor warning: leaked-password protection remains disabled; this should be enabled before password-based authentication is introduced.
- Final Render deployment `dep-dca5thgic9ks73fbrkm0` reached `live`; live page returned HTTP 200 and served the Founder Gateway plus the read-only Chief of Staff dashboard.
- Unauthenticated browser smoke test: sign-in page visible, authenticated workspace hidden; Global execution PAUSED, Integrations PAUSED, AI execution OFF, budget R0.

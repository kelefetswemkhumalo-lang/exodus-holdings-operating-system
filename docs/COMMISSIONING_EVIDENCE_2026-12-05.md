# EHOS commissioning evidence — 6 December 2026

## Founder identity and protected acceptance
- Founder: `khumzi101@gmail.com`.
- Active membership on Exodus Holdings: role `founder`.
- TOTP factor verified; AAL2 session established.
- Protected founder browser request to `POST /functions/v1/ehos-acceptance-tests`: HTTP 200.
- Authenticated database RPC `ehos_run_acceptance_tests`: HTTP 200.
- All 11 acceptance assertions true; rollback-only execution.
- Audit verifier checked 37 records inside the isolated test transaction; chain valid and head matched.
- Post-test state: zero residual tasks and zero temporary acceptance users; two persistent audit records.

## Real-session tenant isolation
- Founder AAL2 browser invoked tenant probe version 7 on 6 December 2026.
- Supabase function log: HTTP 200 at `2026-12-06T06:58:28.510Z`; founder subject matched configured identity; JWT AMR included `totp` and `magiclink`.
- Result JSON: `ok=true`, `TENANT_ISOLATION_VERIFIED`, all 11 assertions true.
- Two temporary Auth users and two real Auth JWTs; two temporary memberships; two sentinel exceptions.
- AION and PHUNGA each saw only their own company, membership and exception.
- Cross-company visibility denied; founder-only release gates hidden; shared agent registry readable.
- Cleanup complete with zero errors; audit records 2 before and 2 after.
- No email sent; no AI provider called; no task, approval, finance or customer workflow invoked.
- Independent SQL: zero residual test users, memberships, sentinel exceptions and tasks; audit table 2 records; chain valid; quickcheck `ok=true`.

## Tenant probe retirement
- Founder Gateway test button and runner removed.
- Edge Function version 8 deployed with JWT verification still required and inert HTTP 410 response after authentication.
- Deployed v8 source and GitHub source are byte-for-byte equal.
- Migration `20261206070335_ehos_retire_tenant_probe_revoke_service_role_grants_v1` revoked six temporary service-role table grants, dropped the two probe lock RPCs and dropped `public.commissioning_probe_locks`.
- Catalog checks: no service-role SELECT/INSERT/UPDATE/DELETE on the six probe tables; lock table and helper functions absent.

## Database
- 31 EHOS tables; all 31 RLS enabled and FORCE RLS.
- 31 SELECT policies; direct client DML denied.
- Four entity rows: Exodus Holdings, AION, PHUNGA and Future Ventures template. AURA is absent from the register.
- 14 configured specialist role definitions and 10 governed workflow RPCs.
- Foreign-key index diagnostic: zero unindexed foreign keys.
- Two persistent audit records, valid chain and matching head.
- Quickcheck: `ok=true`.

## Migration source integrity
- 18 applied migration SQL payloads committed in `supabase/migrations/`.
- Total SQL characters: 145,271.
- All 18 GitHub files retrieved and compared exactly with Supabase migration ledger statements: 18/18 exact matches.
- No historical migration replayed on production.
- Isolated clean-database replay remains outstanding.

## Frontend
- Render static URL: https://exodus-holdings-operating-system.onrender.com
- Founder Gateway uses Supabase JS 2.120.0 PKCE.
- Read-only Chief of Staff dashboard has Overview, Portfolio, Workforce, Governance and Operations views.
- Dashboard reads RLS-scoped records; no direct writes; no agent execution.
- Tenant probe UI removed and replaced with a verified status.
- Global pause ON; integrations paused; AI OFF; governance MFA required; test mode ON; R0.

## Remaining release risks
- Authenticated tenant coverage beyond the tested SELECT surfaces and all sensitive RPC/write paths.
- Isolated clean migration replay and schema diff.
- Backup export, independent restore drill and separate Auth/Storage recovery.
- Watchdog/stale-run recovery and alert schedule; `pg_cron` and `pg_net` absent.
- Independent application-security and workflow-specific legal/compliance reviews.
- Full write workflows and agent runtime not commissioned.

## Disposition
The founder acceptance path and tested tenant-isolation scope are proven. The temporary probe has been retired and its service-role permissions removed. EHOS remains on commissioning HOLD; no autonomous execution or consequential business workflow is authorised.

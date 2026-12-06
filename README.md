# Exodus Holdings Operating System (EHOS)

Founder-controlled governance, coordination and management-information control plane for Exodus Holdings Group.

**Live application:** https://exodus-holdings-operating-system.onrender.com  
**Backend:** Supabase project `hcbavldplxzeetmvtymh`  
**Incremental operating budget:** R0.

## Current status — 6 December 2026

**Founder authentication: PASS. Protected acceptance: PASS. Tested AION/PHUNGA tenant isolation: PASS. Read-only Chief of Staff dashboard: deployed. Operational release: HOLD.**

EHOS is the first secured control plane for Exodus Holdings Group, not yet a completed autonomous enterprise platform. The Founder Gateway contains an initial read-only command dashboard. The 14 specialist-role definitions are not 14 live autonomous workers.

## Verified foundation

- 31 EHOS public tables with RLS enabled and FORCE RLS.
- 31 read policies; direct client table DML denied for anon/authenticated roles.
- Four seeded entities: Exodus Holdings, AION, PHUNGA and Future Ventures (template). AURA is not yet present in the entity register.
- 14 configured specialist-role definitions and 10 governed workflow RPC entry points.
- Founder identity confirmed; active Exodus founder membership; verified TOTP; AAL2 session.
- Genuine founder-browser protected acceptance request returned HTTP 200; all 11 workflow assertions passed in rollback-only execution.
- Real-session two-identity tenant probe returned `TENANT_ISOLATION_VERIFIED`; all 11 assertions passed on the tested Data API RLS surfaces.
- Tenant-probe cleanup complete: two temporary Auth users, memberships and exceptions removed; audit count unchanged.
- 18/18 production migration SQL files exact-match the Supabase migration ledger: 145,271 SQL characters.

These are scoped commissioning results, not a penetration-test report or production certification.

## Current application capabilities

The authenticated, read-only Chief of Staff dashboard provides Overview, Portfolio, Workforce, Governance and Operations views. It displays RLS-visible records from the company register, specialist-role definitions, task and approval queues, exceptions, release gates, feature flags, execution controls and recent audit events.

It does not create tasks, approve work, change controls, move money, contact customers, make lending decisions or execute AI. Queue counts are bounded recent-row views, not full accounting totals.

## Tenant-isolation scope

The 6 December 2026 probe used two temporary synthetic identities with genuine Supabase Auth-issued JWTs through the real Data API. It tested company records, membership self-scope, exception company scope, cross-company denial, founder-only release gates and the shared group agent registry.

This proves the named SELECT/RLS surfaces. It does not prove every company-scoped table, every RPC or any future write workflow. The temporary test endpoint and UI runner were retired after success.

## Source archive and probe retirement

- 18 production-applied migration SQL sources exact-matched.
- Six deployed Edge Function entrypoints captured in GitHub.
- Tenant probe version 8 is an inert JWT-protected HTTP 410 endpoint.
- Probe-only service-role grants were revoked; lock RPCs and lock table were dropped.
- Founder Gateway test button and runner removed; a non-interactive verified status remains.

## Fail-closed controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`

No paid fallback is authorised. When free capacity is exhausted, work must pause or queue.

## Remaining before operational release

1. Replay all 18 migrations against an isolated disposable database and compare resulting schema, grants, functions, policies and triggers.
2. Extend tenant testing to additional company-scoped relations and security-sensitive RPC/write paths.
3. Complete independent SECURITY DEFINER, application-security and penetration review.
4. Produce an encrypted manual backup and complete an isolated restore drill. The CLI script remains unexecuted; no backup artifact exists.
5. Design a no-cost watchdog/stale-run recovery strategy. `pg_cron` and `pg_net` are not installed; no watchdog is active.
6. Address the leaked-password-protection advisor warning without upgrading or introducing password authentication. EHOS remains passwordless-only under R0.
7. Commission a read-only operational pilot before any write workflow or AI provider.
8. Obtain explicit founder release approval.

EHOS remains on commissioning HOLD. Passing authentication and selected RLS tests is not permission to activate autonomous execution.

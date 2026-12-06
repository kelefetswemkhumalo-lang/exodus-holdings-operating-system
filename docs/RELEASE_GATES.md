# EHOS release gates — current state

**Last reconciled:** 6 December 2026  
**Disposition:** Commissioning HOLD. Founder acceptance and the tested tenant-isolation scope pass; full operational release remains blocked.

| Gate | Current state | Evidence / boundary |
|---|---|---|
| G01 Source archive | PASS | 18/18 applied migrations exact-match production ledger; 145,271 SQL characters |
| G02 Founder authentication | PASS | Confirmed founder identity, active Exodus membership, verified TOTP and AAL2 session |
| G03 Protected workflow acceptance | PASS | Genuine founder browser JWT; Edge Function and DB RPC HTTP 200; 11/11 assertions; rollback-only |
| G04 Tenant isolation — tested scope | PASS | Real Auth-issued JWTs for temporary AION/PHUNGA identities through the Data API; all 11 assertions true; cleanup complete; audit count unchanged |
| G05 Temporary probe retirement | PASS | UI runner removed; endpoint v8 JWT-required inert 410; temporary service-role grants revoked; lock RPCs/table dropped |
| G06 Database foundation | PASS — DIAGNOSTIC | 31/31 EHOS tables RLS and FORCE RLS; 31 policies; direct client DML denied; quickcheck `ok=true` |
| G07 Founder command dashboard | PASS — READ ONLY | Five authenticated command views; ten RLS-scoped read sources; no direct table-write controls |
| G08 Broader tenant policy coverage | PARTIAL | Tested company, membership, exception, release-gate and agent-registry SELECT surfaces. Other relations and RPC/write paths need separate tests |
| G09 Clean migration replay | BLOCKED | Source archive is exact; isolated disposable database replay and schema diff not executed |
| G10 Backup/restore | BLOCKED | Manual script/runbook committed; no backup artifact or restore drill |
| G11 Watchdog/operations | BLOCKED | `pg_cron` and `pg_net` absent; no scheduled watchdog, stale-run recovery or alert schedule |
| G12 Security assurance | PARTIAL | Selected RLS, grants, API exposure and endpoint boundaries tested; independent penetration test and complete SECURITY DEFINER review outstanding |
| G13 Platform Auth warning | OPEN | Leaked-password protection warning remains; EHOS stays passwordless-only under R0 |
| G14 Business workflows | BLOCKED | No authorised write workflows, customer messaging, payments or lending decision automation |
| G15 Agent runtime | OFF | 14 role definitions exist; no production autonomous workforce is commissioned |
| G16 Legal and compliance | BLOCKED | Workflow-specific POPIA, credit, FICA/payment and consumer obligations require review |
| G17 Operational release | HOLD | Founder approval only after all applicable gates pass |

## Tenant-isolation proof — exact scope

On 6 December 2026, the founder's genuine AAL2 browser session invoked tenant probe version 7. Supabase recorded HTTP 200 with the founder subject, authenticated role, and `totp` + `magiclink` AMR. The supplied result JSON returned `ok=true`, `TENANT_ISOLATION_VERIFIED`, and all 11 assertions true.

Two temporary synthetic identities obtained real Supabase Auth JWTs. Their separate Data API sessions showed:
- AION operator saw only AION company, own membership and own sentinel exception.
- PHUNGA operator saw only PHUNGA company, own membership and own sentinel exception.
- Cross-company rows were denied.
- Founder-only release gates were hidden from operator tokens.
- The group-wide agent registry remained readable by design.

Cleanup reported two users, two memberships and two exceptions created, then complete deletion with no errors. Audit records were 2 before and after. Independent SQL confirmed zero remaining temporary users, memberships, sentinel exceptions or tasks; the audit chain remained valid. No email or AI provider was used.

**Scope limitation:** the result proves the tested Data API SELECT/RLS surfaces, not every company-scoped relation or RPC/write operation.

## Temporary probe retirement

After success, the browser test button and runner were removed. The Edge Function now runs as version 8, JWT verification required, inert HTTP 410. The retirement migration revoked the temporary service-role table grants and dropped the two probe lock RPCs and lock table. Post-migration catalog checks show no service-role SELECT/INSERT/UPDATE/DELETE on the six affected EHOS tables.

## Database release-gate register

The database's formal `ehos_release_gates` register is separate from this GitHub evidence matrix. It remains governed data and is not automatically changed by GitHub commits. Its 10 rows remain `PENDING` until a governed verification workflow records an authorised approver, timestamp and evidence reference.

## Active fail-closed controls
- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`
- Incremental operating budget: R0

**No autonomous or consequential business execution is authorised.**

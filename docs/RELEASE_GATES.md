# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Git source control | PARTIAL | Deployed functions and latest hardening migrations committed; original SQL for first 13 applied migrations remains absent |
| G02 Static hosting | PASS | Render static site live; public HTTPS smoke tests HTTP 200 |
| G03 Database foundation | PASS — DIAGNOSTIC | 31 EHOS tables; all RLS enabled and forced; 31 SELECT policies; direct client DML denied |
| G04 RPC privilege boundary | PASS — CHECKED | Anonymous EXECUTE removed from private helper RPCs not requiring it; authenticated grants preserved |
| G05 Founder identity/membership | PASS | Confirmed founder identity and active Exodus founder membership |
| G06 Founder TOTP/AAL2 | PASS — VERIFIED | One verified TOTP factor; Auth MFA login event; one AAL2 founder session |
| G07 Database acceptance suite | PASS — SYNTHETIC ROLLBACK | 11/11 assertions passed using transaction-local synthetic claims; all test writes rolled back |
| G08 Protected HTTP acceptance | PENDING | Invoke `ehos-acceptance-tests` from founder's authenticated browser session; JWT verification must pass |
| G09 CORS / unauthenticated boundary | PASS — NEGATIVE TESTS | Approved Render preflight 204; untrusted origin 403; anonymous protected POST 401 |
| G10 Anonymous data boundary | PASS — NEGATIVE TEST | Anonymous read of company table denied by PostgreSQL privileges |
| G11 Tenant isolation | PARTIAL | Founder-vs-anonymous boundary tested; two independent authenticated users and cross-tenant access remain untested |
| G12 Web command UI | BLOCKED | Founder Gateway only; full role-aware Chief of Staff dashboard not built |
| G13 AI runtime | OFF | No commissioned runtime; strict schemas, R0 quotas, idempotency, approvals and kill-switch tests required |
| G14 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts, backup/restore and runbook not proven |
| G15 Migration reproducibility | BLOCKED | Original SQL source for first 13 production migrations still needs recovery or reviewed reconstruction |
| G16 Security/legal assurance | BLOCKED | Leaked-password protection warning; independent security review and workflow-specific legal review outstanding |
| G17 Operational release | HOLD | Founder release approval after all applicable gates pass |

## Active fail-closed controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`

**Release rule:** no operational or autonomous activation until gates have dated, reviewable evidence. A source file, successful schema diagnostic or synthetic test alone does not prove production readiness.


## Verified closure — 5 December 2026

- **G08 Protected HTTP acceptance: PASS.** Genuine founder browser request returned HTTP 200; Supabase logs verify the founder UUID and the authenticated database RPC also returned HTTP 200. The browser response confirms all 11 assertions true and rollback-only execution.
- **G05/G06 Founder identity and AAL2: PASS.** Confirmed founder membership, verified TOTP factor and one AAL2 session.
- **Post-test cleanliness: PASS.** Two persistent audit records, zero tasks, zero temporary test users; audit chain valid. The 37-record chain verification was within the rolled-back test transaction.

The remaining release gates are unchanged: authenticated two-tenant isolation, full Chief of Staff dashboard, runtime/orchestration, watchdog and recovery, migration reproducibility, independent security review, and operational release approval. All execution controls remain fail-closed.

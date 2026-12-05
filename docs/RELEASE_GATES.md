# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Git source control | PASS — FOUNDATION | Private repository connected; founder gateway and governance docs committed |
| G02 Static hosting | PASS — INITIAL DEPLOY | Render static site deployed; deploy event succeeded; public HTTPS returned HTTP 200 |
| G03 Database foundation | COMMISSIONED | 31 EHOS tables; all 31 report RLS enabled and forced; policies and diagnostics retained |
| G04 RPC privilege boundary | DATABASE CHECKS PASS | Governed RPC and no direct client DML checks; independent security review remains |
| G05 Rollback acceptance | SYNTHETIC PASS | 11 assertions passed in rollback-only transaction; real founder AAL2 invocation still required |
| G06 Founder authentication/MFA | PARTIAL | Founder email confirmed and active Exodus founder membership verified; no TOTP factor currently enrolled |
| G07 Auth redirect configuration | BLOCKED | Add exact Render URL to Supabase Site URL and redirect allow-list; then prove live magic-link redirect |
| G08 Tenant isolation | BLOCKED | Two real Auth identities tested through actual Data API sessions |
| G09 Web command UI | BLOCKED | Founder Gateway only; full role-aware Chief of Staff dashboard not built |
| G10 AI runtime | OFF | Strict schema, provider allowlist, R0 quota enforcement, idempotency, approvals and kill-switch tests |
| G11 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts and operational runbook |
| G12 Backup/legal/release | BLOCKED | Restore drill, audit re-verification, independent security and legal review, founder release approval |

**Release rule:** keep `global_pause`, `integration_pause`, and `test_mode` enabled and `ai_execution_enabled` disabled until relevant gates have passed with dated, reviewable evidence.

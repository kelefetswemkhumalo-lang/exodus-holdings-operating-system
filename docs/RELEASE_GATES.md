# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Git source control | PASS — FOUNDATION | Private repository connected; founder gateway and governance docs committed |
| G02 Static hosting | PASS — INITIAL DEPLOY | Render static site deployed; latest build and deploy events succeeded; public HTTPS returned HTTP 200 |
| G03 Database foundation | COMMISSIONED | 31 EHOS tables; all 31 report RLS enabled and forced; policies and diagnostics retained |
| G04 RPC privilege boundary | DATABASE CHECKS PASS | Governed RPC and no direct client DML checks; independent security review remains |
| G05 Rollback acceptance | SYNTHETIC PASS | 11 assertions passed in rollback-only transaction; real founder AAL2 invocation still required |
| G06 Founder identity/membership | PASS | Founder email confirmed; active Exodus membership with founder role verified |
| G07 Production Auth redirect | PASS — API VALIDATED | Supabase Auth accepted a passwordless request with exact Render redirect URL; email delivery and user click remain unverified |
| G08 Founder TOTP/AAL2 | BLOCKED | No TOTP factor enrolled at last database verification; founder must enrol and verify via live gateway |
| G09 Authenticated acceptance suite | BLOCKED | Requires genuine founder JWT and AAL2 session |
| G10 Tenant isolation | BLOCKED | Two real Auth identities tested through actual Data API sessions |
| G11 Web command UI | BLOCKED | Founder Gateway only; full role-aware Chief of Staff dashboard not built |
| G12 AI runtime | OFF | Strict schema, provider allowlist, R0 quota enforcement, idempotency, approvals and kill-switch tests |
| G13 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts and operational runbook |
| G14 Backup/legal/release | BLOCKED | Restore drill, audit re-verification, independent security and legal review, founder release approval |

**Release rule:** keep `global_pause`, `integration_pause`, and `test_mode` enabled and `ai_execution_enabled` disabled until relevant gates have passed with dated, reviewable evidence.

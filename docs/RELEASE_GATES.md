# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Git source control | PARTIAL | Private repo exists; founder gateway committed; exact live migrations and Edge Function source still need reconciliation |
| G02 Database foundation | COMMISSIONED | 31-table foundation, forced RLS, policies and diagnostic evidence |
| G03 RPC privilege boundary | DATABASE CHECKS PASS | Governed RPC and no direct client DML checks; independent security review remains |
| G04 Rollback acceptance | SYNTHETIC PASS | 11 assertions passed in rollback-only transaction; real founder AAL2 invocation still required |
| G05 Founder authentication/MFA | PARTIAL | Auth identity and active Exodus founder membership confirmed; live TOTP/AAL2 verification not yet evidenced |
| G06 Tenant isolation | BLOCKED | Two real Auth identities tested through actual Data API sessions |
| G07 Web command UI | BLOCKED | Static commissioning gateway only; full role-aware dashboard not built |
| G08 AI runtime | OFF | Strict schema, provider allowlist, R0 quota enforcement, idempotency, approvals and kill-switch tests |
| G09 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts and operational runbook |
| G10 Backup/legal/release | BLOCKED | Restore drill, audit re-verification, independent security and legal review, founder release approval |

**Release rule:** keep `global_pause`, `integration_pause`, and `test_mode` enabled and `ai_execution_enabled` disabled until the relevant gates have passed with dated, reviewable evidence.

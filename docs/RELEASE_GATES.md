# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Git source control | PARTIAL | Deployed Edge Function snapshots and latest hardening migration committed; original SQL for first 13 applied migrations remains absent |
| G02 Static hosting | PASS — INITIAL DEPLOY | Render static site live; public HTTPS smoke test HTTP 200; OTP cooldown visible in deployed source |
| G03 Database foundation | PASS — DIAGNOSTIC | 31 EHOS tables; all report RLS enabled and forced; 31 SELECT policies; direct client DML denied |
| G04 RPC privilege boundary | PASS — CHECKED | Anonymous EXECUTE removed from private helper RPCs not requiring it; authenticated grants preserved; quickcheck passes |
| G05 Rollback acceptance | SYNTHETIC PASS | 11 assertions passed in rollback-only transaction; real founder AAL2 invocation still required |
| G06 Founder identity/membership | PASS | Founder email confirmed; active Exodus membership with founder role verified |
| G07 Production Auth redirect | PASS — API VALIDATED | Supabase Auth accepted exact Render redirect; actual mailbox delivery and link use remain unverified |
| G08 Founder TOTP/AAL2 | BLOCKED | Founder must enrol TOTP and prove a genuine AAL2 session |
| G09 Authenticated acceptance suite | BLOCKED | Requires genuine founder JWT and AAL2 session |
| G10 Tenant isolation | BLOCKED | Two real Auth identities tested through actual Data API sessions |
| G11 Web command UI | BLOCKED | Founder Gateway only; full role-aware Chief of Staff dashboard not built |
| G12 AI runtime | OFF | No commissioned runtime; strict schemas, R0 quota enforcement, idempotency, approvals and kill-switch tests required |
| G13 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts, backup/restore and runbook not proven |
| G14 Security and legal assurance | BLOCKED | Leaked-password protection warning; independent security review and workflow-specific legal/compliance review outstanding |
| G15 Operational release | HOLD | Founder release approval required after all applicable gates pass |

## Active fail-closed controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`

**Release rule:** no operational or autonomous activation until gates have dated, reviewable evidence. A source file, green smoke test or schema diagnostic alone does not prove production readiness.

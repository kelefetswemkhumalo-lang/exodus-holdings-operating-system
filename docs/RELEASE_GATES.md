# EHOS release gates

| Gate | State | Evidence required |
|---|---|---|
| G01 Git source control | PARTIAL | Deployed Edge Function snapshots and latest hardening migration committed; original SQL for first 13 applied migrations remains absent |
| G02 Static hosting | PASS — INITIAL DEPLOY | Render static site live; public HTTPS smoke test HTTP 200 |
| G03 Database foundation | PASS — DIAGNOSTIC | 31 EHOS tables; all report RLS enabled and forced; 31 SELECT policies; direct client DML denied |
| G04 RPC privilege boundary | PASS — CHECKED | Anonymous EXECUTE removed from private helper RPCs not requiring it; authenticated grants preserved; quickcheck passes |
| G05 Rollback acceptance | SYNTHETIC PASS | 11 assertions passed in rollback-only transaction; real founder AAL2 invocation still required |
| G06 Founder identity/membership | PASS | Founder email confirmed; active Exodus membership with founder role verified |
| G07 Production Auth redirect | PASS — API VALIDATED | Supabase Auth accepted exact Render redirect; callback requests returned successfully |
| G08 Founder Gateway SDK | PASS — BROWSER SMOKE | Pinned Supabase JS 2.120.0 loads; Auth client initialises; live browser smoke passed; invalid callback handled explicitly |
| G09 Fresh PKCE founder sign-in | PENDING | Old email links were implicit-flow, successfully used and consumed; one fresh link from the corrected SDK must be completed in the same Chrome browser |
| G10 Founder TOTP/AAL2 | BLOCKED | Four Auth sessions were observed, all AAL1; zero TOTP factors enrolled |
| G11 Authenticated acceptance suite | BLOCKED | Requires genuine founder JWT and AAL2 session |
| G12 Tenant isolation | BLOCKED | Two real Auth identities tested through actual Data API sessions |
| G13 Web command UI | BLOCKED | Founder Gateway only; full role-aware Chief of Staff dashboard not built |
| G14 AI runtime | OFF | No commissioned runtime; strict schemas, R0 quota enforcement, idempotency, approvals and kill-switch tests required |
| G15 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts, backup/restore and runbook not proven |
| G16 Security and legal assurance | BLOCKED | Leaked-password protection warning; independent security review and workflow-specific legal/compliance review outstanding |
| G17 Operational release | HOLD | Founder release approval required after all applicable gates pass |

## Authentication diagnosis (5 December 2026)

- Supabase logged successful founder `login_method: implicit` events at 18:45:29 and 18:56:28 SAST, with `GET /verify` returning HTTP 303.
- The 18:56 login produced an AAL1 Auth session, but the previous gateway failed to render/retain the signed-in state reliably.
- The new gateway uses pinned `@supabase/supabase-js 2.120.0` with PKCE, automatic URL-code exchange and SDK-managed persistence.
- Production smoke test: SDK initialised successfully; invalid callback was handled without sending email.
- A fresh PKCE sign-in must still be completed by the founder in the same Chrome browser that requested the link.

## Active fail-closed controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`

**Release rule:** no operational or autonomous activation until gates have dated, reviewable evidence. A source file, green smoke test or schema diagnostic alone does not prove production readiness.

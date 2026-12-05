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
| G08 Founder Gateway PKCE | PASS — BROWSER SMOKE | Pinned Supabase JS 2.120.0 loads; Auth client initialises; browser smoke passed |
| G09 Founder session | PASS — AAL1 | Fresh PKCE session established for the founder |
| G10 TOTP enrollment | PENDING FACTOR RECOVERY | One unverified factor exists; first create/challenge succeeded; repeat create was blocked by name conflict; UI recovery fix is live |
| G11 Founder AAL2 | BLOCKED | Complete TOTP verification and prove a genuine AAL2 session |
| G12 Authenticated acceptance suite | BLOCKED | Requires genuine founder JWT and AAL2 session |
| G13 Tenant isolation | BLOCKED | Two real Auth identities tested through actual Data API sessions |
| G14 Web command UI | BLOCKED | Founder Gateway only; full role-aware Chief of Staff dashboard not built |
| G15 AI runtime | OFF | No commissioned runtime; strict schemas, R0 quota enforcement, idempotency, approvals and kill-switch tests required |
| G16 Watchdog/operations | BLOCKED | Recovery, deduplication, schedule, alerts, backup/restore and runbook not proven |
| G17 Security and legal assurance | BLOCKED | Leaked-password protection warning; independent security review and workflow-specific legal/compliance review outstanding |
| G18 Operational release | HOLD | Founder release approval required after all applicable gates pass |

## TOTP recovery diagnosis (5 December 2026)

- An initial TOTP factor and challenge were created successfully at 20:20:11–20:20:12 SAST.
- The factor remains `unverified`.
- Two subsequent create attempts returned HTTP 422 `mfa_factor_name_conflict`.
- Root cause was incomplete discovery of pending factors and a repeatable create action.
- The live gateway now unions MFA factor response collections, renders a distinct pending-setup state, supports verification with a previously saved key, and provides an explicit replace-incomplete-setup action.
- No new email is required for TOTP recovery.
- Founder verification and AAL2 remain pending.

## Active fail-closed controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `require_mfa_for_governance = true`
- `test_mode = true`

**Release rule:** no operational or autonomous activation until gates have dated, reviewable evidence. A source file, green smoke test or schema diagnostic alone does not prove production readiness.

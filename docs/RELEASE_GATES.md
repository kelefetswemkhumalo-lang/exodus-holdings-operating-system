# EHOS release gates — current state

**Last reconciled:** 6 December 2026  
**Disposition:** Commissioning HOLD. Founder authentication, protected acceptance and the tested AION/PHUNGA Data API tenant-isolation scope pass. The governed command workspace is deployed; operational release remains blocked.

| Gate | Current state | Evidence / boundary |
|---|---|---|
| G01 Source archive | PASS | 19/19 applied migrations exact-match production ledger; 160,675 SQL characters |
| G02 Founder authentication | PASS | Confirmed founder identity, active Exodus membership, verified TOTP and AAL2 session |
| G03 Protected workflow acceptance | PASS — EARLIER REAL SESSION | Genuine founder browser JWT; Edge Function and DB RPC HTTP 200; earlier 11/11 assertions; rollback-only |
| G04 Tenant isolation — tested scope | PASS | Real Auth-issued AION/PHUNGA JWTs through Data API; all 11 assertions true; cleanup complete; audit count unchanged |
| G05 Temporary probe retirement | PASS | UI runner removed; tenant probe v8 JWT-required inert 410; temporary service-role grants revoked; lock RPCs/table dropped |
| G06 Database foundation | PASS — DIAGNOSTIC | 31/31 EHOS tables RLS and FORCE RLS; 31 policies; direct client DML denied; quickcheck `ok=true` |
| G07 Chief of Staff command workspace | PASS — GOVERNED FIRST RELEASE | Five authenticated views; 11 RLS-scoped SELECT sources; six named RPC workflow surfaces; no direct table DML |
| G08 Task intake | INTEGRATED — HELD | `ehos_create_task`; cryptographic idempotency; frozen exact payload after ambiguous transport; AAL2/entity/agent checks; live global/integration pauses block creation |
| G09 Task lifecycle and founder submission | INTEGRATED — NOT EXERCISED ON LIVE BUSINESS DATA | FSM-specific transition menu and reason; founder review uses `ehos_submit_for_founder`; row lock + unique pending-request index; 12/12 synthetic rollback acceptance assertions passed |
| G10 Evidence lifecycle | INTEGRATED — NOT EXERCISED | `ehos_add_evidence` and `ehos_verify_evidence`; HTTPS/SHA validation and independent-review UI; zero open tasks/evidence |
| G11 Founder approval desk | INTEGRATED — NOT EXERCISED | `ehos_decide_approval`; explicit rationale, pending-state and no-self-approval checks; zero pending requests |
| G12 Broader tenant policy coverage | PARTIAL | Real-session proof covers named company, membership, exception, release-gate and shared-agent SELECT surfaces; other relations and RPC/write paths remain untested |
| G13 Clean migration replay | BLOCKED | Source archive exact; isolated disposable database replay and schema diff not executed |
| G14 Backup/restore | BLOCKED | Manual script/runbook committed; no backup artifact or restore drill |
| G15 Watchdog/operations | BLOCKED | `pg_cron` and `pg_net` absent; no scheduled watchdog, stale-run recovery or alert schedule |
| G16 Security assurance | PARTIAL | Selected RLS, grants, API exposure and endpoint boundaries tested; independent penetration test and complete SECURITY DEFINER review outstanding |
| G17 Platform Auth warning | OPEN | Leaked-password protection warning remains; EHOS stays passwordless-only under R0 |
| G18 Legal and compliance | BLOCKED | Workflow-specific POPIA, NCA, FICA/payment and consumer obligations require legal review |
| G19 Agent runtime | OFF | 14 role definitions exist; no production autonomous workforce is commissioned |
| G20 Operational release | HOLD | Founder approval only after all applicable gates pass |

## Current live operating state

- Companies: 4; agent-role definitions: 14.
- Tasks: 0; approvals: 0; evidence: 0; exceptions: 0; agent runs: 0.
- Formal database release-gate rows: 10, all PENDING.
- Global pause: ON.
- Integration pause: ON.
- AI execution: OFF.
- Governance MFA: required.
- Test mode: ON.
- Incremental operating budget: R0.

## Task FSM and founder-review safety

The UI mirrors the observed database FSM. It excludes generic `WAITING FOR FOUNDER` and `COMPLETED` transitions. Founder review requires a dedicated RPC; the new migration adds a per-task pending-request unique index and same-proposer replay. The database remains authoritative for all transitions and approval decisions.

## Workflow action boundary

The task, evidence and approval UIs invoke existing or hardened database RPCs. No direct table write methods are exposed. UI integration is not the same as successful production workflow commissioning: no task, evidence or approval record exists, so the UI actions have not been exercised on positive live business data.

The 12/12 acceptance result was executed in a rollback-only database test harness with a simulated founder claim context. It proves the tested function path and rollback assertions; it is not a fresh real-browser JWT acceptance run. The earlier genuine founder browser acceptance was 11/11.

The database's formal release-gate register is separate from this GitHub evidence matrix. Its 10 rows remain PENDING; no GitHub commit or UI action silently promotes them.

## Design item requiring resolution

The current `ehos_create_task` RPC returns `AI_EXECUTION_NOT_YET_APPROVED` when `ai_execution_enabled=true`. The UI mirrors the observed server behaviour; the flag remains false and has not been toggled. Review semantics before changing it.

## No-go controls

No autonomous or consequential business execution is authorised. Do not relax global pause, integration pause, governance MFA, test mode or the R0 cost ceiling to make a UI test pass.

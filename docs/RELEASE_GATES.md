# EHOS release gates — current state

**Last reconciled:** 6 December 2026  
**Disposition:** Commissioning HOLD. Founder authentication, protected acceptance and the tested AION/PHUNGA Data API tenant-isolation scope pass. The governed command workspace is deployed; operational release remains blocked.

| Gate | Current state | Evidence / boundary |
|---|---|---|
| G01 Source archive | PASS | 18/18 applied migrations exact-match production ledger; 145,271 SQL characters |
| G02 Founder authentication | PASS | Confirmed founder identity, active Exodus membership, verified TOTP and AAL2 session |
| G03 Protected workflow acceptance | PASS | Genuine founder browser JWT; Edge Function and DB RPC HTTP 200; 11/11 assertions; rollback-only |
| G04 Tenant isolation — tested scope | PASS | Real Auth-issued AION/PHUNGA JWTs through Data API; all 11 assertions true; cleanup complete; audit count unchanged |
| G05 Temporary probe retirement | PASS | UI runner removed; tenant probe v8 JWT-required inert 410; temporary service-role grants revoked; lock RPCs/table dropped |
| G06 Database foundation | PASS — DIAGNOSTIC | 31/31 EHOS tables RLS and FORCE RLS; 31 policies; direct client DML denied; quickcheck `ok=true` |
| G07 Chief of Staff command workspace | PASS — GOVERNED FIRST RELEASE | Five authenticated views; 11 RLS-scoped SELECT sources; four named RPC workflow surfaces; no direct table DML |
| G08 Task intake | INTEGRATED — HELD | `ehos_create_task` connected; immutable payload/idempotency key; ambiguous responses freeze exact retry; AAL2/company/entity/agent checks; global and integration pauses block creation |
| G09 Evidence lifecycle | INTEGRATED — NOT EXERCISED | `ehos_add_evidence` and `ehos_verify_evidence` connected; HTTPS/SHA validation and independent-review UI; zero open tasks and zero evidence rows |
| G10 Founder approval desk | INTEGRATED — NOT EXERCISED | `ehos_decide_approval` connected; explicit rationale, pending-state and no-self-approval checks; zero pending requests |
| G11 Broader tenant policy coverage | PARTIAL | Real-session proof covers named company, membership, exception, release-gate and shared-agent SELECT surfaces; other relations and RPC/write paths remain untested |
| G12 Clean migration replay | BLOCKED | Source archive exact; isolated disposable database replay and schema diff not executed |
| G13 Backup/restore | BLOCKED | Manual script/runbook committed; no backup artifact or restore drill |
| G14 Watchdog/operations | BLOCKED | `pg_cron` and `pg_net` absent; no scheduled watchdog, stale-run recovery or alert schedule |
| G15 Security assurance | PARTIAL | Selected RLS, grants, API exposure and endpoint boundaries tested; independent penetration test and complete SECURITY DEFINER review outstanding |
| G16 Platform Auth warning | OPEN | Leaked-password protection warning remains; EHOS stays passwordless-only under R0 |
| G17 Legal and compliance | BLOCKED | Workflow-specific POPIA, NCA, FICA/payment and consumer obligations require legal review |
| G18 Agent runtime | OFF | 14 role definitions exist; no production autonomous workforce is commissioned |
| G19 Operational release | HOLD | Founder approval only after all applicable gates pass |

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

## Workflow action boundary

The task, evidence and approval UIs invoke the existing RPCs. No direct table write methods are exposed. UI integration is not the same as successful production workflow commissioning: none of the four paths has been run against a positive live business record because the current data set has no eligible records and the task-intake kill switches remain active.

The database's formal release-gate register is separate from this GitHub evidence matrix. Its 10 rows remain PENDING; no GitHub commit or UI action silently promotes them.

## Design issue requiring resolution

The current `ehos_create_task` RPC returns `AI_EXECUTION_NOT_YET_APPROVED` when `ai_execution_enabled=true`. This matches the existing acceptance test, but the control name can be read as the opposite of the implemented rule. The observed server behaviour is preserved and the control remains false until the flag semantics are formally reviewed and tested. No control was changed during this build.

## No-go controls

No autonomous or consequential business execution is authorised. Do not relax the global pause, integration pause, MFA requirement, test mode or R0 cost ceiling to make a UI test pass.

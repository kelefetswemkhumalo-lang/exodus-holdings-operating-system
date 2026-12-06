# Exodus Holdings Operating System (EHOS)

Founder-controlled governance, coordination and management-information control plane for Exodus Holdings Group.

**Live application:** https://exodus-holdings-operating-system.onrender.com  
**Backend:** Supabase project `hcbavldplxzeetmvtymh`  
**Incremental operating budget:** R0.

## Current status — 6 December 2026

**Founder authentication: PASS. Protected acceptance: PASS. Tested AION/PHUNGA tenant isolation: PASS for named Data API SELECT/RLS surfaces. Governed command workspace: deployed. Task intake and lifecycle: integrated, with production execution held. Operational release: HOLD.**

EHOS is a secured control-plane foundation, not yet a complete autonomous enterprise operating system. The Founder Gateway now includes a five-section Chief of Staff workspace and six manually invoked, server-governed workflow actions. The 14 specialist-role definitions are not 14 live autonomous workers.

## Verified foundation

- 31 EHOS public tables with RLS enabled and FORCE RLS.
- 31 SELECT policies; no direct anon/authenticated table DML privileges on EHOS tables.
- Four seeded entities: Exodus Holdings, AION, PHUNGA and Future Ventures (template). AURA is not yet present in the entity register.
- 14 configured specialist-role definitions and 10 governed workflow RPC entry points; six are connected to the Founder workspace.
- Founder identity confirmed; active Exodus founder membership; verified TOTP; AAL2 session.
- Genuine founder-browser protected acceptance request returned HTTP 200; all 11 workflow assertions passed in rollback-only execution.
- Real-session two-identity AION/PHUNGA tenant probe returned `TENANT_ISOLATION_VERIFIED`; 11 assertions passed for the named Data API SELECT/RLS surfaces. Temporary identities, memberships and fixtures were removed; audit count was unchanged.
- Temporary tenant probe retired as JWT-protected inert HTTP 410; temporary service-role grants revoked and lock objects dropped.
- 25/25 production migration SQL files exact-match the Supabase migration ledger: 177,405 SQL characters.

These are scoped commissioning results, not a penetration-test report or production certification.
- Public diagnostics hardened: anonymous execution of the detailed quick-check RPC is revoked; public health now returns only a minimal `ok` / `status` response through an invoker wrapper. Deployed Edge Functions `ehos-quickcheck` v4 and `ehos-console` v6 serve the minimized health interface.

## Command workspace capabilities

The authenticated Founder workspace has Overview, Portfolio, Workforce, Governance and Operations views. It reads 11 RLS-scoped EHOS data sources: companies, agents, tasks, approvals, evidence, exceptions, release gates, system controls, feature flags, agent runs and audit events.

Six manually invoked workflow actions use the existing database RPCs:

1. **Task intake:** `ehos_create_task`. Requires AAL2 in the UI, active entity and enabled role, explicit founder confirmation and a cryptographic idempotency key. The server checks company role, default workspace, global pause, integration pause, governance MFA and the existing AI-execution control rule.
2. **Evidence submission:** `ehos_add_evidence`. Requires an open task, company-role authority, meaningful description, HTTPS source URL if supplied and valid SHA-256 if supplied. The UI additionally requires AAL2. New evidence is PENDING; submission does not verify it or complete a task.
3. **Evidence review:** `ehos_verify_evidence`. Requires AAL2 group-founder authority, a PENDING evidence item and a reviewer other than its submitter. Rejection requires a reason.
4. **Task state progression:** `ehos_transition_task`. The UI mirrors the observed FSM and provides only permitted next states with a reason. `WAITING FOR FOUNDER` and `COMPLETED` are withheld from generic transitions and remain reserved for founder review and approval.
5. **Submit for founder review:** `ehos_submit_for_founder`. Requires AAL2, a permitted company role, a task in `IN PROGRESS` or `WAITING FOR REVIEW`, a summary and rationale. The server now serialises submissions per task and returns the existing pending request on same-proposer retry.
6. **Founder approval:** `ehos_decide_approval`. Requires AAL2 group-founder authority, a PENDING request proposed by somebody else, an explicit decision and written rationale. The server enforces no-self-approval and task completion prerequisites.

No direct table INSERT/UPDATE/DELETE methods are exposed. There is no UI action to change system controls, move money, contact customers, make lending decisions or execute AI.

## Current live operating state

- Companies: 4; specialist-role definitions: 14.
- Tasks: 0; approvals: 0; evidence records: 0; exceptions: 0; agent runs: 0.
- Database release-gate records: 10, all PENDING. GitHub evidence does not silently update the database register.
- Global pause: ON.
- Integration pause: ON.
- AI execution: OFF.
- Governance MFA: required.
- Test mode: ON.
- The task-intake form is held by the global and integration pauses. Evidence intake is unavailable because there are no open tasks. The approval desk has no pending requests. No write workflow was invoked during this build.

**Server-rule clarification:** the current task RPC returns `AI_EXECUTION_NOT_YET_APPROVED` when `ai_execution_enabled=true`. This behaviour is preserved in the UI and tests; the semantics of this flag require formal design review before any control-state change. It has not been silently reinterpreted.

## Public diagnostic boundary

The public health endpoint returns only a minimal service status. The detailed audit-chain verifier is restricted to the group founder with AAL2; its raw internal helper is not callable by API roles. It no longer exposes company, user or agent counts, audit details, diagnostic check results or execution-control values. Neither `anon` nor `authenticated` can execute the detailed quick-check RPC or its internal helper; only database-owner operations retain that path. See `docs/PUBLIC_DIAGNOSTICS_HARDENING_2026-12-06.md`.

The Supabase advisor still flags `private.ehos_audit_chain_head` because RLS is disabled. A catalogue check found no direct anon/authenticated table DML or SELECT privileges, but private-schema API exposure has not been conclusively confirmed. Do not enable RLS without first completing the audit-chain function/access review and defining the correct policy.

## Workforce and operating boundary

The database contains 14 configured specialist roles. They are not live autonomous workers. No production agent runtime, provider orchestration, scheduled watchdog, customer communications or financial automation is commissioned.

## Non-negotiable cost and safety controls

- R0 incremental budget: no paid AI/API/hosting/database/licence/add-on/overage or automatic billing.
- When free capacity is exhausted, work must queue or pause.
- No paid fallback or upgrade is authorised.
- Never commit service-role/secret keys, user JWTs, TOTP secrets, recovery codes or personal/customer data.
- The public Supabase publishable key is used with RLS and restricted grants; it is not a secret.

## Source and verification

- `web/index.html` — Founder Gateway and governed command workspace.
- `supabase/migrations/` — 25 production-applied SQL payloads exact-matched to the production migration ledger.
- `supabase/functions/` — deployed Edge Function source snapshots.
- `src/types/database.types.ts` — generated public-schema TypeScript contract.
- `scripts/verify-static.mjs` — no-dependency static source verifier.
- `scripts/backup-db.sh` and `docs/BACKUP_AND_RESTORE.md` — manual logical backup procedure; NOT EXECUTED.

Run static checks from the repository root with Node.js 22 or later:

```sh
node scripts/verify-static.mjs
```

The script requires no package installation or network access. Its logic has been inspected and exercised in an isolated V8 harness; the native command has not been run on a checked-out working tree in this commissioning session. No hosted CI runner has been enabled because private-runner compute beyond included quotas may be billable.

## Remaining before operational release

1. Replay all 25 migrations against an isolated disposable database and compare schema, grants, functions, policies and triggers.
2. Expand tenant testing to additional company-scoped relations and security-sensitive RPC/write paths.
3. Exercise all six governed workflow actions with separate test identities and isolated fixtures before live operational use.
4. Complete independent SECURITY DEFINER, application-security and penetration review.
5. Produce an encrypted manual backup and complete an isolated restore drill. The CLI script remains unexecuted; no backup artifact exists.
6. Design a no-cost watchdog/stale-run recovery strategy. `pg_cron` and `pg_net` are not installed; no watchdog is active.
7. Resolve the AI-execution control semantic and complete cost/kill-switch assurance.
8. Complete workflow-specific POPIA, NCA, FICA/payment and consumer-law review.
9. Obtain explicit founder release approval.

EHOS remains on commissioning HOLD. Successful authentication, RLS tests and a deployed command UI do not authorise autonomous execution.

## Task lifecycle control

The workspace now mirrors the database task FSM. Permitted generic transitions are limited to the current status' server-defined next states. Every transition requires a reason, is sent through `ehos_transition_task`, and is recorded by the database audit trigger. The interface does not offer direct transitions to `WAITING FOR FOUNDER` or `COMPLETED`; those require the founder-review and approval RPCs.

Founder-review submission is now idempotent. A task row lock serialises requests, and a unique partial index permits at most one PENDING founder request per task. If the original response is lost, the same proposer receives the existing request instead of creating a duplicate. The rollback-only acceptance suite now checks this behaviour.


## Task confirmation integrity

The task acknowledgement is cleared whenever the entity, specialist, priority or work-request text changes, and whenever a live safety blocker appears. A user must explicitly confirm the current request after those changes. An ambiguous transport response freezes the exact payload and idempotency key so a retry cannot silently become a different task.

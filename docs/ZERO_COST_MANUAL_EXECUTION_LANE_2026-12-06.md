# EHOS R0 manual execution lane — 6 December 2026

## Executive state

**Manual execution architecture: BUILT. Historical pre-redesign acceptance: PASS (28/28). Current founder-only plan-orchestration database acceptance: PASS (43/43 rollback-only assertions under transaction-scoped founder/AAL2 claims). Founder-authenticated JWT-protected Edge Function invocation: HTTP 200 observed; handler returned success only after the protected database RPC reported `ok=true`. Exact assertion payload and browser rendering are not independently established by the edge log. Public UI: deployed. Live manual switches: CLOSED. General production release: HOLD.**

This is a continuation of the existing EHOS control plane. It does not replace the task FSM, founder review, audit chain, approval rules, RLS model or existing kill switches.

The execution model is deliberately human-bridged and founder-led: you remain the sole principal; Exodus Holdings owns group governance; the group Chief of Staff receives your directives; AION, AURA, PHUNGA and future ventures each have their own assignment register and dedicated specialist workforce. In the R0 operating mode, you manually operate a genuinely free interface outside EHOS, return the output, and record a founder decision. EHOS does not call model APIs, run autonomous agents or perform browser automation. Your decision is founder acceptance, not independent second-person assurance.

## Non-negotiable R0 boundary

The lane is designed for founder-only use. It requires all of the following:

- No paid API, model API, token-metered call, paid feature, trial-to-paid conversion or paid provider.
- No new hosting, database, automation, licence, add-on, maintenance subscription or overage.
- No automatic provider fallback. When a free interface is unavailable or its limits are reached, work stops or waits.
- External integrations remain paused.
- AI provider/API execution remains disabled.
- Customer messaging and finance mutations remain disabled.
- No money movement, customer account mutation, lending/credit decision, contract signature or other regulated external action.
- The zero-cost value is a founder (or delegated executor) attestation recorded by EHOS. EHOS cannot independently inspect a third-party provider's billing account.

The manual run record uses execution mode `MANUAL_FREE_TIER`, provider `MANUAL_FREE_TIER`, model marker `USER_SELECTED_FREE_UI`, zero prompt/completion tokens, `NOT_METERED` and declared cost ZAR 0.00.

## Governed lifecycle

1. **Founder directive:** the group founder sends a group-level or venture-specific instruction through the Chief of Staff command channel. The Chief of Staff is role 15, assigned to the Exodus parent and to each operating venture as group coordinator.
2. **Task intake:** the authenticated founder with AAL2 submits through `ehos_create_task`. The database checks founder or permitted company authority, active company/workspace, enabled specialist role, active company-to-specialist assignment, global pause, task-intake and manual-execution switches, integration pause ON, AI/API OFF and provider feature flag OFF. Task and run idempotency keys are payload-bound.
3. **Claim:** the founder with AAL2 claims a queued/assigned/in-progress task using `ehos_start_manual_execution`. An advisory transaction lock and a partial unique index prevent concurrent active manual claims for the same company/task. The claim receives a 30-minute lease.
4. **Work packet:** the founder inspects the task objective and confirms it contains no restricted personal/customer information, credentials, account details or confidential content before copying the packet to another service.
5. **Manual work:** the founder manually uses a genuinely free UI, not an API. The task packet requires evidence, sources, limitations, assumptions, risk and human approval boundaries. It forbids claiming that an external action was performed when it was not.
6. **Heartbeat:** `ehos_heartbeat_manual_execution` renews the 30-minute lease and records a checkpoint. It rechecks AAL2, current founder/company authority, run ownership and lease validity.
7. **Completion:** `ehos_complete_manual_execution` requires a zero-cost attestation, result of 20–5,000 characters, an optional HTTPS source and optional SHA-256. It stores an artifact, creates `HUMAN_ATTESTATION` evidence in PENDING, marks the run SUCCEEDED/HUMAN_REVIEW_REQUIRED and moves the task to WAITING FOR REVIEW. Cost is declared R0.00 and metering is NOT_METERED.
8. **Founder review:** the group founder with AAL2 reviews the founder-claimed manual run through `ehos_founder_review_manual_result`, checks the result, artifact and evidence references, selects APPROVE, REVISE or REJECT, and records a written rationale. The approval request records agent-role/run provenance. The response and audit event explicitly mark `independent_second_person_review=false`; this is founder acceptance, not independent second-person review.
9. **Recovery:** after lease expiry, only the group founder with AAL2 can close the expired run. The run becomes TIMED_OUT and the task BLOCKED. Re-queueing requires governed transitions and a new claim.

Retries are safe: task idempotency keys cannot be reused for a different task payload; manual run keys cannot be reused for another task; completion replay returns the original artifact/evidence IDs rather than creating duplicates; founder decision replay is idempotent for the same decision and rationale; expired-run recovery is replay-safe.

Optional delegated work uses separately provisioned Auth users and the company membership desk. A delegated operator can execute; the founder remains the distinct verifier/approver for that operator's output. It is not needed for founder-only operation.
## Founder activation and emergency stop

The Governance view has a founder-only AAL2 activation card and an emergency deactivation action.

To open the manual lane, the founder must sign in through EHOS, complete TOTP elevation to AAL2, enter the exact phrase:

`ACTIVATE ZERO-COST MANUAL LANE`

provide a written reason of at least fifteen characters. **No second active Operator or Company Administrator membership is required.**

The activation RPC checks the authenticated group-founder identity, AAL2, and all of the following safety controls:
- `test_mode=true`
- `require_mfa_for_governance=true`
- `integration_pause=true`
- `ai_execution_enabled=false`
- `ai_provider_execution=false`
- `external_customer_messaging=false`
- `finance_mutations=false`

On success it changes only:
- `global_pause=false`
- `task_intake_enabled=true`
- `manual_execution_enabled=true`

It writes an audit event identifying the manual-only, R0 mode. It does not create a task or run. No external API is invoked.

The founder-only AAL2 emergency deactivation sets:
- `global_pause=true`
- `task_intake_enabled=false`
- `manual_execution_enabled=false`

It preserves integration pause, AI/API restrictions, customer-messaging and finance-mutation restrictions. The action is audited. Existing run/evidence history is retained for review or recovery. If the last eligible delegated Operator/Company Administrator membership is revoked, the membership-revocation RPC automatically raises global pause, closes task intake and manual execution, and writes `MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR`. This last-operator auto-pause is defence in depth for delegated access, not a founder-activation prerequisite.

The live switches remain deliberately CLOSED until the founder invokes the activation card in the real authenticated AAL2 browser session. The activation function's rollback-only synthetic coverage does not itself activate the live lane. An administrative database connection is not a substitute for the founder's signed AAL2 session.
## Founder-only execution and optional delegated maker-checker

There is currently one Supabase Auth user: the Exodus group founder. EHOS does not offer self-signup or create Auth users. **A second human account is not required** to activate or use the restricted R0 manual lane.

The founder's authority is implemented as:
1. The authenticated Exodus group-founder membership is the single group-wide authority; the founder does not need separate memberships on AION, AURA or PHUNGA.
2. The founder signs in using the existing Auth account and completes a genuine TOTP AAL2 challenge.
3. The founder submits a directive through the Chief of Staff command channel and selects Exodus Holdings or an active operating venture.
4. EHOS routes the task to the Chief of Staff role (group executive/coordinator) or a specialist assigned to that entity. Assignment checks are repeated by the database when task intake and manual execution begin.
5. The founder claims the task, uses a genuinely free manual interface outside EHOS without sharing restricted data, returns the result, and records APPROVE, REVISE or REJECT with a written rationale.

The completed-run review is stored with `review_mode='FOUNDER_REVIEW_OF_AGENT_OUTPUT'`, agent-run provenance, evidence and artifact references. The database response and audit event explicitly record `independent_second_person_review=false`. This is deliberate: a sole founder cannot provide independent second-person assurance to themselves. The founder's decision is an accountable ownership decision, not a substitute for an external auditor, board-level segregation, regulated approval or independent assurance.

### Optional delegated maker-checker

Additional company memberships are optional, not an activation prerequisite. When the founder chooses to delegate execution to another person, that Auth user must already exist in Supabase Auth. The founder can then grant an Operator role to that existing user from Governance → Company access. The operator can perform the work; the founder remains the separate evidence verifier and approval authority. Revoking the last eligible delegated operator retains a fail-closed emergency pause as defence in depth.

## Rollback acceptance

The original pre-founder-only manual lane returned `ok=true` with **28/28 rollback-only assertions**. That result is retained as historical evidence for the older two-person activation version only.

The founder-only redesign expanded the protected acceptance function. The current database suite returned `ok=true` with **43/43 assertions true**. The run exercised founder-only lane activation, role-15 Chief of Staff intake, manual run start, zero-cost completion, founder review, task/evidence completion, idempotent replay, continuous integration-pause guards, delegated-operator auto-pause and audit-chain integrity.

**Authentication boundary (updated 7 December 2026):** the 43/43 result above is the database rollback-only suite executed under transaction-scoped synthetic founder/AAL2 claims; it is separate from the live HTTP observation. Production logs at `2026-12-07T05:21:24Z` record the deployed `ehos-acceptance-tests` Edge Function v2 receiving an Android Chrome browser `POST` with HTTP 200. The request metadata records the authenticated founder subject, `role=authenticated` and TOTP in `amr_methods`. Auth logs also show a successful refresh-token exchange at `05:20:50Z` and a subsequent `/user` verification with HTTP 200. The deployed handler calls `auth.getUser()` and returns HTTP 200 only when `ehos_run_acceptance_tests()` returns `data.ok === true`. This verifies the live signed-session → Auth verification → protected database RPC → success-response path for that run. The Edge log does not retain the response JSON or individual assertion results, so the 43/43 count remains attributable to the separate rollback-only suite; browser rendering and other dashboard RPC interactions remain unverified. Do not attribute the 7 December refresh to the branch-only refresh helper: that change is not deployed on `main`.

The acceptance harness runs inside a rollback-only subtransaction. After the latest run, persistent business counts were rechecked: zero tasks, approval requests, evidence items, manual runs and artifacts; two persistent audit events; ten release gates still PENDING. The audit chain was valid with 80 records checked inside the acceptance transaction. The live control switches remained CLOSED after rollback.
The earlier 28-assertion version included:
- global pause and task-intake barriers;
- manual lane disabled barrier;
- integrations paused while internal manual intake remains possible;
- AI/API flag blocks the manual path;
- manual-run idempotency and task-key payload binding;
- heartbeat/lease renewal;
- zero-cost completion and PENDING evidence;
- exact completion idempotency;
- independent founder verification and approval;
- expired-lease recovery and recovery idempotency;
- founder/AAL2 activation and emergency deactivation;
- automatic global pause/task/manual shutdown when the final eligible delegated operator is revoked;
- audit-chain integrity.

The acceptance harness runs inside a rollback-only subtransaction. Post-test database state was checked after the earlier suite: zero tasks, approvals, evidence items, manual runs, artifacts and exceptions; the release-gate register remained 10 PENDING. The live controls remain CLOSED. The current 43-assertion suite has passed at the database function layer; the signed browser/HTTP run remains outstanding.

## Chief of Staff planning, specialist delegation and synthesis — 6 December 2026

The R0 manual lane now supports a founder-approved plan/delegation cycle without adding model APIs or unattended workers:

1. You send a group or venture instruction through **Message your Chief of Staff**. EHOS records a role-15 task against the selected company.
2. The manual work packet contains the exact specialist roles assigned to that company. You use a genuinely free, manually operated interface to prepare a version 1.0 JSON plan with 1–12 work items, measurable acceptance criteria and explicit `depends_on` references.
3. You inspect the proposed scope, sources, assumptions, specialist assignments, risk boundaries and acceptance criteria in the Founder Gateway. Your AAL2 approval invokes `ehos_accept_chief_of_staff_plan`.
4. The database validates every role against the selected entity's assignment register, validates plan schema and dependency references, creates specialist tasks and a role-15 synthesis task, adds dependency edges and records the plan, founder approval and audit provenance atomically.
5. Only root tasks with no predecessor are placed in QUEUED after the founder approves the plan. Dependent work remains SCOPED until every dependency is COMPLETED. After all specialist work is completed and founder-reviewed, the synthesis task becomes eligible to be queued.
6. The founder can use **Release dependency-ready work** in the plan register. The server rechecks global pause, task intake, manual execution, integration pause, AI/provider, customer messaging and finance kill switches at release time. It queues only work whose dependency rows all point to COMPLETED tasks.

Idempotency is keyed to the Chief of Staff run. Retrying the same versioned JSON plan returns the original plan/task map rather than creating duplicate specialist tasks. Reusing the same run with a different plan payload is rejected. The release operation is also safe to retry.

**Execution boundary:** this is governed work planning and task-graph orchestration, not autonomous model execution. The model-generated plan is prepared manually using a free interface, the founder explicitly approves it, and each specialist task still uses the R0 manual work-packet/lease/result/founder-review process. No provider API is called, no external system is mutated, no customer is contacted and no money is moved. A synthesis task is another manual role-15 task after specialist dependencies are complete.

The current database suite exercised a two-stage AION plan (operations root followed by risk review), exact replay, downstream hold, dependency release and final synthesis release. All synthetic plan/task/run/evidence records rolled back; the live plan table remains empty.

## Current control snapshot

| Control | Live state |
|---|---|
| Global pause | ON |
| Task intake | OFF |
| Manual execution | OFF |
| External integration pause | ON |
| AI execution | OFF |
| AI provider feature | OFF |
| Customer messaging | OFF |
| Finance mutations | OFF |
| Governance MFA | Required |
| Test mode | ON |

## Remaining commissioning work

- Invoke the founder activation card in the real browser AAL2 session.
- A second Auth account is optional and only needed for delegated maker-checker operations.
- Complete the signed-JWT Edge Function and browser acceptance request from the real founder AAL2 session; then complete one non-sensitive founder-only manual task and review the output.
- Replay all 58 recorded production migrations on a clean disposable isolated database, then compare the resulting schema, grants, functions, policies, triggers and indexes with the live production state. Do not replay recovered archival files against production.
- Execute an encrypted backup and isolated restore drill.
- Complete expanded tenant/RPC security review and independent application/penetration testing.
- Resolve the outstanding private audit-chain head RLS/API exposure advisory with a reviewed policy/function model.
- Keep general production release and external/financial operations on HOLD until the remaining release gates are approved.

This lane makes governed manual work executable at zero incremental cost. It is not a claim that autonomous agents, provider APIs or business-critical integrations are live.

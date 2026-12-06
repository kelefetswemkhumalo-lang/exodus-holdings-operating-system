# EHOS R0 manual execution lane — 6 December 2026

## Executive state

**Manual execution architecture: BUILT. Protected rollback acceptance: PASS (28/28). Public UI: deployed through the existing Render static service. Live manual switches: CLOSED. General production release: HOLD.**

This is a continuation of the existing EHOS control plane. It does not replace the task FSM, founder review, audit chain, approval rules, RLS model or existing kill switches.

The execution model is deliberately human-bridged: EHOS packages governed work, leases it to an authorised operator, records checkpoints and results, and submits evidence for independent founder review. The operator uses a genuinely free, manually operated model interface outside EHOS. EHOS does not call a model API or run an autonomous agent.

## Non-negotiable R0 boundary

The lane requires all of the following:

- No paid API, model API, token-metered call, paid feature, trial-to-paid conversion or paid provider.
- No new hosting, database, automation, licence, add-on, maintenance subscription or overage.
- No automatic provider fallback. When a free interface is unavailable or its limits are reached, work stops or waits.
- External integrations remain paused.
- AI provider/API execution remains disabled.
- Customer messaging and finance mutations remain disabled.
- No money movement, customer account mutation, lending/credit decision, contract signature or other regulated external action.
- The zero-cost value is an operator attestation recorded by EHOS. EHOS cannot independently inspect a third-party provider's billing account.

The manual run record uses execution mode `MANUAL_FREE_TIER`, provider `MANUAL_FREE_TIER`, model marker `USER_SELECTED_FREE_UI`, zero prompt/completion tokens, `NOT_METERED` and declared cost ZAR 0.00.

## Governed lifecycle

1. **Task intake:** an AAL2 company operator or founder submits a task through `ehos_create_task`. The server checks active company membership, active company/workspace, enabled specialist role, global pause, the explicit task-intake switch, the manual-execution switch, AAL2, AI/API OFF and the provider feature flag OFF. Task and run idempotency keys are payload-bound.
2. **Claim:** an AAL2 operator claims a queued/assigned/in-progress task using `ehos_start_manual_execution`. An advisory transaction lock and a partial unique index prevent concurrent active manual claims for the same company/task. The claim receives a 30-minute lease.
3. **Work packet:** the operator inspects the task objective and confirms it contains no restricted personal/customer information, credentials, account details or confidential content before copying the packet to another service.
4. **Manual work:** the operator manually uses a genuinely free UI, not an API. The task packet requires evidence, sources, limitations, assumptions, risk and human approval boundaries. It forbids claiming that an external action was performed when it was not.
5. **Heartbeat:** `ehos_heartbeat_manual_execution` renews the 30-minute lease and records a checkpoint. It rechecks AAL2, current operator membership, run ownership and lease validity.
6. **Completion:** `ehos_complete_manual_execution` requires a zero-cost attestation, result of 20–5,000 characters, an optional HTTPS source and optional SHA-256. It stores an artifact, creates `HUMAN_ATTESTATION` evidence in PENDING, marks the run SUCCEEDED/HUMAN_REVIEW_REQUIRED and moves the task to WAITING FOR REVIEW. Cost is declared R0.00 and metering is NOT_METERED.
7. **Independent review:** a different group founder with AAL2 verifies evidence and approves or rejects the founder-review request. An operator cannot verify or approve their own submission; a founder cannot self-approve their own proposal.
8. **Recovery:** after lease expiry, only the group founder with AAL2 can close the expired run. The run becomes TIMED_OUT and the task BLOCKED. Re-queueing requires governed transitions and a new claim.

Retries are safe: task idempotency keys cannot be reused for a different task payload; manual run keys cannot be reused for another task; completion replay returns the original artifact/evidence IDs rather than creating duplicates; expired-run recovery is replay-safe.

## Founder activation and emergency stop

The Governance view has a founder-only AAL2 activation card and an emergency deactivation action.

To open the manual lane, the founder must sign in through EHOS, complete TOTP elevation to AAL2, enter the exact phrase:

`ACTIVATE ZERO-COST MANUAL LANE`

provide a written reason of at least fifteen characters, and ensure a separate active Exodus Operator or Company Administrator membership already exists.

The activation RPC refuses unless a different active Exodus member has the `operator` or `company_admin` role and all of the following controls are in the required state:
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

It preserves integration pause, AI/API restrictions, customer-messaging and finance-mutation restrictions. The action is audited. Existing run/evidence history is retained for review or recovery. If the last eligible Operator/Company Administrator membership is revoked, the membership-revocation RPC automatically raises global pause, closes task intake and manual execution, and writes `MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR`.

The activation path refuses a founder-only account: at least one separate active Exodus Operator/Company Administrator membership is required. With only the founder Auth identity currently provisioned, the live switches remain closed. The live switches were deliberately left closed during build and acceptance. The activation function was exercised within the rollback-only suite; its changes rolled back. The live UI activation must be invoked in the founder's authenticated browser session. An administrative database connection is not a substitute for the founder's signed AAL2 session.

## Operator provisioning and maker-checker

There is currently only one Supabase Auth user: the group founder. EHOS does not offer self-signup or create Auth users.

To enable a true maker-checker cycle:
1. Provision a second Auth user in the Supabase Auth dashboard using the free Auth capability and an email address controlled by the intended operator.
2. Sign in to EHOS as the founder and complete AAL2.
3. In Governance → Company access, grant that existing Auth user the Operator role for the relevant company, with a documented reason.
4. The operator signs in using the same email, enrols TOTP and elevates to AAL2.
5. The operator submits/executes tasks; the founder separately verifies evidence and approves.

Do not use the founder account to perform a task that the same founder must independently approve. The database rejects self-verification/self-approval.

## Rollback acceptance

The protected acceptance suite was run using a founder identity and AAL2 claim context. It returned `ok=true` and **28/28 assertions passed**, including:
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
- activation refusal without a separate active operator/company admin;
- automatic global pause/task/manual shutdown after revoking the final eligible operator;
- audit-chain integrity.

The acceptance harness runs inside a rollback-only subtransaction. Post-test database state was checked: zero tasks, approvals, evidence items, manual runs, artifacts and exceptions; the release-gate register remained 10 PENDING. The live controls remained CLOSED.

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
- Provision a separate operator Auth account and grant membership.
- Complete one real but non-sensitive test task from operator claim through manual output, evidence verification and founder approval.
- Replay all 39 migrations on a disposable isolated database.
- Execute an encrypted backup and isolated restore drill.
- Complete expanded tenant/RPC security review and independent application/penetration testing.
- Resolve the outstanding private audit-chain head RLS/API exposure advisory with a reviewed policy/function model.
- Keep general production release and external/financial operations on HOLD until the remaining release gates are approved.

This lane makes governed manual work executable at zero incremental cost. It is not a claim that autonomous agents, provider APIs or business-critical integrations are live.

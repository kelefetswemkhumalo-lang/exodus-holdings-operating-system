# Exodus Holdings Operating System (EHOS)

Founder-controlled governance, coordination and management-information control plane for Exodus Holdings Group.

**Live application:** https://exodus-holdings-operating-system.onrender.com  
**Backend:** Supabase project `hcbavldplxzeetmvtymh`  
**Incremental operating budget:** R0.

## Current status — 6 December 2026

**Founder identity and TOTP AAL2 were previously verified. AION/PHUNGA tenant-isolation tests passed for the named Data API SELECT/RLS surfaces. The founder-only R0 manual lane is implemented; its current database acceptance suite passed 43/43 rollback-only assertions under a transaction-scoped founder/AAL2 claims context. The signed-JWT browser and Edge Function HTTP path remain unverified for this latest suite. Live switches remain closed. Operational release: commissioning HOLD.**

EHOS is a secured control-plane foundation, not yet a complete autonomous enterprise operating system. The Founder Gateway includes group-level Chief of Staff command intake, a venture-scoped specialist assignment register, governed task lifecycle, manual execution leases, evidence and founder-review workflows. Fifteen configured role definitions (14 specialist roles plus the group Chief of Staff) are not 15 live autonomous workers.

## Verified foundation

- 33 EHOS public tables with RLS enabled and FORCE RLS.
- Live database quickcheck: `FOUNDATION_HEALTHY`; all 33 public tables and the private audit-chain head have RLS enabled and FORCE RLS, all five seed entities and all 15 configured roles validate, and zero public foreign keys remain unindexed.
- 33 SELECT policies; zero anon or authenticated direct INSERT/UPDATE/DELETE table privileges on EHOS tables.
- Four operating entities: Exodus Holdings (group parent), AION, AURA and PHUNGA; one Future Ventures template. AURA has an active company record and workspace.
- 15 configured workforce roles: one group Chief of Staff and 14 specialist roles. The database contains 60 entity-to-role assignment rows across Exodus Holdings, AION, AURA and PHUNGA.
- Versioned specialist operating standard v1.0.0 defines all 15 role playbooks, an evidence-first research protocol, measurable acceptance checks, specialist collaboration/handoff contracts, scope and escalation boundaries, and a proposal-only capability evolution path. Manual work packets load the assigned role's playbook before copying; Chief of Staff must research before planning and may invoke two explicit decision lenses.
- Founder identity confirmed; active Exodus founder membership; verified TOTP; AAL2 session.
- Genuine founder-browser protected acceptance request returned HTTP 200; all 11 workflow assertions passed in rollback-only execution.
- Real-session two-identity AION/PHUNGA tenant probe returned `TENANT_ISOLATION_VERIFIED`; 11 assertions passed for the named Data API SELECT/RLS surfaces. Temporary identities, memberships and fixtures were removed; audit count was unchanged.
- Temporary tenant probe retired as JWT-protected inert HTTP 410; temporary service-role grants revoked and lock objects dropped.
- 58/58 production migration SQL files exact-match the Supabase migration ledger: 685,864 SQL characters. Archive filenames use their exact Supabase migration version identifiers.

These are scoped commissioning results, not a penetration-test report or production certification. The original two-person manual-lane version passed 28/28 rollback-only assertions. The current founder-only plan-orchestration database suite returned `ok=true` with 43/43 assertions passing, including founder-only activation, Chief of Staff plan creation, specialist assignment validation, two-stage dependency release, synthesis release, exact plan replay, zero-cost manual runs, founder review, delegated-operator auto-pause and audit-chain integrity. The run used transaction-scoped synthetic founder/AAL2 claims through the protected database acceptance wrapper; it did not verify a signed JWT, the HTTP Edge Function path or the browser's authenticated RPC calls. All synthetic tasks, plans, runs, artifacts and evidence rolled back. The earlier 28/28 and 37/37 results are historical suite versions, not the current result.
- Public diagnostics hardened: anonymous execution of the detailed quick-check RPC is revoked; public health now returns only a minimal `ok` / `status` response through an invoker wrapper. Deployed Edge Functions `ehos-quickcheck` v4 and `ehos-console` v6 serve the minimized health interface.

## Command workspace capabilities

The authenticated workspace has Overview, Portfolio, Workforce, Governance and Operations views. It reads 14 RLS-scoped EHOS data sources: companies, agents, company-to-agent assignments, Chief of Staff plans, tasks, approvals, evidence, exceptions, release gates, system controls, feature flags, agent runs, memberships and audit events.

The **Message your Chief of Staff** card records your group-level or venture-specific instruction as a task assigned to role 15. The Chief of Staff work packet includes the selected venture's actual specialist roster and a versioned JSON plan schema. You can return the plan, inspect it and approve it through the founder-only plan review panel. EHOS then creates entity-scoped specialist tasks, explicit dependency edges and a synthesis task; only root tasks are queued after your approval, while dependent tasks and synthesis remain held until their prerequisites are completed. This is governed task orchestration, not autonomous AI execution: the plan is prepared through a manually operated free interface, and specialists still use the human-bridged R0 workflow.

Core task, evidence, approval, plan-orchestration and manual-lane actions use the existing database RPCs:

1. **Task intake:** `ehos_create_task`. Requires AAL2, active entity and enabled company role, explicit request confirmation and cryptographic idempotency key. The server checks company role, default workspace, global pause, task-intake switch, manual-lane switch, governance MFA, AI/API OFF and provider feature flag OFF. Internal manual task intake does not require external integrations to be unpaused.
2. **Evidence submission:** `ehos_add_evidence`. Requires an open task, company-role authority, meaningful description, HTTPS source URL if supplied and valid SHA-256 if supplied. The UI additionally requires AAL2. New evidence is PENDING; submission does not verify it or complete a task.
3. **Evidence review:** `ehos_verify_evidence`. Requires AAL2 group-founder authority, a PENDING evidence item and a reviewer other than its submitter. Rejection requires a reason.
4. **Task state progression:** `ehos_transition_task`. The UI mirrors the observed FSM and provides only permitted next states with a reason. `WAITING FOR FOUNDER` and `COMPLETED` are withheld from generic transitions and remain reserved for founder review and approval.
5. **Submit for founder review:** `ehos_submit_for_founder`. Requires AAL2, a permitted company role, a task in `IN PROGRESS` or `WAITING FOR REVIEW`, a summary and rationale. The server now serialises submissions per task and returns the existing pending request on same-proposer retry.
6. **Founder approval:** `ehos_decide_approval`. Requires AAL2 group-founder authority, a PENDING request proposed by somebody else, an explicit decision and written rationale. The server enforces no-self-approval and task completion prerequisites.

7. **Chief of Staff plan acceptance:** `ehos_accept_chief_of_staff_plan`. Requires the founder's own completed zero-cost role-15 run, AAL2, a versioned plan, 1–12 specialist work items, entity-assigned specialist roles, measurable acceptance criteria and valid dependency references. In one transaction, it creates the specialist tasks and synthesis task, records dependency edges, accepts the Chief of Staff parent output through the founder-review provenance path, queues only root tasks and stores the exact plan/task map for idempotent replay.

8. **Dependency-ready task release:** `ehos_release_ready_chief_of_staff_tasks`. Requires founder AAL2, global pause OFF, task intake and manual execution ON, integrations paused, and AI/provider/customer/finance controls OFF. It queues only plan tasks whose recorded dependencies are all COMPLETED. The function is safe to retry and cannot bypass incomplete prerequisites.

No direct table INSERT/UPDATE/DELETE methods are exposed. The only system-control mutation in the UI is the group founder's AAL2-gated activation/deactivation of the restricted manual lane. It cannot enable AI/API providers, external integrations, customer messaging or finance mutations.

## Zero-cost manual execution lane

The execution path is human-operated, not an autonomous agent runtime. It is explicitly separated from AI provider/API execution and external integrations.

- The group founder with AAL2 may open the lane using the Governance activation card, the exact confirmation phrase ACTIVATE ZERO-COST MANUAL LANE, and a written reason. The database checks test mode ON, governance MFA required, integration pause ON, AI/API execution OFF, and AI-provider, customer-messaging and finance-mutation flags OFF. A second human account is not required.
- Activation changes only global pause OFF, task intake ON and manual execution ON. It leaves external integrations paused and AI/API execution disabled. The deactivation action immediately sets global pause ON and closes both manual switches; actions are audited. Revoking the last eligible operator/company-admin membership also automatically closes the lane and records a separate emergency-pause audit event.
- The group founder with AAL2 can submit a governed task, transition permitted task states, claim a task with an exclusive 30-minute lease, renew a heartbeat, copy a structured work packet and return a result. Separately provisioned operators may be used when the founder elects to delegate. A run is recorded as MANUAL_FREE_TIER, NOT_METERED, zero tokens and declared R0.00.
- The founder (or an explicitly delegated operator) must use a genuinely free, manually operated model interface outside EHOS. EHOS does not call a provider API, perform browser automation, send customer communications or mutate financial/external systems. The zero-cost result is an operator attestation; EHOS cannot independently verify another provider's billing state.
- The founder or delegated operator must inspect and redact the objective before copying it outside EHOS. The UI warns against personal data, customer identifiers, credentials, financial account data and confidential material. Do not paste restricted information into external models.
- Completion stores a run result and artifact, creates HUMAN_ATTESTATION evidence in PENDING, and moves the task to WAITING FOR REVIEW. A founder-claimed manual run is reviewed through the separate `FOUNDER_REVIEW_OF_AGENT_OUTPUT` provenance path: the founder records APPROVE, REVISE or REJECT with rationale. The audit response explicitly states `independent_second_person_review=false`; this is founder acceptance, not independent assurance. When a different person performs delegated work, the conventional maker-checker path keeps founder verification and approval separate.
- Run leases, heartbeats, result submissions, task submissions and recovery are idempotent. A lost mobile response can be retried with the same key and payload; duplicate artifacts/evidence are not created. Expired work is returned to BLOCKED by founder recovery and requires governed re-scoping.

Current commissioning state: the lane activation switches remain OFF. The founder UI has the activation and emergency-stop controls, but they have not yet been invoked in the live browser session. No task or manual run has been created.

Sole-founder operating model: Supabase currently has one Auth user, the group founder. A second human account is not required to activate the restricted manual lane. The founder can issue directives, execute tasks manually through genuinely free interfaces, submit output and record the founder decision, all under AAL2 and server-enforced kill switches. That is founder acceptance, not independent second-person assurance. Additional company memberships remain optional for delegated work; when a different operator performs work, the existing maker-checker path keeps founder verification and approval separate. EHOS does not create accounts or allow self-signup.

Detailed run-state, kill-switch and activation procedure: see [the R0 manual execution lane specification](docs/ZERO_COST_MANUAL_EXECUTION_LANE_2026-12-06.md).

## Current live operating state

- Company records: 5 (4 operating entities plus 1 template); configured workforce roles: 15.
- Tasks: 0; approvals: 0; evidence records: 0; exceptions: 0; agent runs: 0.
- Database release-gate records: 10, all PENDING. GitHub evidence does not silently update the database register.
- Global pause: ON.
- Task intake: OFF.
- Manual execution: OFF.
- Integration pause: ON.
- AI execution: OFF; AI provider execution flag OFF.
- Customer messaging: OFF.
- Finance mutations: OFF.
- Governance MFA: required.
- Test mode: ON.
- No tasks, approvals, evidence, manual runs or artifacts exist. Ten release gates remain PENDING. The activation card is ready but has not been used.

**Provider boundary:** AI execution and the AI provider feature flag must remain OFF for the manual lane. The R0 manual lane is a separate execution mode; it does not make API calls or execute autonomous models.

## Public diagnostic boundary

The public health endpoint returns only a minimal service status. The detailed audit-chain verifier is restricted to the group founder with AAL2; its raw internal helper is not callable by API roles. It no longer exposes company, user or agent counts, audit details, diagnostic check results or execution-control values. Neither `anon` nor `authenticated` can execute the detailed quick-check RPC or its internal helper; only database-owner operations retain that path. See `docs/PUBLIC_DIAGNOSTICS_HARDENING_2026-12-06.md`.

The private audit-chain head now has RLS enabled and FORCE RLS, with no direct `anon`/`authenticated` table privileges and no client policy by design. Supabase reports an informational `rls_enabled_no_policy` lint. Before release, verify in Supabase Dashboard → Settings → API that `private` is absent from the PostgREST Exposed schemas list. The SQL session did not expose the live PostgREST schema configuration, and some private SECURITY DEFINER helpers retain authenticated EXECUTE grants for their internal wrapper/policy call paths. Do not add a client policy or revoke those grants without tracing every caller and re-running acceptance.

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
- `supabase/migrations/` — 58 production-applied SQL payloads exact-matched to the production migration ledger.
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

1. Replay all 58 migrations against an isolated disposable database and compare schema, grants, functions, policies and triggers.
2. Expand tenant testing to additional company-scoped relations and security-sensitive RPC/write paths.
3. Run the expanded rollback-only acceptance suite through the founder's genuine AAL2 browser session; after that, complete one non-sensitive founder-only manual task. A second Auth user is optional and only needed for delegated maker-checker operations.
4. Complete independent SECURITY DEFINER, application-security and penetration review.
5. Produce an encrypted manual backup and complete an isolated restore drill. The CLI script remains unexecuted; no backup artifact exists.
6. Design a no-cost watchdog/stale-run recovery strategy. `pg_cron` and `pg_net` are not installed; no watchdog is active.
7. Maintain AI/API, integrations, customer messaging and finance mutation controls OFF; independently review the manual-lane activation and emergency stop before leaving test mode.
8. Complete workflow-specific POPIA, NCA, FICA/payment and consumer-law review.
9. Obtain explicit founder release approval.

EHOS remains on commissioning HOLD for general production use. The restricted manual lane is configured for founder-only activation in test mode; this is not autonomous execution or approval for customer-facing/financial operations.

## Task lifecycle control

The workspace now mirrors the database task FSM. Permitted generic transitions are limited to the current status' server-defined next states. Every transition requires a reason, is sent through `ehos_transition_task`, and is recorded by the database audit trigger. The interface does not offer direct transitions to `WAITING FOR FOUNDER` or `COMPLETED`; those require the founder-review and approval RPCs.

Founder-review submission is now idempotent. A task row lock serialises requests, and a unique partial index permits at most one PENDING founder request per task. If the original response is lost, the same proposer receives the existing request instead of creating a duplicate. The rollback-only acceptance suite now checks this behaviour.


## Task confirmation integrity

The task acknowledgement is cleared whenever the entity, specialist, priority or work-request text changes, and whenever a live safety blocker appears. A user must explicitly confirm the current request after those changes. An ambiguous transport response freezes the exact payload and idempotency key so a retry cannot silently become a different task.


## Specialist operating standard

The role playbooks are source-controlled in `specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json` and described in `docs/SPECIALIST_OPERATING_STANDARD.md`. The registry also maps the 15 role profiles to 15 functional departments and defines task-adaptive, cross-functional routing without changing the live task schema. See the [complete operating standard](docs/SPECIALIST_OPERATING_STANDARD.md) and [machine-readable role profiles](specs/EHOS_SPECIALIST_OPERATING_PROFILES.v1.0.0.json). Every copied manual work packet loads and validates the v1.0.0 registry, then includes the assigned role's mission, expertise, routine, research focus, deliverables, acceptance checks, collaboration contract and escalation boundaries. Chief of Staff must research material unknowns before decomposing a task plan. Its strategic and human-systems lenses provide structured analysis, not fictional-character impersonation, professional credentials or permission to act. A missing, malformed or role-mismatched profile fails closed and prevents copying the packet. Capability updates are proposal-only, version-controlled, tested and founder-reviewed; no role can self-modify or grant itself authority.

- Governance task-state transitions now enforce the configured AAL2 requirement in the database RPC, not only in browser controls. The applied migration is archived as migration 56.
- The Founder Gateway command and manual-work UI now fail closed unless integrations remain paused and AI/provider, external customer messaging and finance-mutation flags remain disabled.
- The sign-in email field no longer contains a prefilled account identity.
- Task-state changes now require an audit rationale of 5–1,000 characters at the database boundary in addition to configured AAL2; null or blank reasons are rejected.

The browser shares a founder-identity-bound promise only while a protected registry read is in flight, then discards it immediately after success or failure. Each later packet build calls the database again, so current founder membership and AAL2 are rechecked. The cache is invalidated on every Supabase auth-state transition (including sign-in, token refresh, MFA verification and sign-out) and on explicit sign-out. A read that completes after the founder identity/AAL2 state changes is discarded; a stale request cannot clear a newer session's in-flight request. This is not secure memory erasure and does not replace endpoint-level authorisation. The cache is invalidated on every Supabase auth-state transition (including sign-in, token refresh, MFA verification and sign-out) and on explicit sign-out. A read that completes after the founder identity/AAL2 state changes is discarded; a stale request cannot clear a newer session's cache. This reduces cross-session residue in the page but is not secure memory erasure and does not replace a browser reload or endpoint-level authorisation.

The specialist registry is not served as a public static asset. It is stored in a private Supabase table with RLS and FORCE RLS; the Founder Gateway retrieves it through `ehos_get_specialist_operating_standard`, which requires active group-founder membership and AAL2. The RPC is not executable by anonymous users. This is a restricted application data path, not a formal classified-environment accreditation.

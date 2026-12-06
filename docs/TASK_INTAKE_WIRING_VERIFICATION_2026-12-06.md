# Task intake wiring verification — 6 December 2026

## Executive result

**Task-intake source wiring: PASS. Operational task submission: HELD by design. EHOS release: HOLD.**

The task-intake UI is present in the deployed Founder Gateway and calls the governed `ehos_create_task` RPC. The browser payload matches the public RPC contract:

- `p_company_id`
- `p_instruction`
- `p_agent_number`
- `p_priority`
- `p_idempotency_key`

The live public RPC delegates to `private.ehos_create_task_internal`. The private function validates the authenticated caller, company execution role, active company, active default workspace, global pause, integration pause, governance MFA, AI-execution control and enabled specialist role. It inserts `workspace_id` from the resolved active default workspace, and records task-received and audit events. Idempotency is enforced at the database boundary.

The earlier workspace-column mismatch is therefore corrected in the current deployed database function. The browser does not write directly to task tables.

## Evidence observed on 6 December

| Control / component | Observed state |
|---|---|
| Supabase project | Active and healthy |
| Applied migration ledger | 20 versions |
| Migration source archive | 20/20 exact source-to-ledger matches; 174,411 SQL characters |
| Founder Gateway | Render static site deployed |
| Task-intake UI | Present; governed RPC path |
| Task creation RPC | Present; delegates to private SECURITY DEFINER helper |
| Workspace resolution | Active `default` workspace required and inserted by server |
| Active default workspaces | Exodus, AION, PHUNGA, Future Ventures |
| Task rows | 0 |
| Task dependency rows | 0 |
| Global pause | ON |
| Integration pause | ON |
| AI execution | OFF |
| Governance MFA | Required |
| Test mode | ON |
| Release gates | 10/10 PENDING |
| Supabase security advisory | Leaked-password protection disabled |

The task table schema requires a non-null `workspace_id`. The current private task-creation helper resolves the active default workspace and supplies its ID in the INSERT. The UI sends the five RPC arguments above; it correctly does not send a workspace ID because workspace selection is authoritative server-side.

## What PASS means — and does not mean

**PASS:** the current UI-to-RPC contract and database implementation are aligned; the workspace mismatch is no longer present in the deployed function definition; server-side controls and idempotency remain in the execution path.

**NOT YET PROVEN:** a live authenticated browser submission, task persistence under an enabled operating posture, full multi-identity end-to-end lifecycle, or production worker dispatch. No live task was created, and none should be created while global and integration pauses remain ON.

The earlier rollback-only acceptance results are evidence of transactional assertions, not proof of a live production task. The current build did not change kill switches or create business records.

## Changes made to the source-of-truth logs

- Updated `README.md` to record the 20 applied migrations, the verified 20/20 exact source match and the current task-intake posture.
- Updated `supabase/DEPLOYED_STATE.md` with the twentieth migration and corrected aggregate SQL character count.
- Corrected `scripts/verify-static.mjs`, which had a stale hard-coded migration count and latest-migration assertion. It now requires the two current December 6 migration files and at least 20 ordered migration sources rather than failing merely because the project advanced beyond the old 19-file baseline.

The static verifier source was updated, but the native Node.js command has not yet been run against a checked-out working tree. Do not report a fresh static-suite pass until it has actually executed.

## Remaining commissioning gates

1. Run `node scripts/verify-static.mjs` from a clean repository checkout on Node.js 22+; record the exact pass/fail count.
2. Execute the authenticated founder rollback-only acceptance suite from the real AAL2 Founder Gateway session; capture the returned assertion set and verify rollback leaves zero business fixtures.
3. Perform isolated two-identity tests for the full task-intake, dependency, evidence, founder-review and approval lifecycle. Do not use live business data.
4. Enable Supabase leaked-password protection and re-run Auth/security checks.
5. Replay all 20 migrations against a disposable clean database; compare schema, functions, policies, grants and triggers.
6. Complete encrypted backup and isolated restore verification.
7. Resolve the AI-execution flag semantics, complete independent SECURITY DEFINER/application-security review, and obtain founder release approval.

## Non-negotiable operating posture

Global pause and integration pause remain ON. AI execution remains OFF. No switch was changed, no customer-facing or financial action was invoked, and no incremental paid service was introduced. EHOS remains on commissioning HOLD.

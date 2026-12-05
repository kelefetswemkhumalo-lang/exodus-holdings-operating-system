# Exodus Holdings Operating System (EHOS)

Founder-controlled operating system for Exodus Holdings Group.

## Current release posture

**Engineering foundation: commissioned. Operational release: HOLD.**

The Supabase project `hcbavldplxzeetmvtymh` contains a hardened 31-table EHOS foundation, 14 specialist-agent definitions, governed database entry points, a rollback-only acceptance suite, and read-only diagnostics. The frontend is being brought under version control in this repository.

The current `web/` directory contains the founder identity and commissioning gateway only. It is **not** the full Chief of Staff command dashboard, and it does not execute agents, move money, or enable integrations.

## Non-negotiable safety controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `test_mode = true`
- No paid AI/API/hosting/database/licence/overage or automatic billing.
- When free capacity is unavailable, work must pause or queue.
- Never commit Supabase service-role keys, user JWTs, TOTP secrets, recovery codes, or personal data.
- Public Supabase publishable key is intentionally used only with RLS and restricted database privileges; it is not a secret.
- Founder TOTP enrollment and verification must be completed by the founder. Never bypass AAL2.

## Repository layout

- `web/index.html` — static founder identity/commissioning gateway.
- `docs/DEPLOYMENT.md` — hosting decision and deployment instructions.
- `docs/RELEASE_GATES.md` — current release gates and required evidence.

## Live diagnostics

- Read-only quickcheck: https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-quickcheck
- Read-only assurance console: https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-console

These diagnostics are not a production security certification.

## Required before operational activation

1. Reconcile and commit the exact live database migration source and all Edge Function source.
2. Deploy the frontend to an appropriate free static host; configure the exact Auth redirect allow-list.
3. Complete a real founder TOTP/AAL2 session and run the authenticated rollback-only acceptance suite.
4. Test two-user tenant isolation through real Auth-issued sessions.
5. Build the full role-aware Chief of Staff dashboard and agent/task workflows.
6. Verify cost enforcement, idempotency, watchdog recovery, backup/restore, audit verification and independent security review.
7. Obtain explicit founder release authorization.

Do not mark a gate PASS based on code presence alone. Each PASS requires dated execution evidence.

# Exodus Holdings Operating System (EHOS)

Founder-controlled operating system for Exodus Holdings Group.

## Current release posture

**Founder Gateway: deployed. EHOS operational release: HOLD.**

Live gateway: https://exodus-holdings-operating-system.onrender.com

The private GitHub repository is connected to a free Render Static Site. The first deployment completed successfully and the public HTTPS page returned HTTP 200. The current `web/` directory contains the founder identity and commissioning gateway only. It is **not** the full Chief of Staff command dashboard, and it does not execute agents, move money, or enable integrations.

The Supabase project `hcbavldplxzeetmvtymh` contains a hardened 31-table EHOS foundation, 14 specialist-agent definitions, governed database entry points, a rollback-only acceptance suite, and read-only diagnostics.

## Non-negotiable safety controls

- `global_pause = true`
- `integration_pause = true`
- `ai_execution_enabled = false`
- `test_mode = true`
- R0 incremental operating budget: no paid AI/API/hosting/database/licence/overage or automatic billing.
- When free capacity is unavailable, work must pause or queue.
- Never commit Supabase service-role/secret keys, user JWTs, TOTP secrets, recovery codes, or personal data.
- Public Supabase publishable key is intentionally used only with RLS and restricted database privileges; it is not a secret.
- Founder TOTP enrollment and verification must be completed by the founder. Never bypass AAL2.

## Repository layout

- `web/index.html` — static founder identity/commissioning gateway using pinned Supabase JS PKCE session handling.
- `docs/DEPLOYMENT.md` — hosting and authentication configuration.
- `docs/RELEASE_GATES.md` — release gates and evidence.
- `docs/COMMISSIONING_EVIDENCE_2026-12-05.md` — deployment and backend verification record.\n- `docs/ENGINEERING_ASSURANCE_REVIEW_2026-12-05.md` — evidence-backed engineering review, risks and release disposition.\n- `supabase/DEPLOYED_STATE.md` — live migration history and deployed Edge Function inventory.\n- `supabase/functions/` — source snapshots of deployed Edge Functions.\n- `supabase/migrations/` — tracked migration SQL from the latest hardening change; earlier migration source recovery remains outstanding.

## Live diagnostics

- Read-only quickcheck: https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-quickcheck
- Read-only assurance console: https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-console

These diagnostics are not a production security certification.

## Immediate commissioning gate

In Supabase Dashboard → Authentication → URL Configuration, set the Site URL to:

`https://exodus-holdings-operating-system.onrender.com`

Add this exact Additional Redirect URL:

`https://exodus-holdings-operating-system.onrender.com/`

Then use the live Founder Gateway to request a one-time link, complete TOTP enrollment, verify an AAL2 session, and run the protected rollback-only acceptance suite. The Auth redirect allow-list is not exposed through the connected Supabase management tools; do not assume it has been configured.

## Required before operational activation

1. Reconcile and commit the exact live database migration source and all Edge Function source.
2. Complete the exact Supabase Auth redirect configuration and a real founder TOTP/AAL2 session.
3. Run the authenticated rollback-only acceptance suite.
4. Test two-user tenant isolation through real Auth-issued sessions.
5. Build the full role-aware Chief of Staff dashboard and agent/task workflows.
6. Verify cost enforcement, idempotency, watchdog recovery, backup/restore, audit verification and independent security review.
7. Obtain explicit founder release authorization.

Do not mark a gate PASS based on code presence alone. Each PASS requires dated, reviewable execution evidence.

# EHOS commissioning evidence — 5 December 2026

## Hosting
- Render static site: `srv-dca1hkgjo6nc739tgak0`.
- Live URL: https://exodus-holdings-operating-system.onrender.com
- Private GitHub repository; branch `main`; publish directory `web`; automatic deploy on commit.
- Latest observed Render build and deploy events both reported `succeeded`.
- Independent live scrape returned HTTP 200, `text/html; charset=utf-8`, title `EHOS · Founder Gateway`, and expected commissioning controls.
- No paid web service or database was created. Monitor free workspace bandwidth and build allowances.

## Supabase identity and authentication
- Project: `hcbavldplxzeetmvtymh`; status `ACTIVE_HEALTHY`.
- Founder Auth identity `khumzi101@gmail.com` is email-confirmed.
- Active membership exists for company slug `exodus`, role `founder`.
- Public Auth settings previously showed passwordless email provider enabled.
- A passwordless request using `redirect_to=https://exodus-holdings-operating-system.onrender.com/` returned HTTP 200 from Supabase Auth. This demonstrates that the redirect was accepted by the Auth endpoint; it does not prove mailbox delivery or successful sign-in.
- A sign-in email request was accepted for the existing founder identity. User must open the newest message and complete the one-time sign-in.
- TOTP factor query returned no factors for the founder at the latest verification. TOTP enrollment and AAL2 session are still outstanding.
- Protected acceptance function requires JWT verification.

## Database and safety
- 31/31 EHOS tables report RLS enabled and FORCE RLS enabled.
- Supabase critical security issues query returned no findings; this is not an independent penetration test.
- Prior rollback-only acceptance harness: 11 assertions passed with test writes rolled back. This was not a real founder-session test.
- Global pause, integration pause and AI execution-off controls remain in force per commissioning configuration.
- R0 incremental operating budget remains mandatory.

## Outstanding configuration and tests
1. Founder opens the newest passwordless sign-in email and completes sign-in.
2. Enrol TOTP using the live Founder Gateway; verify a current code and confirm AAL2.
3. Run the protected rollback-only acceptance suite with the genuine founder session.
4. Test tenant isolation with two real Auth identities.
5. Reconcile exact live migration and Edge Function source into Git.
6. Complete the role-aware Chief of Staff dashboard, agent/task runtime, R0 quota controls, watchdog, restore drill, audit verification and independent security review.

## Interpretation
The initial Render deployment and production redirect acceptance are verified. The founder's real authenticated AAL2 session and full EHOS operational readiness are not yet established. Autonomous execution remains disabled.

# EHOS commissioning evidence — 5 December 2026

## Hosting
- Render static site created in the connected workspace.
- Service: `srv-dca1hkgjo6nc739tgak0`.
- Deployment: `dep-dca1hkojo6nc739tgbdg`.
- Render event stream reported both `build_ended: succeeded` and `deploy_ended: succeeded`.
- Live URL: https://exodus-holdings-operating-system.onrender.com
- Independent live fetch returned HTTP 200 and `text/html; charset=utf-8`.
- Expected page title and Founder Gateway sections were present.
- No paid web service or database was created. Render's official documentation says static sites are free to deploy; bandwidth and build minutes still count against workspace allowances.

## Git
- Private repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`.
- Render service points to branch `main` and publishes `web`.
- Automatic deploy on commit is enabled.

## Supabase
- Project status: `ACTIVE_HEALTHY`.
- 31/31 EHOS tables reported RLS enabled and FORCE RLS enabled.
- Founder Auth user exists; email is confirmed.
- Active membership exists for company slug `exodus`, role `founder`.
- Auth factor query returned no TOTP factors for the founder at verification time.
- Passwordless email provider is enabled in public Auth settings.
- Protected acceptance function has JWT verification enabled.
- Global pause, integration pause and AI execution-off controls remain in force per the commissioning configuration.

## Outstanding configuration and tests
- Supabase Site URL and exact allowed redirect URL have not been verified. The connected Supabase management tool set does not expose this Auth URL Configuration setting.
- Founder must complete TOTP enrollment and AAL2 verification through the deployed gateway.
- The protected acceptance suite has not yet been run with a genuine founder AAL2 session.
- No two-user tenant-isolation test has been run with real sessions.
- The full Chief of Staff dashboard and agent runtime are not deployed.

## Interpretation
This evidence establishes a successful initial static deployment and a functioning backend foundation. It does not establish production readiness, complete EHOS delivery, or authorization to activate autonomous execution.

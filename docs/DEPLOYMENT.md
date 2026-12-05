# EHOS frontend deployment

## Live deployment

- URL: https://exodus-holdings-operating-system.onrender.com
- Provider: Render Static Site
- Service ID: `srv-dca1hkgjo6nc739tgak0`
- Repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`
- Branch: `main`
- Publish directory: `web`
- Build command: blank (plain HTML/CSS/JS)
- First deployment ID: `dep-dca1hkojo6nc739tgbdg`
- First deployment event: `deploy_ended / succeeded`
- Public verification: HTTP 200, `text/html; charset=utf-8`, expected Founder Gateway markup present.

Render documents static sites as free to deploy. They still consume the workspace's included outbound bandwidth and build-pipeline allowances. Monitor usage; do not enable paid services, paid add-ons or overages. See https://render.com/docs/static-sites and https://render.com/docs/free.

## Supabase Auth redirect configuration — REQUIRED

The gateway requests passwordless email sign-in with `redirect_to` set to the exact current origin and path. Supabase only permits redirects matching the project's configured allow-list. This configuration has not been independently verified through the available management interface.

In Supabase Dashboard → Authentication → URL Configuration:

1. Set Site URL to `https://exodus-holdings-operating-system.onrender.com`.
2. Add the exact Additional Redirect URL `https://exodus-holdings-operating-system.onrender.com/`.
3. Save and verify the values remain present.

Official documentation: https://supabase.com/docs/guides/auth/redirect-urls

Then:
1. Open the live gateway.
2. Request a one-time sign-in link for the configured founder identity.
3. Open the newest email and complete sign-in.
4. Enrol TOTP and verify a current code.
5. Confirm the session reports AAL2.
6. Run the protected rollback-only acceptance suite and retain the result.

Do not expose a service-role key, user JWT, TOTP secret or recovery code. Never bypass MFA.

## Application boundary

The frontend is a commissioning gateway, not the complete EHOS operating dashboard. No agent execution or money movement is available from this UI. Keep global pause, integration pause and test mode enabled and AI execution disabled.

## Rollback

Unpublish the static site or revert the deployment. Do not delete the Supabase database or disable audit protections as a rollback shortcut.

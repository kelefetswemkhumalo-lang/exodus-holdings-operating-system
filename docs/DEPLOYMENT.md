# EHOS frontend deployment

## Hosting decision

Use a free static-site host that supports a private GitHub repository and is suitable for a commercial internal application. The Supabase project remains the backend.

**GitHub Pages is not selected.** GitHub's current terms say Pages is not intended or permitted as free hosting for an online business, commercial software-as-a-service, or sites handling sensitive transactions. The repository is private and must remain private. Do not make it public merely to obtain free Pages hosting.

A Render Static Site is the current candidate. It must be confirmed as a genuinely free static-site service before deployment. Do not create a paid web service, database, add-on, or automatic billing.

## Static-site settings

- Repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`
- Branch: `main`
- Root directory: `web`
- Build command: leave blank
- Publish directory: `.`
- Entry point: `index.html`

No build step or package installation is required for the current static gateway.

## Supabase Auth redirect

After the host assigns the final HTTPS site URL:

1. Add that exact URL (and any required wildcard path) to Supabase Auth's allowed redirect URLs.
2. Set the site URL to the canonical production URL if appropriate.
3. Confirm the one-time email link redirects to the deployed site.
4. Test sign-in, session refresh, sign-out, TOTP enrollment and AAL2 elevation.
5. Do not expose any service-role key or TOTP material.

The application uses the Supabase publishable key. RLS and database privileges remain the authorization boundary.

## Do not activate

The frontend is a commissioning gateway, not the complete EHOS operating dashboard. Keep global pause, integration pause, AI execution OFF and test mode ON. No agent execution or money movement is available from this UI.

## Rollback

Unpublish the static site or revert the deployment. Do not delete the Supabase database or disable audit protections as a rollback shortcut.

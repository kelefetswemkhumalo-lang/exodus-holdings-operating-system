# EHOS command dashboard — first read-only release

## Purpose

The Founder Gateway now includes an authenticated, read-only Chief of Staff command view. It reads the live Supabase records permitted by the current founder session and the database's row-level security policies.

## Sections

- **Overview:** permitted entity count, configured role count, visible tasks, approvals, open exceptions, release-gate state, agent-run history, recent audit activity and execution posture.
- **Portfolio:** company records returned by RLS. A company not returned is not assumed to be nonexistent; it may be outside the session's permitted scope.
- **Workforce:** the 14 seeded specialist role definitions and any visible execution history. Definitions are not represented as active autonomous workers.
- **Governance:** the database release-gate register, feature flags and live system-control values.
- **Operations:** visible tasks, approval requests and exceptions.

## Data and security contract

- The page uses the pinned Supabase JavaScript SDK and the authenticated browser session.
- All dashboard data access is via `SELECT` queries.
- No direct table writes are exposed in this dashboard.
- RLS remains the database authorization boundary; the browser does not infer tenant access.
- Query failures are shown as unavailable rather than converted into false zero counts.
- Queue counts are limited to the latest 100 rows per queue; the audit preview is limited to the latest 10 events. These are display counts, not accounting totals or complete archives.
- The dashboard does not initiate payments, send customer messages, make credit decisions, alter approvals, change system controls or execute AI.

## Current operating posture

- Global pause: ON
- Integration pause: ON
- AI execution: OFF
- Governance MFA: required
- Test mode: ON
- Incremental operating budget: R0

## Verification

Run the no-dependency static check from the repository root with Node.js 22 or later:

```sh
node scripts/verify-static.mjs
```

The script checks HTML structure, unique element IDs, static DOM references, JavaScript syntax, pinned SDK configuration, founder/AAL2 gating, TOTP pending-factor recovery, dashboard data sources, read-only dashboard query methods, absence of service-role keys, and visible fail-closed controls.

It does not replace browser integration tests, authenticated RLS tests, database acceptance tests, accessibility tests or an independent application-security review.

## Known limitations

- Only data visible to the current founder session is shown.
- The overview uses bounded recent-row queries; use dedicated reports or paginated export workflows before relying on group-wide totals.
- The dashboard is an initial command/oversight interface, not the complete EHOS task-execution or autonomous workforce platform.
- Database release-gate rows remain governed records. This UI does not mark them PASS or WAIVED.


## Formal release-gate register semantics

The Governance view reads `ehos_release_gates` from the database. It displays the actual persisted state and does not infer PASS from the GitHub evidence register. At the 5 December 2026 review, the database contained 10 release-gate rows, all `PENDING`.

GitHub's engineering assurance report records supporting commissioning evidence, but the two registers are intentionally separate until a governed database verification path records a named verifier, timestamp and evidence reference. The UI must never silently mark a database gate PASS.

The Governance view also displays the current Supabase advisor warning that leaked-password protection is disabled. This is a platform Auth configuration warning, not a magic-link failure. Enable it before password-based sign-in is introduced.

The Supabase Data API schema boundary was checked on 5 December 2026: a request with `Content-Profile: private` returned PostgREST `PGRST106` and stated that only `public` and `graphql_public` are exposed. This is direct negative evidence that the internal `private` schema is not exposed through the Data API.

## Portfolio register exception

The current production entity register returns four records: Exodus Holdings (group parent), AION (operating venture), PHUNGA (operating venture) and Future Ventures (template). **AURA is not present in the current EHOS company register.** The Portfolio view flags this as an exception and warns against routing AURA operations or records through another entity. No AURA company row is created automatically; its workspace should be provisioned only after the founder confirms its legal/operating classification, ownership and control model.


## RPC authority model (observed server definitions)

The dashboard is read-only. In the current database, AAL2 is enforced for task creation when the governance MFA control is enabled, founder submission, evidence verification, founder approval decisions, compliance review resolution, and task cancellation/blocking transitions. Evidence submission and task dependency preparation are authenticated company-role operations but are not approval/verification decisions. The dependency table has composite company-scoped foreign keys for both task references and the RPC uses a company-scoped advisory transaction lock plus recursive cycle detection.

## Portfolio exception

AURA is absent from the current company register. The dashboard flags this explicitly; it does not silently place AURA under AION, PHUNGA or another entity. Provision only after legal/operating classification and ownership/control are confirmed.


## Scheduled operations status

The live database does not have `pg_cron` or `pg_net` installed. Relations `cron.job` and `cron.job_run_details` are absent. The project has no scheduled watchdog job, stale-run recovery schedule or periodic alert job commissioned. This must remain explicitly BLOCKED until a no-cost, platform-supported scheduling design is proven and operationally tested. No extension or schedule was installed during this review.


## Tenant-isolation assurance

On 6 December 2026, the founder-authorised two-identity probe passed against the AION and PHUNGA company, membership, exception, founder-only release-gate and shared-agent registry Data API surfaces. It used two temporary Supabase Auth-issued JWTs. Cleanup was verified and the audit count remained unchanged. The probe endpoint and UI control were retired afterward; the dashboard now presents a non-interactive verification record.

This is evidence for the tested SELECT/RLS surfaces only. It does not prove every company-scoped table, RPC or write workflow.

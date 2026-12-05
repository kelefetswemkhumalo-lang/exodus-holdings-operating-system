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

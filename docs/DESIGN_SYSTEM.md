# EHOS Product Design System v1.0.0

**Status:** Implemented on a non-production design branch; visual acceptance remains partially verified.

## Objective

Establish a calm, premium, locally served visual system for the existing EHOS Founder Gateway. The change is a stylesheet layer over the current HTML and preserves its application logic, authentication, RPC contracts, role checks, data reads, operational controls and workflow state.

The design direction uses a warm neutral workspace, deep navy structural surfaces, restrained bronze-gold accents and explicit semantic status colours. It deliberately avoids external fonts, image CDNs, JavaScript packages and remote style dependencies.

## Design tokens

The stylesheet centralises tokens for:

- Canvas, surface and soft-surface backgrounds.
- Primary and secondary text, border and focus colours.
- Navy structural surfaces and gold accent.
- Success, warning, danger and informational semantics.
- Shadows, radii, spacing and transition timing.
- A system-font stack with locally available fallbacks.

The accent and semantic text/background pairs were checked against WCAG contrast calculations during implementation. Automated contrast calculations are not a substitute for testing every final rendered component, state and browser.

## Application shell

The existing Founder Gateway remains the application entry point. The command workspace becomes a two-column desktop shell with a dark structural header and navigation rail, a contextual notice region and the existing five content views. On compact screens the shell becomes a single-column flow with horizontally scrollable section navigation.

Existing dashboard panels, status chips, forms, tables, task/evidence/approval rows and empty-state elements inherit a consistent surface, typography, border and spacing treatment. No static dashboard data or mock operational metrics are introduced.

## Responsive behaviour

The stylesheet contains explicit layout rules for:

- Compact phones at and below 420 CSS pixels.
- Tablet and narrow-desktop layouts up to 760 CSS pixels.
- Larger workspaces from 900 CSS pixels.
- The requested 360, 390, 768, 1024 and 1440 CSS-pixel preview widths.

In an isolated browser fixture using the application shell structure and design stylesheet, those five widths produced no document-level horizontal overflow. Primary buttons retained a 44 CSS-pixel minimum height. This was a local fixture, not an authenticated browser test against the live Render site.

## Accessibility design provisions

The stylesheet includes visible keyboard focus, minimum-height primary buttons, readable semantic status colours, explicit disabled-control styling and reduced-motion overrides. Responsive tables are placed in a horizontally scrollable container on compact layouts.

The implementation does not claim WCAG 2.2 AA conformance. The following remain required before visual acceptance:

1. Keyboard-only verification across sign-in, MFA, every section, forms, dialogues and task/evidence/approval actions.
2. Screen-reader verification of headings, labels, live status updates, errors and navigation.
3. Component-level contrast checks for default, hover, focus, disabled, warning and error states.
4. Testing with browser zoom, text scaling and reduced-motion settings.
5. Actual application screenshots and DOM inspection at 360, 390, 768, 1024 and 1440 CSS pixels, using authenticated founder AAL2 only in an approved test session.
6. Regression testing of existing controls and workflows.

## Source verification

Run from the repository root:

```sh
node scripts/verify-design-system.mjs
```

The verifier checks source wiring, required tokens, responsive breakpoints, focus/reduced-motion rules, local-only asset policy and preservation of selected existing application element IDs. It is a static contract check. It does not execute the application, establish browser compatibility, test authentication, establish contrast of every rendered state or certify accessibility.

## Release boundary

The stylesheet and its link are review-only on this branch. Render publishes the `web/` directory from `main` and auto-deploys commits to that branch. Do not merge this work or deploy it without explicit founder approval and the normal release process. No production database, Auth setting, permission, execution control, or deployment has been changed by this design layer.

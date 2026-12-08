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

A subsequent contrast regression audit found secondary metadata, placeholder text and disabled-control text below the 4.5:1 normal-text threshold, and default form-control borders below the 3:1 non-text threshold. The design tokens and component styles were corrected: secondary text — #657184; placeholders — #657285; disabled input text — #5f697a; disabled button text — #515c6b; and default control boundaries — #8793a3. The static verifier now calculates 19 explicit foreground/background pairs and checks that normal text reaches at least 4.5:1, with the default control boundary at least 3:1. Current calculated examples include secondary metadata at 4.69:1 on the soft surface, placeholders at 4.88:1 on white, and the default control boundary at 3.12:1 on white. These selected calculations are a regression guard, not a substitute for testing every final rendered component, state and browser.

## Application shell

The existing Founder Gateway remains the application entry point. The command workspace becomes a two-column desktop shell with a dark structural header and navigation rail, a contextual notice region and the existing five content views. On compact screens the shell becomes a single-column flow with horizontally scrollable section navigation. The Overview page now places live portfolio and queue metrics first, followed by execution posture, visible entity records and latest audit activity; the Chief of Staff instruction composer follows those decision-support regions rather than dominating the first screen. At compact widths the same semantic order becomes a single-column sequence.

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

The implementation does not claim WCAG 2.2 AA conformance. The static contrast checks are intentionally limited to selected authored foreground/background combinations; they do not inspect computed browser styles, images, overlays, text embedded in SVG, every semantic state or all interactive components. The following remain required before visual acceptance:

1. Keyboard-only verification across sign-in, MFA, every section, forms, dialogues and task/evidence/approval actions.
2. Screen-reader verification of headings, labels, live status updates, errors and navigation.
3. Component-level contrast checks for default, hover, focus, disabled, warning and error states.
4. Testing with browser zoom, text scaling and reduced-motion settings.
5. Actual application screenshots and DOM inspection at 360, 390, 768, 1024 and 1440 CSS pixels, using authenticated founder AAL2 only in an approved test session.
6. Regression testing of existing controls and workflows.

## Live production public-entry smoke test — 7 December 2026

A read-only browser session loaded the deployed Render page at `https://exodus-holdings-operating-system.onrender.com/` and measured the publicly accessible sign-in view at the required viewport widths. No credentials were entered, no controls were clicked and no state-changing request was made.

| CSS viewport | Document scroll width | Visible primary button | Email input |
|---:|---:|---:|---:|
| 360 × 900 | 345 px | 275 × 45 px | 275 × 46 px |
| 390 × 900 | 375 px | 305 × 45 px | 305 × 46 px |
| 768 × 900 | 768 px | 690 × 45 px | 690 × 46 px |
| 1024 × 900 | 1024 px | 690 × 45 px | 690 × 46 px |
| 1440 × 900 | 1440 px | 690 × 45 px | 690 × 46 px |

At each width the document's scroll width did not exceed the browser viewport. The public-entry primary control and email field retained at least a 44 px height.

**Boundary:** this observation covers the current deployed, unauthenticated sign-in page only. It does not validate the proposed PR #8 stylesheet, the founder-authenticated dashboard, authenticated controls, the responsive operational workboard, or screen-reader and keyboard workflows. The production page has not been changed by this test.

## Source verification

Run from the repository root:

```sh
node scripts/verify-design-system.mjs
```

The verifier checks source wiring, required tokens, responsive breakpoints, focus/reduced-motion rules, local-only asset policy and preservation of selected existing application element IDs. It is a static contract check. It does not execute the application, establish browser compatibility, test authentication, establish contrast of every rendered state or certify accessibility.

## Release boundary

The stylesheet and its link are review-only on this branch. Render publishes the `web/` directory from `main` and auto-deploys commits to that branch. Do not merge this work or deploy it without explicit founder approval and the normal release process. No production database, Auth setting, permission, execution control, or deployment has been changed by this design layer.

## Normative accessibility reference

The implementation is designed against the W3C Recommendation **Web Content Accessibility Guidelines (WCAG) 2.2**. Relevant testable requirements include:

- **1.4.3 Contrast (Minimum), Level AA:** normal text requires at least 4.5:1 contrast; large text requires at least 3:1.
- **1.4.4 Resize Text, Level AA:** content must remain functional when text is resized to 200 percent.
- **2.4.7 Focus Visible, Level AA** and **2.4.11 Focus Not Obscured (Minimum), Level AA:** keyboard focus must be visible and not entirely hidden by author-created content.
- **2.5.8 Target Size (Minimum), Level AA:** pointer targets are generally at least 24 × 24 CSS pixels, subject to the criterion's defined exceptions.
- **2.5.5 Target Size (Enhanced), Level AAA:** 44 × 44 CSS pixels, subject to its exceptions.

The 44 CSS-pixel minimum button height in this stylesheet is an EHOS interaction-quality convention; it does not establish that every pointer target is 44 × 44, nor does it prove conformance with 2.5.8. The contrast figures recorded above cover selected design-token pairs only. Actual contrast, focus visibility, focus obstruction, text resizing, reflow and target-size behaviour must be assessed on the complete rendered application and all relevant component states.

## References

World Wide Web Consortium (W3C) (2023) *Web Content Accessibility Guidelines (WCAG) 2.2*. W3C Recommendation, 5 October. Available at: https://www.w3.org/TR/2023/REC-WCAG22-20231005/ (Accessed: 7 December 2026).

## Continuation source verification — 8 December 2026

The design verifier now includes a focused dashboard-navigation regression contract. It requires all five operational views to remain present in the established order, Overview to be the only initially visible view, all five navigation controls to remain wired, and the existing view-switch handler and important hidden-state rule to remain intact. This specifically protects the existing `.dash-view.hidden { display: none !important; }` behaviour against the new shell rule that gives direct dashboard views a default `display: block`.

A fresh read-only source comparison fetched the PR branch and `main` independently. After removing the one same-origin design stylesheet link and its inserted line break, the branch `web/index.html` matched `main` byte-for-byte. Every JavaScript block also matched exactly. The PR branch CSS was rechecked for balanced rules/strings/comments, no remote assets, responsive breakpoints, focus and reduced-motion provisions, 16 required tokens, dashboard ordering, 19 selected text contrast pairs and the default control boundary.

An independent source-level harness executed 20 assertions against the exact GitHub-returned HTML, CSS and verifier content: **20 passed, 0 failed**. The lowest selected text contrast was 4.69:1; the default control boundary was 3.12:1. These figures concern only the selected authored pairs.

**Verification boundary:** this harness ran in the available JavaScript tool runtime; it did not run `node scripts/verify-design-system.mjs` natively from a clean checkout. It is not a browser rendering test, authenticated dashboard test, visual screenshot inspection, keyboard test, screen-reader test or WCAG conformance assessment. The PR remains unmerged and undeployed. No application JavaScript, authentication, RPC, role, database, execution-control or production setting was changed.

### Form semantics and verifier correction — 8 December 2026

A further independent markup audit evaluated the actual pre-script Founder Gateway markup. It found 24 statically authored form controls and 24 label blocks. All 24 controls are associated with either an explicit `for` label or a wrapping label; there are no orphaned explicit label targets or duplicate static IDs. The three confirmation checkboxes use wrapping labels, which is a valid programmatic association and is intentionally recognised by the verifier.

The verifier now checks these conditions from the static markup and fails when it finds an unlabelled control, an explicit label target without a corresponding form control, or duplicate static IDs. A source review caught over-escaped regular-expression literals in the first implementation; these were corrected before recording this assurance result.

The consolidated source-level harness was then rerun against newly fetched PR branch files: **24 assertions passed, 0 failed**. This includes the form-label and unique-ID checks, dashboard view state and navigation, source parity with `main`, responsive CSS contracts, selected contrast ratios and local asset restrictions.

This remains source-level verification only. No native clean-checkout Node execution, browser-rendered authenticated application, keyboard-only test, screen-reader test or complete WCAG 2.2 AA assessment has been performed.

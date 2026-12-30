# EHOS-MISUM v3.0 — Existing UI Coverage & Open PR Dependency Matrix

**Document ID:** EHOS-MISUM-BASELINE-MATRIX-001  
**Version:** 1.0.0  
**Assessment date:** 30 December 2026  
**Baseline inspected:** `main` at `b228c7a3f9916f882b82ddc7430bc926177d4665`  
**Frontend source:** `web/index.html` (2,424 lines; blob `ff96e11b34e7ba0392aee6bf0a12fdad9268fa70`)  
**Repository tree:** 89 entries; 53 SQL migration files on `main`  
**Status:** STATIC SOURCE REVIEW ONLY — hosted state and browser acceptance not re-verified

---

## 1. Scope and evidence boundary

This matrix is based on the canonical `main` source tree and the open PR metadata/files inspected on 30 December 2026. It is not a live Render or Supabase verification, not a browser interaction test, and not a claim that current production exactly matches Git.

The current frontend is a single static HTML application served from the `web` publish directory. The inspected source exposes five dashboard views: Overview, Portfolio, Workforce, Governance and Operations. The source contains governed database RPC calls for task, evidence, approval, Chief of Staff plan and human-operated manual-execution workflows. It does not establish a scheduled autonomous agent runtime.

The 16 target environments remain distinct from the 15 functional departments and specialist roles. A target environment may be partially represented across an existing view; that does not make it a complete environment.

## 2. Sixteen-environment coverage against existing source

| # | Target environment | Existing source evidence on main | Status | Gap / next proof |
|---:|---|---|---|---|
| 1 | Institutional Overview | `dash-overview`; configured-role statistic; company preview; audit preview; Chief of Staff command intake | PARTIAL | No evidenced consolidated financial position, unrestricted liquidity, contribution margins, obligations, enterprise risk or complete provenance/freshness model |
| 2 | THANOS Command | Overview command intake; Chief of Staff plan acceptance; specialist task graph; founder review; manual execution and history | PARTIAL | Human-bridged workflow only; no persistent model-independent THANOS runtime, autonomous scheduler, durable heartbeat or independent assurance service |
| 3 | Capital and Treasury | Governance text and controls explicitly keep finance mutations OFF; no evidenced treasury ledger/workspace | NOT PRESENT | Four capital pools, authoritative ledger, cash-flow, reconciliation, approved limits, payment verification and maker-checker |
| 4 | Portfolio and Ventures | `dash-portfolio`; company/entity register and venture assignments | PARTIAL | AION/AURA/PHUNGA have no demonstrated complete entity-scoped financial/operating control suites or intercompany accounting |
| 5 | Commercial Command | No dedicated commercial view or demonstrated CRM/pricing/tender/contract workflow | NOT PRESENT | Market/customer/supplier intelligence, sales pipeline, procurement intelligence, product economics and margin analysis |
| 6 | Operations and Supply Chain | `dash-operations`; governed operational task queue and manual task actions | PARTIAL | No demonstrated procurement, inventory, warehousing, delivery, returns, quality, maintenance or SLA control system |
| 7 | Workforce and EIES | `dash-workforce`; configured role definitions, company-role assignments and manual run controls | PARTIAL | Role configuration is not competency proof; no EIES E0–E6 assessment, qualification/capability passport or production simulation register |
| 8 | Projects and Execution | Task lifecycle, dependency edges, approvals, evidence, idempotent intake and Chief of Staff plan orchestration | PARTIAL | No demonstrated complete programme/project/milestone/budget/lessons system; business task data currently documented as empty |
| 9 | Intelligence Lab | No dedicated research workspace or source-verification workflow evidenced in the inspected frontend | NOT PRESENT | Research provenance, source dates, jurisdiction, confidence, assumptions, forecasts and model evaluation |
| 10 | Governance and Secretariat | `dash-governance`; release gates, approvals, company membership controls, manual-lane controls | PARTIAL | No complete corporate records, ownership, resolutions, conflicts, meeting register or effective-dated delegation register |
| 11 | Risk and Independent Assurance | Audit preview, exception/release-gate records, founder review and evidence review paths | PARTIAL | No enterprise risk register or separate independent-assurance workflow; founder acceptance is not independent second-person verification |
| 12 | Security Centre | Auth/AAL2 gates, MFA, RLS-scoped reads, governed RPCs, pause/kill controls and minimal public health boundary documented | PARTIAL | No complete access-review, session-monitoring, secrets inventory, incident-response or independent security-event workspace; hosted state needs refresh |
| 13 | Legal and Compliance | Regulatory/security/legal references in documentation; no live obligation register in the frontend | NOT PRESENT | Entity-specific applicability, owner, legal review, effective dates, deadlines, evidence and review cadence |
| 14 | Continuity and Legacy | Global pause, manual-lane deactivation and expired manual-run recovery controls | PARTIAL | No Founder availability states, approved continuity mandate, essential-records/recovery-contact register or lawful succession workflow |
| 15 | Institutional Memory | Task, evidence, audit, approval and Chief of Staff plan records persist in the database | PARTIAL | These operational records are not a full model-independent institutional memory with authority, provenance, effective dates, revision and supersession |
| 16 | Integrations and Model Control | Integration pause and AI/provider flags are represented as controls; no provider gateway or integration registry demonstrated | PARTIAL | No per-integration owner/scope/credential reference/health/last-success/error/cost/data-class/recovery record; no provider-neutral model gateway |

**Interpretation:** 0 environments are evidenced as fully implemented by this source review; 12 are partial and 4 are not present as dedicated connected environments. This is a source-coverage assessment, not a production capability score. It must be refreshed against the authenticated deployed application before release decisions.

## 3. Existing frontend workflow and data boundary

**Frontend stack reconciliation:** the Founder mandate's historical React 18/Vite/TypeScript reference does not match the connected production candidate. The complete `main` tree has 89 entries, no `package.json`, Vite configuration or `tsconfig.json`; `src/` contains generated database types, while Render is a static site publishing `web/`. The evidenced application is static HTML/JavaScript plus Supabase. Treat the React/Vite reference as historical or another-project context until independently established; do not introduce a framework or rebuild.

Source inspection confirms five navigation views:

- Overview
- Portfolio
- Workforce
- Governance
- Operations

The frontend contains governed RPC invocation paths for:

- `ehos_create_task`
- `ehos_transition_task`
- `ehos_submit_for_founder`
- `ehos_add_evidence`
- `ehos_verify_evidence`
- `ehos_decide_approval`
- `ehos_accept_chief_of_staff_plan`
- `ehos_release_ready_chief_of_staff_tasks`
- `ehos_activate_manual_lane`
- `ehos_deactivate_manual_lane`
- `ehos_start_manual_execution`
- `ehos_heartbeat_manual_execution`
- `ehos_complete_manual_execution`
- `ehos_recover_expired_manual_execution`
- `ehos_founder_review_manual_result`
- `ehos_grant_company_membership`
- `ehos_revoke_company_membership`

The UI documentation describes RLS-scoped reads and no direct table DML. The source review found direct table names in only two literal `.from()` expressions (`ehos_companies`, `ehos_memberships`); the rest of the query layer uses shared/helper logic. This regex observation is not a complete database permission audit.

**Operational boundary:** the manual execution lane is a human-bridged, founder-reviewed workflow. It is not an unattended agent runtime. AI/provider execution, finance mutation, customer messaging and external integrations remain documented as OFF/paused in the historical source baseline; refresh live switches before relying on those values.

## 4. Open PR inventory and dependency/overlap matrix

All PRs below were observed open and draft on 30 December 2026. A mergeable flag is not approval, test evidence or proof that a branch is safe to merge.

| PR | Purpose | Base / branch | Material overlap or dependency | Disposition |
|---:|---|---|---|---|
| #1 | Foundation reconciliation, 15-role/15-department specialist standard, frontend and migrations | `main` → `assurance/manual-static-check-2026-12-06` | Contains five migration files also present byte-identically in #2 and #4; edits `web/index.html`, README, static verifier and generated DB types | Reconcile specialist registry and all frontend/migration overlap before selecting a single canonical change set |
| #2 | Restore five applied migration sources and commissioning evidence | `main` → `recovery/production-ledger-sync-2026-12-06` | Same five migration blobs as #1/#4; #3 is based on this branch; edits README, static verifier, deployed-state docs and `web/index.html` | Treat as source-recovery candidate; compare its ledger evidence with live migration ledger and reconcile against #4 |
| #3 | Revoke unused specialist-standard SECURITY DEFINER RPC | #2 branch → `security/retire-unused-specialist-standard-rpc-2026-12-07` | Depends on #2's recovered migration baseline; adds a separate 7 Dec migration, verifier, SQL proof and one-line UI change | Do not rebase/merge independently of #2 until ancestry and exact hosted dependency are confirmed |
| #4 | Reconcile five live migrations and extend assurance | `main` → `reconcile/live-migrations-2026-12-07` | Same five migration blobs as #1/#2; adds FSM/dependency regression SQL and updates release-gate/deployed-state evidence | Candidate reconciliation base for #6; resolve duplicate migrations and stale status docs first |
| #5 | Require governance AAL2 for evidence/dependency writes | `main` → `hardening/evidence-dependency-aal2-2026-12-07` | Adds pending migration `20261207110000` and 399-line regression; #6 contains the same migration blob in its pending archive | Security finding requires live-state confirmation; do not apply production migration as part of documentary alignment |
| #6 | Governance MFA, Chief of Staff helper EXECUTE and service-role ACL hardening | #4 branch → `hardening/restore-cos-wrapper-execute-2026-12-07` | Depends on #4; incorporates #5 pending migration byte-identically plus pending migrations `20261207113000` and `20261207120000`; includes local PostgreSQL 17 validation and web changes | Treat as a combined security candidate; reconcile exact grants, signatures, hosted catalogue, A07 and test results before any production decision |
| #8 | Founder Gateway product design system | `main` → `design/founder-gateway-product-system-main-2026-12-07` | Adds CSS/design docs/static verifier and modifies `web/index.html`; conflicts at the same frontend integration point as #1/#2/#3/#6 | Compare actual CSS and acceptance evidence with canonical Obsidian/Ivory/Champagne blueprint; preserve useful work, do not blindly merge |
| #9 | MISUM v3 mandate alignment, forensic baseline and controlled execution handoff | `main` → `misum-v3-forensic-baseline-2026-12-30` | Documentation-only; adds product blueprint, handoff, forensic baseline, repository instructions, mandate traceability, 16-environment/PR matrix and live platform reconciliation snapshot | Keep draft for independent review; no application or SQL change and no production authority |

### Confirmed migration blob overlap

The following five migration files have identical Git blob SHAs across PR #1, #2 and #4:

| Migration version | Blob SHA |
|---|---|
| `20261206162236` | `0719d25370c7f4a772cbfc045120d22fb01318eb` |
| `20261206162313` | `c121d7c0b23aa2db75e8daa10ffb7c5194a3d972` |
| `20261206174805` | `a1bef33c2dbe0bdc0942462c052dfe043ada4bc3` |
| `20261206175610` | `0caa42f9d09e02c70b414319d58e882e489a22df` |
| `20261206180707` | `3476e6dd3542316ec6b557917e5b201327ee0d8d` |

The AAL2 evidence/dependency pending migration `20261207110000` has the same blob SHA `efe763beae57d6ce4f0a67669aa30f2ff59721e5` in PR #5 and PR #6. These are verified file-level overlaps, not proof of production application.

### Branch ancestry and merge sequencing constraints

- #3 is explicitly based on #2's branch, not on current main.
- #6 is explicitly based on #4's branch and bundles the #5 pending migration.
- #1, #2 and #4 each independently start from main while carrying the same five SQL blobs. Do not merge them sequentially without a deliberate migration/README/verifier reconciliation.
- #1, #2, #3, #4 and #6 all touch `web/index.html`; #8 also changes the same frontend shell integration point.
- #5 and #6 both carry the same pending AAL2 migration. Avoid duplicate migration versions or conflicting pending-migration promotion.
- #9 is documentation-only and does not resolve the code/security PR dependency graph.

## 5. Repository facts observed on 30 December 2026

- Connected repository inspected: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`.
- **Canonical-name discrepancy:** the Founder mandate names Repository One `ehos-live`, but the connected repository's actual GitHub name is `exodus-holdings-operating-system`. Do not rename, transfer or create a replacement repository without explicit approval. First establish whether `ehos-live` is an intended future name, a Render service label, or a separate repository identity.
- Independent repositories `ehos-live-mirror` and `ehos-recovery` were not identified in the connected repository search results available for this assessment. Their non-existence is not conclusively established across every possible GitHub account/installation; treat them as **NOT VERIFIED / NOT ESTABLISHED**.
- GitHub API reports repository visibility **public**. This is a material confidentiality/governance exposure to assess; no visibility change was made.
- Default branch: `main`, HEAD `b228c7a3f9916f882b82ddc7430bc926177d4665`.
- GitHub API reports `main` branch protection **disabled**. No branch-protection change was made; the setting is a priority governance gap for Founder review.
- `main` tree contains 53 SQL migration files and 89 total tree entries.
- PR #9 is open and draft, base `main`. At the read before the final reconciliation notes, its head was `4b1cac7ba9594847184829a976fab6b4aadaf76e`, 23 commits ahead and 0 behind; 8 changed files, 1,797 additions and 0 deletions. The current head advances with each documentation commit; fetch the live PR metadata rather than treating this recorded SHA/count as current.
- PR #9 changed files at that read: `CLAUDE.md`, `README.md`, product blueprint, execution handoff, forensic baseline, Founder mandate traceability register, existing UI/PR dependency matrix and live platform reconciliation snapshot.
- Repository metadata and PR state are GitHub facts. They do not prove Render deployment source, live Supabase state or backup completeness.

## 6. Live platform reconciliation — 30 December 2026

A subsequent read-only inspection is recorded in `docs/EHOS_MISUM_V3_LIVE_PLATFORM_RECONCILIATION_2026-12-30.md`. Render confirms the static site is configured to auto-deploy commits to `main`, and the latest observed live deployment still serves `b228c7a3f9916f882b82ddc7430bc926177d4665`. Supabase management metadata reports ACTIVE_HEALTHY/PostgreSQL 17.12 and six active Edge Functions, but database migration inventory fails with PostgreSQL `28P01`; security/performance/health checks return unavailable with an inconsistent hibernation indication. The hosted database catalogue therefore remains BLOCKED / NOT VERIFIED. No database write, deploy, settings change, backup export or restore was performed.

## 7. Documentary conflicts requiring reconciliation

The inspected `main` documents contain inconsistent migration counts and backup status snapshots:
- `supabase/DEPLOYED_STATE.md` states 53 applied migrations.
- `README.md` contains a 53/53 source claim.
- `docs/DEPLOYMENT.md` contains conflicting historical references to 18/18 and 19 applied migrations.
- `docs/RELEASE_GATES.md` has an older 19/19 source archive snapshot.
- `docs/BACKUP_AND_RESTORE.md` contains 18/18 and 145,271-character historical counts, while the deployed-state document lists 53 migrations and 617,540 characters.

The repository tree confirms 53 SQL migration files on current main. It does **not** establish the live Supabase migration ledger on 30 December. PR #2/#4 describe five later migrations and 58-migration candidate archives, but these PRs are unmerged. The correct hosted count is therefore **BLOCKED / NOT RE-VERIFIED** pending authorised read-only live ledger inspection. Preserve the historical records; do not silently rewrite them.

The backup runbook says its manual logical export requires Supabase CLI/Docker and that no backup artifact or isolated restore drill had been completed. No new backup or restore was executed during this assessment. PostgreSQL export, Supabase Storage object export, Auth/config recovery and independent encrypted storage remain separate recovery requirements.

## 8. Independent PR review notes — 30 December 2026

- **PR #2:** the exact diff removes a pre-populated Founder email from the public sign-in form and adds a session refresh helper. Preserve this correction; PR #1's static verifier also asserts that the public frontend contains no hard-coded Founder email. Do not duplicate or discard the PR #2 change when reconciling frontend overlaps. A fresh source check of `main` confirms the pre-populated value is still present in the public sign-in page; a priority privacy-hardening note was posted to PR #2. Treat this as a contact-identifier exposure, not evidence of credential compromise, and isolate the one-line fix if migration reconciliation prevents safe PR #2 sequencing.
- **PR #6:** the proposed A02/A03/A04 SQL remains pending and has not been replayed in an isolated PostgreSQL 17 environment. A technical review note was posted to the PR author: its service-role default-ACL migration checks current CRUD on existing EHOS tables and checks four elevated privilege types in defaults, but does not itself assert absence of SELECT/INSERT/UPDATE/DELETE defaults for global and public-schema defaults. The future-table regression tests all eight privileges; strengthen migration preflight/postflight or narrow the guarantee. Docker is required by the committed local runner; no no-Docker execution evidence was available. No production migration is authorised.
- **PR #8:** a technical alignment note was posted to the PR author. Preserve the useful contrast, responsive and existing-shell work, but refactor the warm-neutral/navy/bronze token set to the canonical Obsidian/Ivory/Champagne palette and keep authenticated dashboard keyboard, screen-reader, component-state contrast, zoom and WCAG acceptance open. Its static checks are regression guards, not proof of WCAG conformance.
- **PR #1:** the role profiles and research-first standard are a useful human-bridged operating proposal. They do not establish EIES competency, external qualifications or autonomous workers. Its five recovered migration blobs overlap byte-identically with PRs #2 and #4; do not merge independently of that migration reconciliation. PR #1 also calls `public.ehos_get_specialist_operating_standard()`; PR #3 proposes revoking that RPC. Review notes were posted to both PRs. These two branches cannot be merged unchanged in either order without breaking the caller or reopening the API-role exposure.

These are static diff-review findings and comments, not test results or hosted verification.

## 9. Next controlled actions

1. Refresh Render service/deployment and verify exact source commit; no configuration changes.
2. Attempt authorised read-only Supabase inspection; if blocked, preserve BLOCKED status and do not mutate credentials.
3. Reconcile live migration ledger against 53 main files and candidate PR #1/#2/#4 archives; do not apply migrations.
4. Reconcile PR #1 role/department registry against actual database role/assignment records.
5. Reconcile PR #8 CSS and contrast/accessibility evidence against canonical design tokens.
6. Build the authoritative data/system-of-record register and full 16-environment route-to-data/permission map.
7. Prove the no-Docker R0 backup/export path or document exact tool/access limitation; no incomplete export may be called a backup.
8. Select one focused, reversible feature-branch improvement only after baseline and dependencies are resolved.
9. Keep production promotion HOLD until applicable security, restore, legal and acceptance gates are evidenced.

**No PR merge, production deployment, SQL migration, database write, credential change, branch-protection change, visibility change or paid dependency was performed by this source review.**

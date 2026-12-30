# EHOS-MISUM v3.0 — Live Platform Reconciliation Snapshot

**Document ID:** EHOS-MISUM-LIVE-RECON-001  
**Version:** 1.0.0  
**Inspection date:** 30 December 2026  
**Scope:** Read-only connected-platform inspection  
**Repository:** `kelefetswemkhumalo-lang/exodus-holdings-operating-system`  
**Disposition:** COMMISSIONING HOLD — NO PRODUCTION CHANGE AUTHORISED

---

## 1. Evidence boundary

This is a dated snapshot of metadata returned by connected GitHub, Render and Supabase read operations on 30 December 2026. It is not a full production security assessment, authenticated browser test, database catalogue inspection, backup, restore, or release approval. Re-run the checks before relying on this snapshot in a later session.

Statuses mean:
- **PASS:** the named metadata/read check returned the stated result.
- **BLOCKED:** the intended check could not be completed.
- **NOT EXECUTED:** no test/action was run.
- **INFO:** observation only; no control conclusion.

## 2. GitHub source repository

| Check | Observed result | Status |
|---|---|---|
| Repository identity | `kelefetswemkhumalo-lang/exodus-holdings-operating-system` | PASS — identity read |
| Visibility | Public | INFO — confidentiality exposure requires Founder decision |
| Default branch | `main` | PASS — metadata read |
| Main HEAD | `b228c7a3f9916f882b82ddc7430bc926177d4665` | PASS — ref read |
| Main branch protection | Disabled | FINDING — setting observed; no change made |
| Open PR #9 | Draft, open, base `main`, branch `misum-v3-forensic-baseline-2026-12-30` | PASS — metadata read |
| PR #9 head at inspection | `eceae82fd3fe61c36053336b2cbc29e07c7b328c` | PASS — metadata read |
| PR #9 comparison | 18 commits ahead, 0 behind; 7 files; 1,619 additions, 0 deletions | PASS — compare metadata |
| PR #9 scope | Documentation only: repository instructions, README, product blueprint, handoff, forensic baseline, UI/PR matrix and Founder mandate traceability register | PASS — changed-file list |

The connected repository name differs from the Founder mandate's proposed canonical label `ehos-live`. Do not rename or create a replacement repository without explicit Founder approval. Establish whether `ehos-live` is a desired future name, a Render service label or a separate repository. A connected-account repository listing filtered to the authenticated owner returned only `exodus-holdings-operating-system`; it did not return a repository named `ehos-live`, `ehos-live-mirror` or `ehos-recovery`. This is scoped to the connected account's visible repositories and does not prove that no similarly named repository exists elsewhere.

The independent `ehos-live-mirror` and `ehos-recovery` repositories were not established by this inspection. Their absence across all possible accounts/installations is **NOT VERIFIED**.

## 3. Render production service

| Check | Observed result | Status |
|---|---|---|
| Service | `exodus-holdings-operating-system` | PASS — metadata read |
| Service ID | `srv-dca1hkgjo6nc739tgak0` | INFO |
| Service type | Static site | PASS |
| Repository | Same GitHub repository above | PASS |
| Deployment branch | `main` | PASS |
| Auto-deploy | Enabled on commit | FINDING — any main-branch commit may initiate production deployment |
| Publish directory | `web` | PASS |
| Service suspended | No; reported not suspended | PASS — service metadata only |
| Public URL | `https://exodus-holdings-operating-system.onrender.com` | INFO |
| Latest observed live deploy | `dep-dcaoib3tqb8s738abg70` | PASS — deploy list |
| Deployed source commit | `b228c7a3f9916f882b82ddc7430bc926177d4665` | PASS — deploy metadata |

No Render service setting was changed. No deploy was triggered. PR-branch commits do not target the configured `main` deployment branch.

## 4. Supabase project and Edge Functions

| Check | Observed result | Status |
|---|---|---|
| Project | `Exodus Projects` / `hcbavldplxzeetmvtymh` | PASS — management metadata |
| Project status | `ACTIVE_HEALTHY` | PASS — management metadata only |
| PostgreSQL | 17.12.0.002 / engine 17 | PASS — management metadata |
| Edge Function inventory | Six functions returned | PASS — function metadata read |
| Database migration inventory | Failed: PostgreSQL `28P01`, password authentication failed for user `postgres` | BLOCKED |
| Security/performance/health checks | Returned unavailable, with a hibernation indication inconsistent with project management status | BLOCKED / INCONSISTENT |

### Edge Function inventory

| Function | Version | Status | JWT verification |
|---|---:|---|---|
| `ehos-app` | 4 | ACTIVE | true |
| `ehos-acceptance-tests` | 2 | ACTIVE | true |
| `ehos-founder-invite-once` | 2 | ACTIVE | true |
| `ehos-tenant-isolation-tests` | 8 | ACTIVE | true |
| `ehos-quickcheck` | 4 | ACTIVE | false |
| `ehos-console` | 6 | ACTIVE | false |

Function status/version metadata does not prove that a function's current code is secure, that its downstream database calls succeed, or that its intended behaviour passes acceptance. The two functions with `verify_jwt=false` require route-level and handler-level review; this observation alone does not establish a vulnerability because public health/console wrappers may intentionally expose a restricted surface.

**Database inspection is BLOCKED.** Do not infer the current migration ledger, schema, RLS/FORCE RLS, policies, grants, routine definitions, SECURITY DEFINER search paths, audit privileges or A02/A03/A04/A07 closure from project metadata or Edge Function inventory. Do not mutate credentials to bypass the blocker.

## 5. Pull-request reconciliation snapshot

All listed PRs were returned as open and draft at inspection:

| PR | Purpose | Base | Head branch | Head commit |
|---:|---|---|---|---|
| #1 | Foundation and specialist operating standard | `main` | `assurance/manual-static-check-2026-12-06` | `879f51fd0b6fbe563e34b419541018df8eee2770` |
| #2 | Applied migration source recovery | `main` | `recovery/production-ledger-sync-2026-12-06` | `44bb9f94b3ff462f82f7f9623204493d704cb246` |
| #3 | Retire unused specialist-standard RPC | PR #2 branch | `security/retire-unused-specialist-standard-rpc-2026-12-07` | Refresh exact head before use |
| #4 | Reconcile five migrations and assurance | `main` | `reconcile/live-migrations-2026-12-07` | `2ed492c7fcdf0c467e6fbd4415184b6db536d01f` |
| #5 | Governance AAL2 evidence/dependency writes | `main` | `hardening/evidence-dependency-aal2-2026-12-07` | `ffa31db5e46bae361ec042e89828dd5418ff8d2d` |
| #6 | MFA, Chief of Staff permissions and service-role ACLs | PR #4 branch | `hardening/restore-cos-wrapper-execute-2026-12-07` | `0904048c4d992deda870c4cba91e3ef8494346e5` |
| #8 | Founder Gateway design system | `main` | `design/founder-gateway-product-system-main-2026-12-07` | `37036fa0414aefbb4344307a7d615ce63b7a0b2a` |
| #9 | MISUM v3 institutional documentation | `main` | `misum-v3-forensic-baseline-2026-12-30` | `eceae82fd3fe61c36053336b2cbc29e07c7b328c` |

The PR #9 head shown above is the inspected head before this snapshot commit; refresh it after the current documentation commit. PR #3's exact head SHA was not included in this compact snapshot and must be fetched before branch operations.

PR #1 and #8 are material frontend/workforce integration candidates. PR #8's stylesheet uses a warm-neutral/navy/bronze palette and includes useful contrast/responsive work, but its tokens do not yet match the Founder-approved canonical Obsidian/Ivory/Champagne palette. Its own documentation states that authenticated dashboard keyboard, screen-reader, component-state contrast and WCAG acceptance remain outstanding. PR #1's specialist registry is a proposal and configured role definitions are not competency proof. Do not merge either branch blindly.

## 6. Backup and disaster recovery

| Capability | Status |
|---|---|
| Canonical Git history preserved in GitHub | PARTIAL — source repository accessible |
| Full Git bundle created and verified in this inspection | NOT EXECUTED |
| Independent source mirror | NOT VERIFIED |
| Recovery engineering repository | NOT VERIFIED |
| PostgreSQL logical export | NOT EXECUTED; database migration inspection blocked |
| Supabase Storage object export | NOT EXECUTED |
| Encrypted off-platform backup set | NOT VERIFIED |
| Checksums/retention manifest for a complete backup set | NOT EXECUTED |
| Isolated database restore | NOT EXECUTED |
| Isolated Storage restore | NOT EXECUTED |
| Recovery time/point objectives | NOT ESTABLISHED by business-impact assessment |

A GitHub PR and branch are source-history preservation, not a database or Storage backup. Disaster recovery remains unproven.

## 7. Actions deliberately not taken

- No source write to `main`.
- No PR merge or production deployment.
- No database DDL, migration, data mutation or credential change.
- No Render service setting or environment-variable change.
- No repository visibility, ownership, branch-protection or access-control change.
- No paid dependency, service, plan or compute introduced.
- No backup export or restore test represented as completed.

## 8. Prioritised next work

1. Resolve the Supabase read-only database authentication blocker through the authorised project owner/admin path; do not place credentials in Git, prompts or logs.
2. Reconcile live migration ledger and catalogue against main and PRs #1–#6 before any SQL decision.
3. Inspect the current code and invocation paths for `ehos-quickcheck` and `ehos-console`, then verify their intentionally public surfaces.
4. Reconcile PR #1's specialist/department model and PR #8's design-system layer with the canonical product blueprint, preserving useful tested work.
5. Prove an R0/no-Docker Git bundle and independent restore path; separately establish database and Storage exports when authorised access exists.
6. Obtain a Founder decision on public repository confidentiality and disabled main-branch protection. No settings were changed.
7. Keep production commissioning on HOLD until required security, backup/restore, rollback and acceptance gates are independently evidenced.



## 9. Public Edge Function route review — 30 December 2026

The live Edge Function source for the two functions with `verify_jwt=false` was read without changing either function:

- `ehos-quickcheck` v4 accepts only GET, HEAD and OPTIONS. It calls the public `ehos_public_health` RPC using the publishable/anon key and returns a minimal status, system/check label and latency. Its error responses are generic. It does not return entity/user counts, audit-chain details, internal diagnostics or operating-control values.
- `ehos-console` v6 serves a static public health page only. It accepts GET, HEAD and OPTIONS, has a restrictive Content Security Policy and frame-denial headers, and the page calls only the minimal quickcheck endpoint. No operational controls or authenticated data actions were found in the inspected source.

**Assessment:** the JWT-disabled setting is consistent with the inspected read-only public health purpose; it is not, by itself, evidence of a vulnerability. This is a source-level review of the deployed function versions, not a live HTTP penetration test or proof that the downstream database RPC is correctly restricted. The public health RPC and actual response should still be rechecked after database access is restored.

## 10. Subsequent review activity on 30 December 2026

A subsequent GitHub read after the matrix review update observed PR #9 still open and draft, base `main`, with head `8d452099224fed482062840744eb2a6b0ff00700`, 24 commits ahead and 0 behind, 8 changed files, 1,806 additions and 0 deletions. The comparison reported mergeable=false at that read. This snapshot correction itself advances the documentation branch; fetch the live PR ref and mergeability again before any decision.

Independent technical comments were posted to:
- PR #6: request stronger default-ACL preflight/postflight assertions for all eight table privileges and document the Docker-dependent test-path limitation.
- PR #8: require alignment with canonical Exodus palette tokens and retain authenticated accessibility acceptance as outstanding.

The connected GitHub identity is the PR author, so a formal GitHub review action requesting changes was rejected by GitHub; the findings were therefore recorded as ordinary PR conversation comments. No source branch, PR state, production setting or deployment was changed by those comments.

The public health functions' inspected source is narrowly read-only; their downstream database catalogue and response remain not independently verified.


## 11. Public frontend privacy and CI status — 30 December 2026

A read-only source check of `main` `web/index.html` (blob `ff96e11b34e7ba0392aee6bf0a12fdad9268fa70`) confirms the unauthenticated sign-in form still contains a pre-populated Founder email value. The exact address is deliberately not reproduced here. This is exposure of a contact identifier, not evidence of credential compromise. PR #2 removes the pre-populated value and adds a guarded session-refresh helper; PR #1's static verifier also checks that the public frontend does not hard-code an email value. A priority privacy-hardening note was posted to PR #2. Do not merge PR #2 wholesale until its five recovered migrations are reconciled with PRs #1/#4 and the hosted migration ledger.

GitHub combined commit-status reads returned no status entries for main and the inspected PR #1, #2, #4, #6 and #8 head commits. **No CI status checks were evidenced by these reads.** This is not a test pass and does not prove Actions were never run; inspect workflow runs separately before any release decision.


## 12. Specialist-standard RPC dependency conflict — 30 December 2026

Exact-diff inspection established a direct conflict between two open proposals:
- PR #1 adds a Founder Gateway call to `public.ehos_get_specialist_operating_standard()` to load the versioned role/department playbook.
- PR #3 is based on PR #2 and proposes revoking API-role EXECUTE on that function because the current main/PR #2 application has no caller. PR #3 head at inspection: `e6a81a9c29351c53dbbd2423801ead2a65a950c5`.

The no-caller assertion is true for the main/PR #2 UI but becomes false on PR #1. Merging both branches unchanged would break the PR #1 workforce packet loader or require restoring the RPC exposure. Review notes were posted to both PRs. Reconcile the data-access design and security boundary in one integrated change/test plan before either branch is promoted.


## 13. Frontend stack discrepancy — 30 December 2026

The Founder mandate's historical reference lists React 18, Vite and TypeScript. The currently connected production repository's complete Git tree contains 89 entries and only these root entries: `README.md`, `docs/`, `scripts/`, `src/`, `supabase/` and `web/`. It contains `web/index.html` and `scripts/verify-static.mjs`, but no root `package.json`, no Vite configuration and no `tsconfig.json`. The `src/` tree currently contains generated database types rather than an evidenced React application. Render independently identifies the deployed service as a `static_site` publishing the `web` directory, with no build command.

**Disposition:** for the connected repository and Render service, the evidenced frontend is a static HTML/JavaScript Founder Gateway backed by Supabase, not a React/Vite frontend. Treat React 18/Vite/TypeScript as a historical or possibly different-project reference until another production repository is identified. Do not introduce a framework, rebuild the frontend or change the deployment model to make the old description appear true. Preserve and incrementally advance the actual static application.


## 14. Final branch and deployment verification before this snapshot update

A final read immediately before this documentation update observed:
- `main` still at `b228c7a3f9916f882b82ddc7430bc926177d4665`.
- PR #9 open, draft, unmerged, base `main`, head `0d7d01f28e60f80ed2d5ce74ab46ac026eac4114`; 34 commits ahead, 0 behind; 8 changed files; 1,854 additions; 0 deletions; GitHub reported mergeable=false.
- Latest Render deployment still `dep-dcaoib3tqb8s738abg70`, live on commit `b228c7a3f9916f882b82ddc7430bc926177d4665`.

This snapshot update itself advances the PR #9 documentation branch. Fetch the live PR ref again after the commit. No test suite was run in this review session; all code-level tests remain NOT EXECUTED unless separately evidenced by the historical, explicitly dated records.

**Conclusion:** Repository and Render deployment metadata are verified within the scope above. Supabase management metadata and Edge Function inventory are visible, but the database catalogue is blocked. The source repository is public and main is unprotected. EHOS remains under commissioning HOLD; no disaster-recovery capability is claimed as proven.

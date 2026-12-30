# EHOS-MISUM v3.0 — Forensic Baseline & Reconciliation Record

**Record ID:** EHOS-MISUM-FBR-2026-12-30  
**Version:** 1.0.0  
**Assessment date:** 30 December 2026  
**Assessment owner:** ChatGPT — independent technical review  
**Institution:** Exodus Holdings Group  
**Scope:** Connected GitHub repository, Render static-site configuration/deployment metadata, and available Supabase management/Edge Function metadata  
**Disposition:** STAGE 0 IN PROGRESS — PRODUCTION HOLD PRESERVED

> This is a point-in-time, read-only forensic record. It is not a penetration-test report, legal opinion, database certification, backup attestation, production release approval or proof that unobserved controls work. Repository and platform claims are distinguished from independently observed state.

## 1. Executive determination

The connected GitHub account exposes one EHOS repository candidate:

- Repository: `kelefetswemkhumalo-lang/exodus-holdings-operating-system`
- Repository ID: `1484674860`
- Default branch: `main`
- Observed main HEAD: `b228c7a3f9916f882b82ddc7430bc926177d4665`
- Visibility: **PUBLIC**
- Template repository: **YES**
- Forking allowed: **YES**
- Main branch protected flag: **FALSE**
- Repository licence: **NONE REPORTED**

The observed HEAD matches the historical EHOS production commit recorded in prior project context. Render independently reports the existing EHOS static site deploying from this repository's `main` branch with automatic deploy-on-commit enabled. The latest deployment returned by Render is live at the same commit.

The repository is therefore the connected canonical-source candidate and is tied to the live Render static site. It is not named `ehos-live`; no repository with that exact name was returned by the connected repository search. Repository identity must be confirmed against any other GitHub account/organisation or engineering executor before declaring the global repository inventory complete.

**No production write was performed during this assessment.** No branch merge, deployment, database migration, setting change, credential change or financial action was performed.

## 2. Evidence register

| ID | Observation | Status | Evidence boundary |
|---|---|---|---|
| FBR-01 | Connected GitHub repository and main HEAD identified | PASS | GitHub repository and commit metadata |
| FBR-02 | Render static site is configured to deploy this repository's main branch | PASS | Render service metadata |
| FBR-03 | Latest returned Render deployment is live at main HEAD | PASS | Render deployment list |
| FBR-04 | Repository is public, a template and forkable | FINDING — HIGH | GitHub repository metadata |
| FBR-05 | Main branch protection flag is false | FINDING — HIGH | Branch metadata; full ruleset/branch-protection detail not available |
| FBR-06 | Main tree contains 53 migration SQL files | PASS | Recursive Git tree at main HEAD |
| FBR-07 | Main tree has no GitHub Actions workflow directory | PASS | Recursive Git tree at main HEAD |
| FBR-08 | Seven open draft PRs exist, with overlapping migration/security/design work | FINDING — HIGH | Pull-request metadata and patch filenames |
| FBR-09 | Main frontend is a large static HTML application, not the historical React/Vite runtime described in the earlier baseline | FINDING — ARCHITECTURAL | Main tree and application source |
| FBR-10 | Public main frontend contains a pre-populated founder sign-in email field | FINDING — HIGH | Main `web/index.html`; value deliberately not reproduced here |
| FBR-11 | Backup/restore documentation contains stale migration-count statements | FINDING — HIGH | `docs/BACKUP_AND_RESTORE.md` compared with main tree and README |
| FBR-12 | Backup script and restore procedure have not been executed; no backup artifact or restore drill is evidenced | BLOCKED | Repository documentation; no independent artifact supplied |
| FBR-13 | Supabase management metadata reports project ACTIVE_HEALTHY and PostgreSQL 17.12 | INFO | Management API metadata only |
| FBR-14 | Supabase database introspection tools failed with PostgreSQL password-authentication errors; issue checks also returned an inconsistent hibernation/unavailable notice | BLOCKED | Connector responses; live database catalogue not independently queried |
| FBR-15 | Six Supabase Edge Functions were reported ACTIVE | PASS — METADATA ONLY | Supabase Edge Function inventory; not proof each handler works |
| FBR-16 | Tenant-isolation test Edge Function v8 is JWT-protected and returns an inert retired-test response | PASS — SOURCE/CONFIG | Deployed function metadata and source |
| FBR-17 | Quickcheck Edge Function v4 is public-JWT-disabled but returns only a minimal public-health result through the anon-key RPC | INFO — BOUNDED PUBLIC ENDPOINT | Deployed function metadata and source; endpoint behaviour not invoked here |
| FBR-18 | No database migrations, grants, RLS policies or production controls were changed | PASS | No write action issued |

## 3. Repository and deployment baseline

### 3.1 Main branch inventory

The recursive main tree contains 89 entries, including:

- `web/index.html` — approximately 163 KB; primary application shell and inline module.
- `src/types/database.types.ts` — generated public-schema TypeScript contract.
- `supabase/migrations/` — 53 SQL migration files.
- `supabase/functions/` — six function source directories.
- `supabase/DEPLOYED_STATE.md` — migration and deployed-state record.
- `scripts/verify-static.mjs` — no-dependency static source verifier.
- `scripts/backup-db.sh` — manual backup script.
- `docs/` — commissioning, deployment, security, release and recovery documentation.

No root `package.json`, Vite configuration, React application entry point, conventional TypeScript application source tree, lockfile or `.github/workflows/` directory appears in the inspected main tree. The deployed application should therefore be treated as a static HTML/JavaScript application until a broader repository or deployment source proves otherwise. The existence of a generated TypeScript database type file does not establish a React/Vite runtime.

### 3.2 Render

Observed service:

- Service: `exodus-holdings-operating-system`
- Type: Static site
- Source repository: this EHOS repository
- Branch: `main`
- Root directory: repository root
- Publish path: `web`
- Build command: empty
- Auto-deploy: enabled on commits
- Pull-request previews: disabled
- Latest returned live deploy: `dep-dcaoib3tqb8s738abg70`
- Latest returned live commit: `b228c7a3f9916f882b82ddc7430bc926177d4665`

The service is publicly reachable and its IP allowlist permits all IPv4 addresses. This is consistent with a public static website, but does not provide application-level confidentiality. Repository visibility and website visibility are separate controls.

### 3.3 GitHub governance

The GitHub branch metadata reports `main.protected=false`. A direct branch-protection detail request returned HTTP 403, so the complete ruleset state cannot be certified. The main branch currently has no observed mandatory review or status-check enforcement.

Seven open draft pull requests were found:

| PR | Subject | Reconciliation concern |
|---|---|---|
| #1 | Foundation reconciliation and specialist operating standard | Adds manual-only workflow, specialist standard and five recovered migrations |
| #2 | Restore applied migration sources | Adds the same five recovered migrations and updates frontend/docs |
| #3 | Retire unused specialist-standard SECURITY DEFINER RPC | Based on PR #2's recovery branch |
| #4 | Reconcile five live migrations and extend assurance | Adds the same five recovered migrations plus FSM regression and evidence updates |
| #5 | Require governance AAL2 for evidence/dependency writes | Separate pending security migration and regression |
| #6 | Governance MFA, Chief of Staff permissions and service-role ACLs | Based on PR #4; includes three proposed security migrations and local PostgreSQL 17 harness |
| #8 | Product Design System | Separate visual design branch |

PRs #1, #2 and #4 contain overlapping recovered migration filenames. PR #3 depends on PR #2's branch; PR #6 depends on PR #4's branch. PR #5 is based on main. PR #8 is a separate design branch. These are not a single linear release train. They must be reconciled by migration version, blob SHA, branch ancestry, deployment evidence and regression coverage before any merge.

PR #1 proposes a `workflow_dispatch`-only static assurance workflow. That workflow is not present on main. It is deliberately not a push/PR/schedule workflow and must not be treated as active CI until merged, reviewed and explicitly run within included free runner capacity.

## 4. Material source and documentation discrepancies

### 4.1 Migration archive

- Main Git tree: 53 migration SQL files.
- Main README and `supabase/DEPLOYED_STATE.md`: describe 53 applied migrations.
- Open recovery branches/PRs #1, #2 and #4: add five migration files and describe a 58-migration production ledger.
- Current hosted Supabase migration inventory: **NOT EXECUTED** in this assessment because database introspection failed authentication.

The 58-migration claim is therefore branch/document evidence, not a fresh live-database verification. Main is short of the five recovered migration sources carried by the competing PR branches.

### 4.2 Backup documentation

`docs/BACKUP_AND_RESTORE.md` still contains an 18/18 migration statement and historical 145,271-character total. That conflicts with the 53-file main archive and 58-file recovery branches. The same document explicitly records:

- Backup script committed but not executed.
- No backup artifact created.
- No isolated restore drill performed.
- Backup/restore release gate blocked.
- Script prerequisites include Supabase CLI and Docker.

This is not an acceptable final R0 recovery position for an Android-first, no-Docker-assumption engineering environment. A supported no-Docker export and independent storage/restore route must be proven or the backup control must remain BLOCKED.

### 4.3 Release gates and commissioning claims

Main's `docs/RELEASE_GATES.md` and README retain commissioning HOLD language. Their assertions are not substitutes for current hosted evidence. Several gates remain blocked or partial, including clean migration replay, backup/restore, watchdog, broad tenant coverage, independent security review, regulatory review and autonomous runtime.

## 5. Sixteen-environment coverage assessment

Coverage is based on the main-branch application and documentation, not the appearance of a route or a proposed PR.

| # | MISUM environment | Main-branch coverage | Finding |
|---:|---|---|---|
| 1 | Institutional Overview | PARTIAL | Five-view workspace exists; consolidated financial, liquidity, risk and verified operating metrics are not evidenced |
| 2 | THANOS Command | PARTIAL | Role-15 Chief of Staff intake, task plans and founder review exist; no autonomous model runtime |
| 3 | Capital and Treasury | ABSENT / RESTRICTED | Finance mutations are deliberately OFF; no treasury ledger, pools, payment controls or cash-flow system evidenced |
| 4 | Portfolio and Ventures | PARTIAL | Four operating-entity records plus one template and assignment register; venture financial/operational systems incomplete |
| 5 | Commercial Command | ABSENT | No evidenced CRM, sales pipeline, supplier pricing or margin intelligence environment |
| 6 | Operations and Supply Chain | PARTIAL / ABSENT | Governed task workflow exists; no complete procurement, inventory, warehouse, fulfilment or asset system evidenced |
| 7 | Workforce and EIES | PARTIAL | Fifteen configured roles and entity assignments; no proven EIES capability passport, qualification assessment or production competency |
| 8 | Projects and Execution | PARTIAL | Task lifecycle, dependencies, evidence, approvals and release gates exist; broader budgeted programme controls incomplete |
| 9 | Intelligence Lab | ABSENT | No governed research workspace, source ledger, model evaluation or forecasting system evidenced |
| 10 | Governance and Secretariat | PARTIAL | Founder identity, membership, approval and audit controls exist; corporate records, resolutions and delegated-authority register incomplete |
| 11 | Risk and Independent Assurance | PARTIAL | Exceptions, release gates and audit chain exist; enterprise risk ownership and independent assurance workflow incomplete |
| 12 | Security Centre | PARTIAL | MFA, access boundaries, diagnostics and kill switches exist; branch governance, full review and live database verification outstanding |
| 13 | Legal and Compliance | ABSENT / PARTIAL DOCUMENTATION | No operational obligations register evidenced on main; legal applicability material exists only in a proposed PR branch |
| 14 | Continuity and Legacy | BLOCKED | Runbook exists, but no independent database/storage backup or tested restore; no lawful succession evidence |
| 15 | Institutional Memory | ABSENT / PARTIAL DOCUMENTATION | Versioned repository documents exist; no provenance-aware runtime institutional memory service evidenced |
| 16 | Integrations and Model Control | PARTIAL | Feature flags and integration pauses exist; no operational model gateway, provider orchestration or verified live business integrations |

## 6. Security, privacy and authority findings

### FBR-04 — Public source repository and forkability

The repository is public, marked as a template and allows forking. This is a material confidentiality and supply-chain governance exposure for an institutional system. No evidence in this inspection proves a secret key is committed; the static frontend scan did not find a service-role key literal or JWT-shaped secret. That limited scan is not a complete secret-history scan.

**Required action:** Founder decision on repository visibility and template/forking policy. Do not change visibility without explicit approval because it is an access-governance change and may affect connected deployment credentials.

### FBR-05 — Unprotected main

Main is reported unprotected. Establish branch protection or an equivalent repository ruleset, requiring reviewed PRs and applicable checks. First inspect all existing PRs and branch dependencies; do not enable checks that do not exist or require paid runner overages.

### FBR-10 — Pre-populated founder sign-in identity

The public main HTML contains a pre-populated founder sign-in email field. This is unnecessary personal-information exposure and should be removed from the canonical source. PR #2 already proposes removal. Do not duplicate the change; prioritise review of that exact change and confirm the deployed HTML after an authorised release.

### A02/A03/A04 and PR #5/#6

PR #6 contains proposed, not production-applied, controls for:
- Governance AAL2 enforcement on evidence and dependency writes (PR #5 migration).
- Authenticated EXECUTE restoration on three exact Chief of Staff private helper signatures, while retaining internal Founder/AAL2 checks and denying anon, service_role and PUBLIC execution.
- Removal of unnecessary service_role TRUNCATE, REFERENCES, TRIGGER and MAINTAIN privileges from the 33 EHOS public tables and future postgres-owned public tables.

The PR #6 threat register reports the corresponding live weaknesses as open. These SQL files are pending migrations and must not be promoted to the applied archive or deployed without isolated PostgreSQL 17 replay, regression, ACL postflight and signed-JWT acceptance. The database could not be re-queried in this assessment to reconfirm their present status.

### A07 audit-chain trust boundary

A database-local hash chain is not an independent trust anchor against a privileged database owner. The proposed RLS hardening on the private audit-chain head does not, by itself, establish external checkpoint anchoring or prove event truthfulness. A07 requires a separate control design, privileged-role threat model, external checkpoint procedure and hosted tamper tests.

## 7. Supabase and deployed-function observations

The Supabase management project list returned project `hcbavldplxzeetmvtymh`, PostgreSQL 17.12, and `ACTIVE_HEALTHY`. The Edge Function inventory returned six active functions:

- `ehos-quickcheck` v4 — `verify_jwt=false`
- `ehos-founder-invite-once` v2 — `verify_jwt=true`
- `ehos-acceptance-tests` v2 — `verify_jwt=true`
- `ehos-app` v4 — `verify_jwt=true`
- `ehos-console` v6 — `verify_jwt=false`
- `ehos-tenant-isolation-tests` v8 — `verify_jwt=true`

The deployed tenant-isolation function source returns a retired-test HTTP 410 response. The deployed quickcheck source calls the minimal public-health RPC and limits its returned fields; it does not expose the detailed diagnostic RPC.

However, list-migrations and list-tables calls failed with password-authentication errors. Supabase issue checks returned an unavailable/hibernation notice that conflicts with the management project's ACTIVE_HEALTHY status. No conclusion about the current live schema, policies, grants, function definitions, release-gate rows or current database migration count is authorised by this evidence.

**Required:** Restore supported read-only database inspection access, then re-run migration inventory, table/policy/grant/function catalogue, security issues/advisors and hosted smoke checks. Do not rotate or change credentials as part of this baseline record.

## 8. Recovery and R0 constraints

The current backup process is not proven and depends on Docker. No paid service, runner, database branch or storage provider is authorised. Do not create a Supabase branch because branch compute may incur charges.

The recovery workstream must provide:
1. A full Git source-history bundle and verification, stored outside the canonical repository.
2. An independent mirror with a separately controlled credential/failure domain where possible.
3. A recovery engineering repository containing only non-secret runbooks, manifests, checksums and restoration instructions.
4. Encrypted PostgreSQL logical exports, with Auth and Storage object bytes handled as separate recovery scopes.
5. Key material held separately from encrypted backup artifacts.
6. An isolated restoration test and evidence record.
7. Explicit RPO/RTO approved through a business-impact assessment.

If Android/no-Docker tooling cannot produce a complete export and restore, mark the control BLOCKED and present the precise limitation. Do not mislabel source archives as database backups.

## 9. Controlled next actions

| Priority | Action | Required evidence | Production boundary |
|---|---|---|---|
| P0 | Remove pre-populated sign-in identity via the existing PR #2 change | Reviewed diff, static check, deployed HTML check | No merge/deploy without release approval |
| P0 | Founder decision on public/private repository visibility and template/forking policy | Recorded decision and impact assessment | No visibility change without approval |
| P0 | Reconcile PR #1/#2/#4 duplicate migration recovery and PR #3/#6 branch dependencies | One canonical migration recovery branch, SHA manifest, dependency map | No migration execution |
| P0 | Reconcile PR #5/#6 security fixes against actual hosted definitions | Isolated PostgreSQL 17 regression, ACL postflight, signed-JWT acceptance | No production DDL |
| P0 | Repair supported read-only Supabase inspection path | Successful live migration/table/function/policy/grant inventory | No credential mutation |
| P1 | Correct stale backup documentation and design no-Docker recovery | Executable backup artifact, checksum, isolated restore evidence | No production overwrite |
| P1 | Review PR #8 visual system against approved Exodus tokens and accessibility target | Screenshot/browser review and accessibility evidence | No deployment from design branch |
| P1 | Add repository ruleset/branch protection and a no-cost verification path | Verified settings and passing required checks | Do not enable paid overages |
| P1 | Build MISUM artefacts and sixteen-environment data/system-of-record register | Versioned, owned, evidence-linked artefacts | Documentation first |
| P2 | Implement missing institutional environments one vertical workflow at a time | Real data model, server-side policy, tests and independent review | Release gates remain closed |

## 10. Explicit non-actions

This assessment did not:
- Change repository visibility, template or fork settings.
- Change GitHub branch protection or rulesets.
- Merge, close or modify any pull request.
- Modify source files on main.
- Create or apply Supabase migrations.
- Change database grants, RLS, functions or control switches.
- Deploy to Render or change Render settings.
- Create a paid service, Supabase branch, CI runner or external integration.
- Create fictional tasks, agent runs, financial records or operational metrics.

## 11. Acceptance status

**Stage 0 — Forensic baseline:** PARTIALLY COMPLETE.

Repository identity, main commit, source tree, Render service/deployment metadata, open PR structure and deployed Edge Function inventory have been inspected. Current hosted database catalogue and complete repository ruleset state remain BLOCKED. The actual recovery artifact and restore process remain NOT EXECUTED.

**Stage 1 — Preservation and recovery:** NOT STARTED / BLOCKED pending a verified, independent recovery set.

**Production release:** HOLD.

A subsequent record must supersede this snapshot only when the underlying evidence changes. Historical claims must remain versioned and must not be silently rewritten as current verification.


## 12. Subsequent documentary consistency check

A subsequent read of the complete main-branch `README.md` and `docs/RELEASE_GATES.md` identified a material internal documentation conflict that must be retained in the reconciliation record:

- README reports 53/53 migration SQL files exact-matching the Supabase migration ledger, 33 EHOS public tables with RLS and FORCE RLS, and related 33-policy claims.
- RELEASE_GATES reports an older 19/19 source archive, 31 EHOS tables and 31 policies in its gate table, while also describing a later ten-row formal database gate register.
- BACKUP_AND_RESTORE contains older migration-count and character-count statements and says the backup script was not executed and no restore drill was performed.

The README claims are statements in the source repository, not fresh live database observations. The earlier gate rows are historical/documentary evidence and must not be treated as the current catalogue. The latest connected live database introspection attempt remained blocked by authentication errors.

**Correction to interpretation:** the 53-file main archive is verified as a Git tree fact. Exact equality with the current hosted migration ledger, the live count of tables/policies, and current privilege/function state remain **NOT VERIFIED in this assessment**. Reconcile them through an authorised read-only hosted inventory and an immutable evidence manifest. Preserve the older 19/19 and 31-table figures as dated historical records; do not silently overwrite them.

The Claude execution handoff is recorded separately at `docs/EHOS_MISUM_V3_CLAUDE_EXECUTION_HANDOFF_2026-12-30.md`. It defines the evidence hierarchy, access boundaries, session-start checklist, PR/migration reconciliation method, security workstreams, R0 recovery requirements, test protocol, stop conditions and Assignment 001.

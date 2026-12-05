# EHOS Engineering Assurance Review
**Review date:** 5 December 2026  
**System:** Exodus Holdings Operating System (EHOS)  
**Environment:** Production Supabase project + Render static site + private GitHub repository  
**Budget constraint:** R0 incremental operating cost  
**Disposition:** **COMMISSIONING HOLD — NOT APPROVED FOR OPERATIONAL OR AUTONOMOUS USE**

## 1. Executive determination

The live EHOS foundation demonstrates meaningful security controls: 31/31 EHOS tables have RLS enabled and forced; client roles have no direct table-level INSERT, UPDATE, DELETE or TRUNCATE privileges; the live quickcheck passes; the audit chain verifies; and execution remains fail-closed.

This is not a production-readiness certification. The founder gateway is an authentication/commissioning page, not the full operating dashboard. The 14 specialist agents are definitions, not 14 deployed autonomous workers. There is no commissioned agent runtime, no real-session tenant-isolation evidence, no restore drill, and no complete migration-source baseline in Git.

The current correct status is **strong initial control-plane foundation, incomplete application and operational commissioning**.

## 2. Evidence-backed observations

### 2.1 Database and access control

Live catalog and diagnostic checks on project `hcbavldplxzeetmvtymh` returned:

| Control | Observed result |
|---|---:|
| EHOS public tables | 31 |
| RLS enabled | 31/31 |
| FORCE RLS | 31/31 |
| RLS policies | 31 |
| Tables without policies | 0 |
| Direct client INSERT/UPDATE/DELETE/TRUNCATE privileges | None detected for anon/authenticated |
| Seeded companies | 4 |
| Specialist role definitions | 14 |
| Governed RPC catalogue | 10 |
| Unindexed foreign keys reported by quickcheck | 0 |
| Audit-chain records verified | 2 |
| Audit chain/head | Valid and matching |
| Founder memberships | 1 |

The 31 observed table policies are SELECT policies. Mutations are routed through controlled RPC functions rather than direct client table DML. This is a valuable least-privilege design, but policy correctness still requires actual multi-identity tests.

The audit-chain check verifies two records only. It proves integrity of the current short chain, not long-duration concurrency behaviour or operational resilience under load.

### 2.2 Function privileges and hardening

Sixteen private EHOS functions are SECURITY DEFINER and all inspected SECURITY DEFINER functions set an empty search_path. This is a positive control, but SECURITY DEFINER code still requires per-function authorization review.

A live privilege review found anonymous EXECUTE inherited on private helper functions that did not need anonymous access. A migration was applied and committed:

`20261205144036_ehos_private_helper_anon_execute_restriction_v1`

After the change:
- Anonymous EXECUTE is false for the audit-hash, company-access, founder-check and MFA helper functions.
- Authenticated EXECUTE remains true for those helpers.
- The intentionally public read-only quickcheck helper remains executable by anon.
- The live database quickcheck still returns `ok: true`.

Two authenticated mutation helpers—evidence submission and task-dependency creation—check authenticated identity and company role, but do not explicitly call the AAL2 helper. Their current classification as operational (rather than governance/approval) actions should be formally confirmed. If they are treated as governance actions, require AAL2 before operational activation.

### 2.3 Kill switches

Live values:

| Control | Value |
|---|---|
| global_pause | true |
| integration_pause | true |
| ai_execution_enabled | false |
| require_mfa_for_governance | true |
| test_mode | true |

These controls must remain in this posture until release gates are independently evidenced and the founder authorizes activation.

### 2.4 Edge Functions

Five active functions were found:

| Function | JWT verification | Role |
|---|---|---|
| ehos-console | Off | Public, read-only assurance HTML |
| ehos-founder-invite-once | On | Inert 410; invitation route disabled |
| ehos-quickcheck | Off | Public, read-only infrastructure diagnostic |
| ehos-acceptance-tests | On | Protected POST-only rollback suite |
| ehos-app | Now On | Legacy endpoint retired |

The obsolete `ehos-app` route was replaced with a retired response and JWT verification enabled (version 4). The anonymous acceptance-suite endpoint test returned HTTP 401 as expected. The retired `ehos-app` endpoint also returned HTTP 401 to an anonymous caller after the change.

Public diagnostics intentionally disclose infrastructure metadata. Keep them read-only, avoid personal or customer data, and review their response fields whenever the schema changes.

### 2.5 Founder Gateway and email rate-limit protection

The Render gateway returned HTTP 200 after the latest source deployment. The live HTML contains a client-side cooldown:
- It respects a `Retry-After` header if supplied.
- It applies a conservative 60-minute local cooldown after HTTP 429.
- It also applies a 60-minute local cooldown after Supabase accepts a sign-in request, to reduce repeated requests against the project's low built-in email allowance.

This is a client-side safeguard, not a substitute for server-side rate limiting or a production SMTP provider. It does not increase Supabase's email quota or prove delivery.

### 2.6 Supabase advisor findings

The current security advisor reports one warning:
- `auth_leaked_password_protection`: leaked-password protection is disabled.

This setting is a security-hardening item. It does not explain the magic-link email rate-limit failure. The connected project-management tools do not expose the Auth password-security setting, so it remains a dashboard configuration item.

The performance advisor reported 41 unused indexes. Given the small commissioning dataset and limited query history, these are informational observations; do not drop indexes solely because they have not yet been used.

### 2.7 Hosting and source control

- Render static site: `https://exodus-holdings-operating-system.onrender.com`
- Latest relevant deployment status: live.
- Anonymous production smoke test: HTTP 200 and expected gateway markup.
- Private GitHub repository now contains the deployed Edge Function source snapshots, deployed-state manifest and the new permission-hardening migration.

**Critical reproducibility gap:** the repository did not contain the SQL source files for the first 13 applied migrations when inspected. The live migration history records names and versions, but not enough information to reconstruct the schema. A manifest is not a substitute for migration SQL. Do not make further structural changes until the original migration source is recovered or a reviewed baseline is reconstructed and proven against a clean disposable database.

## 3. What is not yet proven or built

1. Founder TOTP enrolment and a genuine AAL2 session.
2. Protected acceptance suite run with the genuine founder session.
3. Tenant isolation using two separate real Auth identities.
4. Full role-aware Chief of Staff dashboard.
5. Live specialist-agent execution runtime and provider orchestration.
6. Idempotent end-to-end task execution under concurrent requests.
7. Watchdog scheduling, overlap protection, stale-run recovery and alert delivery.
8. Backup and restore drill.
9. Long-running audit-chain concurrency and tamper tests.
10. Independent application-security review / penetration test.
11. Legal and regulatory review for each business workflow and data category.
12. Complete, reproducible migration baseline in Git.\n13. Confirm Supabase Data API exposed-schema configuration excludes the internal `private` schema.\n14. Establish automated CI checks and pin Edge Function dependency versions; the inspected acceptance function imports `@supabase/supabase-js@2` by major version rather than an exact tested version.

## 4. Risk register and required treatment

| Priority | Risk / gap | Required treatment |
|---|---|---|
| P0 | No genuine founder AAL2 session | Complete sign-in and TOTP; run protected acceptance suite |
| P0 | First 13 migration SQL sources absent from repo | Recover original SQL or reconstruct and diff a baseline before more schema work |
| P1 | Real tenant isolation not tested | Test two independent users, cross-company reads, role boundaries and revoked memberships |
| P1 | Leaked-password protection disabled | Enable in Supabase Auth security settings when available; re-run advisor |
| P1 | Public diagnostic endpoints | Maintain read-only contract; minimise metadata; test no mutation and no sensitive data |
| P1 | SECURITY DEFINER routines | Continue per-function authorization review and negative tests |
| P1 | No backup/restore evidence | Execute and record a restore drill before production data |
| P1 | No runtime idempotency/concurrency proof | Add concurrent duplicate, timeout, retry and partial-failure tests |
| P1 | No operational watchdog proof | Implement schedule only after free-plan capability and R0 cost are verified |
| P2 | No full dashboard | Build role-aware Chief of Staff interface after Auth and data model gates |
| P2 | No deployed agent runtime | Implement one low-risk read-only pilot before broader workforce activation |

## 5. Release criteria

EHOS must not be called production-ready until all of the following are true:
- Migration baseline can rebuild a clean database deterministically.
- Founder AAL2 session is proven.
- Protected acceptance suite passes using the genuine founder identity.
- Tenant-isolation tests pass with real independent users.
- All public endpoints have an explicit data and mutation contract.
- SECURITY DEFINER routines have reviewed grants, identity checks and MFA classification.
- Backup/restore and audit recovery are demonstrated.
- Free-tier capacity and quota controls are tested without paid fallback.
- Legal/compliance controls are mapped to actual AION/AURA/PHUNGA workflows.
- Founder signs the release approval.

## 6. R0 operating constraint

No paid AI/API/hosting/database/licence/add-on/overage or automatic billing is authorized. The system must queue or pause when free quotas are exhausted. Do not introduce paid SMTP, hosting, monitoring or AI providers as a workaround for rate limits.

## 7. Changes completed during this review

1. Captured all five deployed Edge Function source snapshots in GitHub.
2. Added a live migration/function inventory manifest.
3. Retired the obsolete public `ehos-app` endpoint and enabled JWT verification.
4. Added a conservative founder sign-in email cooldown to the gateway.
5. Restricted anonymous execution on private helper functions that do not require anonymous access.
6. Verified helper grants after migration.
7. Re-ran the database quickcheck successfully.
8. Re-ran public smoke tests: gateway HTTP 200; anonymous acceptance and retired endpoint requests rejected with HTTP 401.
9. Recorded the current migration-source reproducibility gap and remaining release gates.

## 8. Final disposition

**HOLD.** The current system is a hardened commissioning foundation, not a complete operating platform. It is suitable for continued controlled development and read-only testing. It is not suitable for production financial decisions, customer-data processing, unattended automation, payments, lending decisions or autonomous company operations.

The most valuable next work is not adding more agents. It is establishing reproducible infrastructure, proving real identity and tenant isolation, and delivering one measurable read-only operating pilot.


## 9. Assurance reference framework

This review uses the following public frameworks as engineering reference points. It does **not** claim certification, attestation or full conformance:

- **OWASP ASVS 5.0.0** — application security verification requirements for web applications and services: https://owasp.org/www-project-application-security-verification-standard/
- **NIST SP 800-218 SSDF 1.1** — secure software development practices for reducing software vulnerability risk: https://csrc.nist.gov/pubs/sp/800/218/final
- **NIST AI RMF 1.0** — continuous AI risk governance using Govern, Map, Measure and Manage: https://nvlpubs.nist.gov/nistpubs/ai/NIST.AI.100-1.pdf
- **Supabase Auth password security guidance** — leaked-password protection: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection

The review's central release principle is evidence-based assurance: controls must be demonstrated by tests and operational records, not inferred from architecture diagrams, code presence or vendor status labels.


### Additional source and API-boundary observations

The repository did not contain a package manifest, dependency lockfile or GitHub Actions CI workflow at the time of review. A package manifest is not required for the current plain static HTML gateway, but Edge Function dependencies still need explicit version pinning and automated validation before the runtime is expanded.

The database grants `USAGE` on the `private` schema to anon and authenticated roles. Anonymous EXECUTE was removed from the sensitive helper functions, but the project's PostgREST exposed-schema configuration was not available through the connected management tools. Confirm that `private` is not in the Data API exposed-schema list. Schema usage grants alone do not prove that PostgREST exposes the schema, but this boundary must be verified rather than assumed.

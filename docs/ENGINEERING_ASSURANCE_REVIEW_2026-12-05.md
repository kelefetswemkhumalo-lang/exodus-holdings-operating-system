# EHOS Engineering Assurance Review
**Review date:** 5 December 2026  
**System:** Exodus Holdings Operating System (EHOS)  
**Environment:** Production Supabase project + Render static site + private GitHub repository  
**Budget constraint:** R0 incremental operating cost  
**Disposition:** **COMMISSIONING HOLD — NOT APPROVED FOR OPERATIONAL OR AUTONOMOUS USE**

> **Current-state precedence (6 December 2026):** This report preserves earlier time-stamped findings as an audit trail. Where an earlier section says that migration recovery or real-session tenant isolation was pending, section 17 supersedes that earlier point-in-time status. The current position is 18/18 migration source exact matches and tenant isolation PASS for the tested AION/PHUNGA Data API SELECT/RLS surfaces. The temporary probe has been retired. Broader tenant coverage, isolated migration replay, backup/restore, watchdog and independent security assurance remain open.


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

### 2.8 Founder authentication trace and corrected callback architecture

The Supabase Auth logs were inspected after the founder reported that opening the magic-link email returned to the unchanged sign-in screen.

**Evidence from the live project log:**
- At **18:45:29 SAST on 5 December 2026**, Supabase logged an account login for the founder identity. The Auth API completed `GET /verify` with HTTP 303 and recorded `login_method: implicit`.
- At **18:55:41 SAST**, Supabase recorded a new `magic_link` email send for the founder identity.
- At **18:56:28 SAST**, Supabase again logged an account login, completed `GET /verify` with HTTP 303, and recorded `login_method: implicit`.
- A replay at **18:46:05 SAST** returned HTTP 403 with `One-time token not found`, consistent with an expired or already-consumed single-use link.
- The Auth session table contained four founder sessions at the time of inspection. The latest was created at 18:56:28 SAST and had assurance level `aal1`.
- The founder had zero TOTP factors at the same inspection time.

**Diagnosis:** email delivery and token verification were not the core failure in the 18:56 attempt. Supabase successfully created an AAL1 session and redirected to the Render application. The previous gateway's custom token parsing, storage and post-login factor checks did not reliably restore and display that session. The old implementation therefore made a successful Supabase login appear to the founder as an unchanged sign-in screen. The already-used email link could not be replayed.

**Correction deployed:**
- Replaced the hand-written Auth REST/token flow with the official `@supabase/supabase-js` client, pinned to `2.120.0`.
- Configured `flowType: "pkce"`, `detectSessionInUrl: true`, `persistSession: true`, and `autoRefreshToken: true`.
- Delegated verifier generation, callback-code exchange, refresh-token rotation and browser session persistence to the supported SDK.
- Added one-time migration from the prior gateway's two legacy localStorage token keys into the SDK-managed session store; legacy copies are erased after migration attempt.
- Normalized the JWT assurance claim before comparing `aal1` / `aal2`; earlier uppercase comparisons could never match the lowercase claims.
- Changed post-login rendering so an optional MFA-factor read failure cannot erase or hide a valid authenticated founder session.
- Captured callback presence before SDK initialization and added explicit error messages for invalid, expired, reused or wrong-browser callbacks.

**Production verification:**
- Render deployment `dep-dca58b3tqb8s73fmlskg` for commit `e56c867f01efbf692ff444be722196711f05b84e` reached `live`.
- Production browser smoke test loaded the pinned SDK, initialised the Supabase client, and reached Auth without module/CORS errors. It displayed `Secure authentication engine ready. No saved founder session was found.` in the isolated test browser.
- A negative test using a deliberately invalid authorisation code returned the explicit callback-failure message. It did not send email or create a session.
- No new founder email was sent during this correction.

**Remaining proof:** the founder must request one new link using this deployed SDK build, then open the newest link in the same Chrome browser that initiated the request. Supabase PKCE stores the code verifier locally and exchanges a single-use authorisation code; the previous implicit-flow links are consumed and cannot validate the new PKCE path. A genuine founder AAL2 session and TOTP factor remain unproven.

### 2.9 TOTP enrollment conflict diagnosis and recovery correction

Supabase Auth logs and the live `auth.mfa_factors` table were inspected after the founder reached the AAL1 gateway screen.

**Exact evidence (5 December 2026, SAST):**
- At 20:20:11, `POST /factors` succeeded (HTTP 200) and created factor `5957109f-8aa6-43f2-8bb6-d611290fb5a6`, status `unverified`, friendly name `EHOS Founder Authenticator`.
- At 20:20:12, `POST /factors/{id}/challenge` also succeeded (HTTP 200).
- The database continued to show one unverified TOTP factor.
- At 20:21:41 and 20:22:18, subsequent `POST /factors` requests failed with HTTP 422, code `mfa_factor_name_conflict`, because the same friendly name already existed.
- The deployed UI displayed `NOT ENROLLED` and continued to present a create button. This did not match the server's actual pending-factor state.

**Root cause:** the UI's factor enumeration preferred the grouped `data.totp` array and did not union it with the aggregate `data.all` collection. The pending factor was consequently not reliably discovered by the recovery logic. The create button also remained available after a successful factor creation, allowing repeat submissions to produce name-conflict errors.

**Correction deployed (commit `6dac05b26da5b1995205b8a93261c8c972d62b78`; Render deploy `dep-dca5e529lscs73a83un0`):**
- Factor listing now de-duplicates and unions aggregate and grouped SDK factor collections.
- The account screen distinguishes `PENDING SETUP` from `NOT ENROLLED`.
- If a pending factor exists, the gateway offers verification with a previously saved setup key.
- If the setup key was not saved, the founder can explicitly replace the incomplete factor and generate a fresh QR code/secret. Replacement invalidates the previous setup.
- Successful factor creation hides the create button while the QR/setup key is being displayed, preventing repeat submissions.
- A friendly-name conflict now produces an explicit diagnostic rather than silently appearing as an enrolment failure.

**Production verification:** Render deployment reached `live`; an isolated browser smoke test returned HTTP 200, loaded the official Supabase SDK, displayed the secure engine-ready status, and retained Global PAUSED, Integrations PAUSED, AI OFF and R0. This smoke test did not use the founder's private session and therefore does not prove the authenticated pending-factor recovery view end-to-end.

**Remaining proof:** the current founder account still has one unverified TOTP factor. The authenticated founder must reload the new page, confirm it displays `PENDING SETUP`, and either verify the earlier key if it was saved or explicitly replace the incomplete factor to obtain a fresh key. No new sign-in email is required for this step.
## 3. What is not yet proven or built

1. Founder TOTP pending-factor recovery, verification and a genuine AAL2 session. The current factor exists but remains unverified.
3. Protected acceptance suite run with the genuine founder session.
4. Tenant isolation using two separate real Auth identities.
5. Full role-aware Chief of Staff dashboard.
6. Live specialist-agent execution runtime and provider orchestration.
7. Idempotent end-to-end task execution under concurrent requests.
8. Watchdog scheduling, overlap protection, stale-run recovery and alert delivery.
9. Backup and restore drill.
10. Long-running audit-chain concurrency and tamper tests.
11. Independent application-security review / penetration test.
12. Legal and regulatory review for each business workflow and data category.
13. Complete, reproducible migration baseline in Git.
13. Confirm Supabase Data API exposed-schema configuration excludes the internal `private` schema.
14. Establish automated CI checks and pin Edge Function dependency versions; the inspected acceptance function imports `@supabase/supabase-js@2` by major version rather than an exact tested version.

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
10. Diagnosed successful implicit-flow sign-in events and consumed email-link replays from Supabase Auth logs.
11. Replaced the handwritten browser Auth flow with pinned Supabase JS 2.120.0 PKCE handling and legacy-session migration.
12. Corrected AAL claim normalization and made MFA-factor inspection non-destructive to an authenticated session.
13. Verified the live SDK initialization and invalid-callback error path in an isolated production browser without sending email.
14. Diagnosed the unverified TOTP factor and HTTP 422 friendly-name conflict from Supabase Auth logs.
15. Fixed pending-factor enumeration and added explicit verify-existing / replace-incomplete enrollment recovery controls.
16. Verified the new Render release and unauthenticated production browser smoke test.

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


### Authentication reference

The implementation follows Supabase's current JavaScript `signInWithOtp` and PKCE guidance. Supabase documents that email magic links support PKCE, redirect to the application with an auth code, and require the original browser's local code verifier for the one-time exchange. See: https://supabase.com/docs/reference/javascript/auth-signinwithotp and https://supabase.com/docs/guides/auth/sessions/pkce-flow.


## 9. Founder AAL2 commissioning and protected-suite progress — 5 December 2026

### Identity and TOTP
- Supabase Auth confirms the founder identity `khumzi101@gmail.com` is confirmed.
- Active Exodus membership is present with role `founder`.
- Exactly one TOTP factor is now `verified`.
- Supabase Auth recorded an MFA login using provider `totp` at **18:31:40 UTC / 20:31:40 SAST on 5 December 2026**.
- The live `auth.sessions` query returned one current founder session with `aal = aal2`.

### Database acceptance suite
- The internal rollback-only acceptance suite was executed through the SQL connector with transaction-local synthetic JWT claims matching the verified founder UUID, authenticated role and AAL2 claim.
- Result: `ok = true`; all **11/11 assertions passed**: global pause barrier, integration pause barrier, AI execution barrier, company-access predicate isolation, idempotency replay, dependency cycle rejection, unfinished dependency gate, verified evidence + independent approval completion, parent dependency release, founder self-approval rejection, and audit-chain validity.
- The suite reported 37 chain records checked inside its isolated test scope.
- Post-run verification showed only the two pre-existing audit records, zero temporary acceptance users, and all controls restored: global pause true, integration pause true, AI execution false, MFA required true, test mode true.
- **Scope limitation:** this was a SQL-invoked test using synthetic transaction-local claims. It validates database function logic and rollback behavior; it does not replace the protected Edge Function invocation using the founder's real browser-issued JWT.

### Protected Edge Function hardening
- `ehos-acceptance-tests` version 2 is active with JWT verification enabled.
- Runtime dependency pinned to `@supabase/supabase-js@2.120.0`.
- CORS now allows only `https://exodus-holdings-operating-system.onrender.com`; wildcard CORS removed.
- Live negative checks: expected origin preflight HTTP 204; untrusted origin HTTP 403; anonymous POST HTTP 401.
- Anonymous Data API read of `ehos_companies` returned HTTP 401 / PostgreSQL permission denied. This confirms the anon role has no SELECT grant on that table; it is not a full tenant-isolation test.

### Remaining founder-session test
- The live Founder Gateway already has the genuine AAL2 session. Its **Run protected acceptance suite** control is enabled only for AAL2.
- The protected Edge Function call from that browser has not yet been observed by this connector because the browser JWT remains in the user's private device session and is not accessible to the management tools.
- One authenticated click in the existing gateway is still required to prove the entire browser → JWT verification → Edge Function → database RPC path.


## 10. Genuine founder-session protected acceptance — verified 5 December 2026

- Supabase `function_edge_logs` recorded the founder's Android browser request to `POST /functions/v1/ehos-acceptance-tests` at **2026-12-05 18:39:35.450 UTC**, HTTP **200**, deployed function version 2.
- Log identity: `request.sb.auth_user = c9f5d163-3460-4701-ae46-5bcd91b1cd78`; JWT subject matches; role `authenticated`; AMR includes `totp` and `magiclink`; a session ID is recorded. No bearer token or secret is stored in this report.
- The same request trace records the function's call to `POST /rest/v1/rpc/ehos_run_acceptance_tests` at **18:39:34.921 UTC**, HTTP **200**, using `supabase-js/2.120.0`.
- Browser-returned JSON: `ok=true`; all 11 assertions true; audit chain valid; head matches; 37 records checked; last verified sequence 37; rollback-only execution.
- Post-test database verification at **18:41:11 UTC**: quickcheck `ok=true`; 31/31 EHOS tables have RLS and FORCE RLS; 31 policies; 14 agents; 4 companies; 10 workflow RPCs; zero detected unindexed foreign keys; one active founder membership; audit chain valid with 2 persistent records; zero tasks; zero temporary acceptance users; one verified founder TOTP factor; one AAL2 founder session.
- Active controls remain `global_pause=true`, `integration_pause=true`, `ai_execution_enabled=false`, `require_mfa_for_governance=true`, `test_mode=true`.
- **Conclusion:** founder identity and the protected browser → Edge Function → authenticated database RPC acceptance path are commissioned and verified. This does not certify the wider EHOS as production-ready; multi-user tenant isolation, complete dashboard, runtime orchestration, operational recovery, migration reproducibility, and independent security review remain open gates.


## 11. Subsequent delivery update — 5 December 2026

This section supersedes earlier point-in-time findings where later work has closed the identified gap.

### 11.1 Founder protected acceptance is complete

The founder's genuine Android browser session called the protected `ehos-acceptance-tests` Edge Function. Supabase recorded HTTP 200 for the request and HTTP 200 for the authenticated database RPC. The returned result was `ok=true`; all 11 assertions passed; execution was rollback-only. Post-test checks found zero residual tasks and zero temporary test users. The founder remains at AAL2 with a verified TOTP factor.

### 11.2 First read-only Chief of Staff command dashboard delivered

The Founder Gateway now includes Overview, Portfolio, Workforce, Governance and Operations views. The views use read-only SELECT queries against the existing EHOS tables and rely on RLS for row visibility. They do not expose direct table mutations, approval decisions, money movement, customer contact or AI execution.

The dashboard deliberately labels seeded agents as configured roles, not running workers. Queue counts are bounded to recent records (up to 100 per queue; 10 audit events) and are not presented as complete accounting totals. Query errors are shown as unavailable rather than being silently converted to zero.

### 11.3 Migration source recovery complete; rebuild proof still pending

All 14 applied migration SQL payloads were recovered from `supabase_migrations.schema_migrations.statements[1]`, committed under their original versioned filenames, then retrieved from GitHub and compared byte-for-byte with the live ledger. Result: **14/14 exact matches; 140,469 SQL characters**.

This closes the earlier source-file absence. It does not prove that a clean database can be rebuilt. A replay against an isolated disposable PostgreSQL/Supabase environment remains outstanding; no recovered migration was re-executed against production.

### 11.4 Frontend verification and build cost policy

A dependency-free verification script now checks HTML structure, unique IDs, static DOM references, JavaScript syntax, pinned Supabase SDK configuration, founder/AAL2 gating, TOTP recovery UI, dashboard data sources, absence of direct dashboard writes and absence of service-role secrets. No hosted GitHub Actions workflow was enabled because private-runner usage beyond included quotas can be billable; verification must remain within the R0 constraint.

### 11.5 Updated disposition

**COMMISSIONING HOLD remains.** Source recovery and the first read-only command interface are now materially stronger. The outstanding critical work is clean migration replay, real two-user tenant-isolation testing, private-schema exposure verification, leaked-password protection, backup/restore, watchdog recovery and independent security review. No autonomous execution is authorized.


### 11.6 API schema exposure and release-register consistency

A live PostgREST negative test explicitly requested the `private` schema using `Content-Profile: private`. PostgREST returned HTTP 406 with `PGRST106` and the message that only `public` and `graphql_public` are exposed. This directly verifies that the internal private schema is not available through the Data API under the current configuration.

The live `ehos_release_gates` table contains 10 records, all `PENDING`. GitHub's engineering evidence register contains documented commissioning PASS results. These are two distinct records and are not automatically synchronised. No database gate status has been changed without a governed verifier/evidence workflow. The new command dashboard calls out this distinction rather than presenting documentary PASS results as persisted database approvals.

The Supabase Auth security advisor continues to report `auth_leaked_password_protection` disabled. This is an open platform configuration warning; it does not affect passwordless magic-link authentication, but must be addressed before enabling password-based sign-in.


### 11.7 Portfolio master-data gap — AURA not provisioned

The live `ehos_companies` register returns four records: Exodus Holdings (GROUP_PARENT), AION (OPERATING_VENTURE), PHUNGA (OPERATING_VENTURE), and Future Ventures (TEMPLATE). There is no `aura` slug. The dashboard now surfaces this as a portfolio exception and explicitly prevents inference that AURA is provisioned under another company. No row or financial data was inserted. Provisioning AURA requires a founder-confirmed legal/operating classification and ownership/control model, followed by its own workspace/membership/permission setup and migration evidence.


### 11.8 Privileged RPC and MFA classification review

The live PostgreSQL function definitions were inspected, rather than inferring privilege posture from function names.

| RPC action | Server-side identity/role | AAL2 requirement | Additional control |
|---|---|---|---|
| Create task | Active founder/company-admin/operator membership or group founder | Yes when `require_mfa_for_governance=true` | Global pause, integration pause, AI execution flag, company active/unpaused, default workspace, enabled agent and idempotency key |
| Submit evidence | Authenticated user with active founder/company-admin/operator membership for the task's company | No | Task must remain open; input validation; HTTPS-only source URI; SHA-256 format validation; audit event |
| Add task dependency | Authenticated user with active founder/company-admin/operator membership for the source task's company | No | Per-company advisory transaction lock, recursive cycle detection, same-company composite foreign keys, audit event |
| Ordinary task transition | Authenticated execution role in the task company | Not for ordinary workflow states | FSM trigger; dedicated path required for founder-waiting/completed states |
| Cancel or block task | Authenticated execution role in the task company | Yes | FSM trigger and audit event |
| Submit for founder approval | Authenticated execution role in the task company | Yes | Task readiness and mandatory summary/reason |
| Verify evidence | Active Exodus group founder | Yes | Proposer cannot self-verify; decision only while pending; audit event |
| Decide approval | Active Exodus group founder | Yes | No self-approval; request pending; task must await founder; rationale required; audit event |
| Resolve compliance review | Active Exodus group founder | Yes | Only RESOLVED/ACCEPTED_RISK; rationale required; review must be open; audit event |

**Interpretation:** Evidence submission and dependency creation are classified as operational inputs, not approval or verification decisions. They are still authenticated and company-role restricted. Any change to their authority or classification must be reviewed before workflow activation. Evidence verification, approval, compliance disposition and submission for founder review are explicitly AAL2-gated. Task dependencies are constrained by composite foreign keys on `(company_id, task_id)` and `(company_id, depends_on_task_id)`, preventing a dependency from linking tasks across companies. The dependency RPC also serializes company-level changes with an advisory transaction lock and detects cycles recursively.

This is a source-definition review. It does not replace real-session negative tests for every RPC or an independent authorization review.

### 11.9 AURA provisioning gap

The live company registry contains Exodus Holdings (`GROUP_PARENT`), AION (`OPERATING_VENTURE`), PHUNGA (`OPERATING_VENTURE`) and Future Ventures (`TEMPLATE`). AURA is not present as a company record. The application surfaces this as a portfolio exception. Do not route AURA records through another entity. Provision its workspace only after the founder confirms the legal/operating classification, ownership and control model, followed by a separate membership/RLS test.


### 11.10 Audit-chain serialization and privilege review

The live trigger and table catalogue were inspected directly.

- `ehos_audit_chain_before_insert` is a `BEFORE INSERT` trigger on `ehos_audit_events`.
- The trigger selects the singleton row in `private.ehos_audit_chain_head` `FOR UPDATE` before assigning `chain_seq = last_seq + 1`. This serializes competing append transactions at the chain head; the earlier concern about an independently allocated identity sequence does not apply to this implementation because `chain_seq` is assigned from the locked head row.
- The trigger assigns `prev_hash`, stamps `clock_timestamp()`, computes `record_hash`, and updates the singleton head in the same transaction.
- `ehos_compute_audit_hash` uses SHA-256 over a delimiter-separated sequence of chain sequence, prior hash, company/actor/event/entity identifiers, canonical `jsonb::text` payload and an explicit UTC timestamp formatted to microseconds.
- The chain sequence has a unique index. A separate trigger rejects UPDATE and DELETE on audit rows.
- The chain-head table is in the non-exposed `private` schema and has no SELECT or UPDATE privilege for anon/authenticated roles.
- The insert trigger is `SECURITY DEFINER`, uses an empty `search_path`, and has no direct EXECUTE privilege for anon/authenticated roles.
- Live head state at review: 2 persisted audit records, `last_seq=2`, and head hash aligned with the latest record.

**Conclusion:** the code implements serialized append ordering and immutable records. The 37-record check inside the rollback-only acceptance transaction is positive functional evidence. Long-duration concurrent append stress, tamper detection, backup/restore and recovery after partial infrastructure failure remain outstanding; the audit chain is not yet independently certified for production workloads.

### 11.11 Global read policies on reference/configuration tables

The seven authenticated-wide read policies are on `ehos_agents`, `ehos_feature_flags`, `ehos_provider_circuits`, `ehos_roles`, `ehos_system_controls`, `ehos_workflow_steps` and `ehos_workflow_templates`. Their current columns are reference/control metadata, not customer financial records. The workflow-step configuration field is JSONB; its table currently contains zero rows, as do workflow templates and provider-circuit records. Before these tables are populated, classify every future configuration field and restrict it if it contains tenant-specific data, secrets, credentials, customer content or confidential workflow instructions. No secrets belong in these tables.


### 11.12 Transaction-local two-company RLS simulation

A controlled, rollback-only production-database simulation was executed using two synthetic Auth identities:
- AION operator membership.
- PHUNGA operator membership.

The test created synthetic users, memberships and exception sentinel rows inside one transaction, switched into the actual PostgreSQL `authenticated` role, applied transaction-local JWT subject/claims for each operator, queried the real RLS-protected tables, and then rolled back the entire transaction.

**AION operator result**
- Visible company records: `["aion"]`
- PHUNGA company visible: false
- Visible sentinel exception: `RLS_SENTINEL_AION`
- PHUNGA sentinel exception visible: false
- Visible memberships: 1
- Other operator membership visible: false
- Founder-only release gates visible: 0
- Group-wide agent definitions visible: 14 (intentional reference-data policy)

**PHUNGA operator result**
- Visible company records: `["phunga"]`
- AION company visible: false
- Visible sentinel exception: `RLS_SENTINEL_PHUNGA`
- AION sentinel exception visible: false
- Visible memberships: 1
- Other operator membership visible: false
- Founder-only release gates visible: 0
- Group-wide agent definitions visible: 14 (intentional reference-data policy)

**Post-rollback verification**
- Synthetic users remaining: 0
- Sentinel exceptions remaining: 0
- Synthetic memberships remaining: 0
- Tasks remaining: 0
- Persistent audit records: 2
- Audit verifier: valid=true, head_matches=true, records_checked=2
- Database quickcheck: `ok=true`

**Interpretation:** company-scoped SELECT RLS for the tested company, membership, exception and founder-only release-gate tables passed for two separate simulated authenticated subjects. This is materially stronger than inspecting policy text alone. It remains a transaction-local database-role simulation using synthetic JWT claims, not two separately issued Auth JWTs exercised through the real Data API/browser. The real-two-user HTTP test remains open.


## 12. Real-session two-tenant test preparation — 5 December 2026

A temporary protected Edge Function `ehos-tenant-isolation-tests` version 2 is deployed with `verify_jwt=true`. It requires a real founder token, verifies the configured founder email, checks token claim `aal2`, and independently verifies active founder membership in Exodus using the server-side Admin client.

The function creates two synthetic AION/PHUNGA operator Auth identities with confirmed `@example.invalid` email addresses, generates single-use Auth links through the Admin API, exchanges their hashes through `verifyOtp` to obtain real Auth-issued JWT sessions, then calls the Data API with each respective bearer token. No email-send endpoint is called. No AI, task, approval, finance mutation or customer-contact workflow is invoked.

Assertions include exact single-company visibility, exact own-membership company/user/role state, exact own-exception company ID, cross-company rows hidden, founder-only release gates hidden, and shared group agent reference data visible. Cleanup runs in a `finally` block, deletes sentinel exceptions, memberships, then Auth users, and compares audit count before/after. A successful result requires all assertions, successful cleanup and unchanged audit count.

**Status is PREPARED, NOT PASSED.** Negative boundary checks passed: allowed preflight 204, untrusted origin 403, anonymous POST 401. Before the founder invokes the probe, database checks showed zero temporary test users, memberships and exceptions and only two persistent audit records. The UI exposes one AAL2-gated, one-shot button. After invocation, inspect its result, Edge Function logs and DB residue independently; then retire the temporary function and remove the UI button.

The real-JWT proof remains an explicit gate until all of those conditions are met.


## 13. Future-object privilege hardening — verified 5 December 2026

A review of `pg_default_acl` found that the `postgres` role's defaults for schema `public` granted future table privileges including `TRUNCATE`, `REFERENCES`, `TRIGGER` and `MAINTAIN` to `anon` and `authenticated`. The existing 31 EHOS tables had no effective client DML/TRUNCATE grants and no column-level client DML grants; this was a future-object exposure, not evidence that existing EHOS tables were writable.

Applied migration `20261205195332_ehos_default_privilege_hardening_v1` now revokes all default table, sequence and function privileges from `PUBLIC`, `anon` and `authenticated` for future objects created by `postgres` in `public`. Supabase-managed schemas and defaults were not changed. Post-migration catalog checks show zero relevant client default ACL entries, zero effective client DML/TRUNCATE rights on current EHOS tables, zero column-level client DML grants, and the database quickcheck remains `ok=true`.

## 14. Tenant-probe concurrency and cleanup hardening — 5 December 2026

The temporary real-Auth tenant-isolation probe is deployed as version 3, with JWT verification still enabled. It verifies the configured founder identity, AAL2 and active Exodus founder membership before creating synthetic identities. A service-role-only database lease prevents concurrent execution, expires within 15 minutes, and is released in the cleanup path. Data API result sets are capped at 1,000 rows and checked against exact Content-Range totals; truncation fails closed. Each cleanup operation catches and records thrown errors so one failed delete does not skip later cleanup steps. The probe does not send email or execute AI/business workflows.

The lease acquire/deny/release behaviour was tested in the database: first acquire true, competing acquire false, release true, zero residual lock rows. Audit records remained at two. The real two-user HTTP probe itself has **not** been invoked yet; RLS real-Auth verification remains open.


## 15. Final static and production-front-end verification — 5 December 2026

- The repository's 20 static verification assertions passed in an isolated V8 harness using the exact committed GitHub source files for the HTML, generated database types, backup script/runbook, tenant probe and both new migrations.
- Checks covered unique DOM IDs, static element references, inline module syntax with async top-level-await semantics, all ten dashboard SELECT projections against generated column types, pinned Supabase SDK/PKCE, founder + Exodus membership + AAL2 gating, TOTP pending-factor recovery, tenant-probe JWT and cleanup controls, default ACL revocations, service-role isolation for the lock table, absence of direct dashboard writes, absence of service-role secrets in the browser, and R0/backup posture.
- **Scope qualification:** this harness executed the verifier logic with file, assertion and VM adapters inside the connected JavaScript tool. The native `node scripts/verify-static.mjs` command was not run on a checked-out working tree in this session. No npm install or paid CI runner was used.
- Latest Render deployment for commit `306295719401f82585f5d4c10844012bec5e3bd3` reached `live`. Production HTTP scrape returned 200, verified the corrected dashboard description, membership+AAL2 gate and responsive styles, and found no direct table-write methods in the dashboard refresh block.

## 16. Current migration archive and tenant-probe disposition — 5 December 2026

- The migration source archive now contains **16 of 16** production-applied migrations, totalling **143,971 SQL characters**. The original 14-file archive and the two later migrations (default privilege hardening and tenant-probe single-flight lock) were each fetched from GitHub and compared exactly with their corresponding Supabase migration-ledger statements.
- This is source integrity, not a clean rebuild. No clean isolated database replay or schema diff has been run; G16 remains BLOCKED pending disposable-target rebuild proof.
- Tenant-isolation probe version 3 is active, JWT-required, founder identity/AAL2/active Exodus membership-gated, source-identical to the repository, and protected by strict EHOS-origin CORS plus a service-role single-flight lease.
- Negative tests: expected origin preflight HTTP 204; hostile origin HTTP 403; anonymous POST HTTP 401.
- The live database has zero synthetic probe users, memberships, sentinel exceptions, probe locks or test tasks; the persistent audit table remains at two records and the audit chain is valid.
- **The real-session tenant probe has not been invoked.** It still requires the founder's existing AAL2 browser session to click the one-time test control. G11 remains PARTIAL until the response returns `ok=true`, cleanup completes, audit count remains unchanged, and residue is independently verified.


## Tenant isolation probe defect and correction — 5 December 2026

**Reported failure:** `EXODUS_COMPANY_LOOKUP_FAILED` from the temporary two-authenticated-user tenant-isolation probe.

**Root cause proven from live PostgreSQL privileges:** the `service_role` had `BYPASSRLS = true` and public-schema USAGE, but had no table-level SELECT privilege on `public.ehos_companies`. Row-level security bypass does not imply SQL table privileges. The active `exodus` row was present and unique, so this was not missing master data or a founder-membership defect. The same grant gap would also have blocked later fixture creation/cleanup on memberships and exceptions.

**Correction applied:** migration `20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1` grants service_role SELECT on companies, audit events, agents and release gates; and SELECT/INSERT/DELETE on memberships and exceptions. No UPDATE/UPSERT privileges were granted. The anon and authenticated grants were unchanged; a post-migration catalogue query reports zero client INSERT/UPDATE/DELETE/TRUNCATE privileges on EHOS tables.

**Probe diagnostic improvement:** Edge Function version 6 separates PostgREST/API failures from a genuinely missing/inactive Exodus row and returns only a safe error class, upstream HTTP status and stage. It does not expose database error text, access tokens or secrets.

**Verification still required:** the migration and function deployment are live, and PostgreSQL privilege checks pass. The real-auth tenant-isolation probe has not yet been rerun after the correction. Keep gate G11 PARTIAL until the founder's AAL2 browser invokes the probe and it returns `ok=true`, all RLS assertions pass, cleanup completes, audit count is unchanged, and independent SQL queries confirm zero temporary users, memberships, exceptions and active leases.


### Tenant test button retry and authorization hardening

- Founder membership is now tracked as a separate browser authorization state and is required alongside AAL2 to enable both protected test buttons.
- The tenant-probe button requires active founder membership at invocation, not merely on initial render.
- The button becomes retryable in the same page only when the server explicitly returns `retryable=true` and `fixtures_created=false`. Network-ambiguous or post-fixture failures remain locked until reviewed; cleanup errors explicitly prohibit retry.
- Tenant probe Edge Function v5 separates transient service-role lookup failures from absent/inactive entities and distinguishes a failed founder-membership query from a missing founder membership.


### Tenant probe v6 cleanup verification

The temporary tenant probe was upgraded to version 6. Exception cleanup now uses the unique run-scoped sentinel descriptions so it can remove a row even where an insert response did not return its generated ID. The probe verifies zero matching exception and membership rows after deletion. Cleanup verification errors or residual rows force the test to fail. The real founder invocation remains outstanding.


### Tenant isolation documentation reconciliation

The deployment manifest now records 17 exact-matched production migrations (144,647 SQL characters) and tenant probe Edge Function v6. The earlier v3/v5 references in the release record were historical notes and have been updated to identify v6 as the current live version. No tenant-isolation PASS is claimed until the real founder AAL2 probe completes successfully.


### Tenant probe v7 Auth-user cleanup recovery

The tenant test now guards against a lost Auth-user creation response. During cleanup it scans up to 10 pages of Supabase Auth users and selects only identities whose temporary-test marker, exact run ID, company scope and synthetic email namespace all match the active probe. Every discovered identity is deleted and checked again through `auth.admin.getUserById`. A bounded-scan failure, user still present or verification error is a cleanup failure, not a PASS. The actual two-identity founder-triggered run is still outstanding.


### Tenant probe v7 recovery of ambiguous Auth user creation

The current deployed probe is version 7. Cleanup searches up to 10 × 1,000 Auth users for identities carrying the exact per-run metadata marker, matching run ID, company scope and synthetic email namespace. This recovers an Auth user if creation committed while the response was lost. It deletes every run-matched user and checks absence via `auth.admin.getUserById`. The scan ceiling or any uncertain cleanup result forces the test to fail. This does not change the requirement for a founder-triggered successful probe before G11 may pass.


## 17. Real-session tenant isolation passed and temporary probe retired — 6 December 2026

Supabase function logs record the founder's Android browser request to `POST /functions/v1/ehos-tenant-isolation-tests` at **2026-12-06 06:58:28.510 UTC (08:58:28.510 SAST)**. It returned HTTP 200 from version 7 with the founder subject, authenticated role, and `totp` + `magiclink` AMR. The founder-supplied result returned `ok=true`, `TENANT_ISOLATION_VERIFIED`, and all 11 assertions true.

Two temporary synthetic AION/PHUNGA operator identities obtained genuine Supabase Auth JWTs without email delivery. Their real Data API sessions proved company-only visibility, membership self-scope, exception company-scope, cross-company denial, founder-only release gates hidden, and the shared group agent registry readable. The test covered those named SELECT/RLS surfaces only; it did not prove every tenant-scoped relation, RPC or write path.

Cleanup reported two Auth users, two memberships and two sentinel exceptions created and removed, no errors, and audit records 2 before/after. Independent SQL verified zero remaining tenant-test users, memberships, sentinel exceptions or task residue; audit chain valid; quickcheck `ok=true`.

After success the Founder Gateway button/runner were removed. Edge Function version 8 is JWT-protected and returns an inert HTTP 410. Its deployed source matches GitHub. Migration `20261206070335_ehos_retire_tenant_probe_revoke_service_role_grants_v1` revoked all temporary probe service-role table grants, dropped the two probe-lock RPCs and dropped `public.commissioning_probe_locks`. Catalog checks confirm service_role SELECT/INSERT/UPDATE/DELETE false on the six affected tables.

**Updated disposition:** tenant isolation PASS for the tested Data API SELECT/RLS surfaces; broader relations and security-sensitive RPC/write paths remain PARTIAL. EHOS remains on commissioning HOLD pending clean migration replay, backup/restore, watchdog, independent security review and workflow-specific legal/compliance review.


## 18. Governed command workflow integration — 6 December 2026

### 18.1 Delivered
The Founder Gateway now provides an authenticated Chief of Staff command workspace with 11 RLS-scoped SELECT projections that were statically compared against the generated public database type file. The four operation RPCs are wired:
- `ehos_create_task` for task intake, with client idempotency token and server-side entity/workspace/agent/kill-switch/AAL2 checks.
- `ehos_add_evidence` for open-task evidence submission; HTTP source URI and SHA-256 are validated; the item remains PENDING.
- `ehos_verify_evidence` for independent evidence review; UI suppresses self-review and the server enforces founder AAL2 and no-self-verification.
- `ehos_decide_approval` for founder decisions; UI requires explicit decision and rationale, filters out self-proposed requests and relies on server-side AAL2/no-self-approval checks.

All mutations are through the existing Postgres RPCs. The browser does not directly mutate EHOS tables. Founder authority state is cleared on sign-out and on loss of session.

### 18.2 Live operational state at deployment
Four entities, 14 specialist role definitions, zero tasks, zero approval requests, zero evidence items, zero exceptions and zero agent runs. The formal database release-gate table has 10 PENDING records. Controls remain global pause ON, integration pause ON, AI execution OFF, governance MFA required ON and test mode ON. No business records or controls were changed by the UI build.

The task-intake form is intentionally held by the two live pause controls. The evidence form is disabled because there are no open tasks. Evidence-review and approval controls have no eligible records. Consequently, the RPC paths are integrated, but positive live workflow writes have not been exercised.

### 18.3 Security and correctness boundaries
- Task creation uses the server's existing idempotency field; the key is preserved across uncertain failures.
- Evidence submission is single-flight in the client, but the underlying evidence RPC has no server idempotency key. A network-ambiguous failure must be reconciled against the evidence register before any retry. A dedicated evidence idempotency migration is a future hardening item before high-volume use.
- Evidence verification and founder approval are distinct operations; evidence submission is not verification, and approval is not inferred from an evidence status.
- The `ai_execution_enabled` control's current task-RPC behaviour is semantically counterintuitive: when true, the RPC rejects task creation with `AI_EXECUTION_NOT_YET_APPROVED`. The UI mirrors that exact server behaviour; no control has been toggled. Correcting the semantic requires a reviewed migration plus revised acceptance assertions.
- The database release-gate register remains all PENDING; GitHub engineering evidence does not update it.

### 18.4 Production status
The frontend commits for task intake, evidence submission, approval desk, independent evidence verification and sign-out state cleanup auto-deployed through Render. The deployment state is verified separately. No live business record, AI provider, payment, customer contact or external integration was invoked. Operational release remains HOLD pending positive isolated workflow tests, broader RPC tenant isolation, evidence idempotency, clean migration replay, backup/restore, watchdog and independent security review.


### 18.5 Task intake retry integrity
A review of the initial client implementation identified an ambiguous-network retry weakness: the idempotency key survived an uncertain response while the user could edit the request form. The client has been hardened to freeze the exact payload together with its key. A retry replays the same payload; explicit PostgreSQL errors clear the key only where the RPC transaction is known to have rolled back. Unknown transport failures preserve the key/payload pair and block edits. This reduces duplicate/mismatched request risk. The pending payload is in page memory only, so closing or refreshing the page during an ambiguous response can still lose the client-side reconciliation context; a server-side request-status resolver is required before high-volume operational use.


## 19. Task lifecycle and founder-review idempotency — 6 December 2026

### 19.1 Task lifecycle UI
The Operations view now reads the task status, objective, assigned role, priority, evidence requirement and timestamps. It offers only FSM-permitted next states through `ehos_transition_task`; the user supplies a reason. `WAITING FOR FOUNDER` and `COMPLETED` are deliberately absent from the generic transitions. Founder-review submission is available only from `IN PROGRESS` or `WAITING FOR REVIEW` and calls `ehos_submit_for_founder`.

### 19.2 Backend duplicate-submission correction
Review identified that the previous submit-for-founder RPC could create a second approval request when a caller retried after losing the first response. Migration `20261206084030_ehos_idempotent_founder_review_submission_v1` added a unique partial index on `(company_id, task_id) WHERE status='PENDING'` and replaced the function with a task-row lock plus same-proposer replay. A different proposer cannot create a competing pending request. Summary, rationale and risk lengths are bounded. The public RPC name and signature are preserved.

### 19.3 Acceptance evidence
The database acceptance suite was extended from 11 to 12 assertions. The new `founder_submission_idempotency` assertion passed. All 12 assertions returned true in a rollback-only SQL harness with a simulated founder claim context; the audit verifier checked 37 records within the test scope and the head matched. This proves the tested database path, not a new real-browser HTTP acceptance run.

Post-test SQL confirmed zero task, approval, evidence, temporary Auth-user and temporary membership residue. The persistent audit chain remained valid with two records. The live kill switches were not changed.

### 19.4 Source archive
The 19th migration SQL file matches the applied Supabase migration-ledger payload byte-for-byte. The archive now contains 19 exact-matched files and 160,675 SQL characters. A clean isolated migration replay remains outstanding.

### 19.5 Production posture
The task FSM and founder-review UI are integrated but have not been exercised on live business records. The live queues remain empty; global and integration pauses remain ON; AI execution OFF; test mode ON; the database release-gate register remains all PENDING. Operational release remains HOLD.


### 19.6 Human-confirmation binding
The client now invalidates the task acknowledgement whenever the company, specialist, priority or instruction changes, and whenever a safety blocker appears. This prevents a stale checkbox state from authorising modified task content after a control transition. A pending ambiguous request remains frozen to its original payload/key pair; it cannot be edited and resubmitted under that same idempotency key.

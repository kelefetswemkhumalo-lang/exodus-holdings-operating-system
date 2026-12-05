# EHOS commissioning evidence — 5 December 2026

## Identity and protected acceptance
- Founder identity `khumzi101@gmail.com`: confirmed.
- Exodus membership: active, role `founder`.
- One verified TOTP factor and one current AAL2 founder session.
- Genuine founder Android browser request to `POST /functions/v1/ehos-acceptance-tests`: HTTP 200.
- Authenticated database RPC `ehos_run_acceptance_tests`: HTTP 200.
- Returned suite: `ok=true`; all 11 assertions true; rollback-only execution; audit chain valid; 37 records checked inside the isolated test scope.
- Post-test state: zero residual tasks, zero temporary acceptance users, two persistent audit records, verified chain head.
- The two persistent events are sequence 1 `EHOS_COMMISSIONING_SELF_TEST` and sequence 2 `EHOS_FOUNDER_MEMBERSHIP_PROVISIONED`. The private head sequence is 2; its hash matches sequence 2. The live audit verifier returns valid=true, head_matches=true, records_checked=2.

## Database
- 31 EHOS public tables with RLS enabled and FORCE RLS.
- 31 read-only RLS policies; no direct client INSERT/UPDATE/DELETE/TRUNCATE grants for anon/authenticated on EHOS tables.
- Four seeded company/entity records: Exodus Holdings, AION, PHUNGA, Future Ventures (template). AURA is absent from the company register and is explicitly flagged in the Portfolio dashboard; no AURA entity was inserted.
- 14 specialist role definitions and 10 governed workflow RPC entry points.
- Foreign-key index diagnostic reports zero unindexed foreign keys.
- Database quickcheck at 19:08:41 UTC: `ok=true`, RLS/schema/privilege/agent/entity/audit checks PASS.
- Active controls: global pause true, integration pause true, AI execution false, governance MFA required true, test mode true.
- Formal `ehos_release_gates` register: 10 records, all PENDING. GitHub evidence is not used to silently promote database records.

## Security and policy review
- The 31 public-table policies are SELECT-only. Company-scoped tables use the company access helper; memberships are self/group-founder; release gates are group-founder-only.
- Group-wide authenticated read policies exist for reference/control tables (`ehos_agents`, `ehos_feature_flags`, `ehos_provider_circuits`, `ehos_roles`, `ehos_system_controls`, `ehos_workflow_steps`, `ehos_workflow_templates`). Current provider-circuit, workflow-template and workflow-step tables have zero rows. Future configuration must not store secrets or tenant-specific information in globally readable tables.
- PostgREST negative schema test: requesting `Content-Profile: private` returned HTTP 406 `PGRST106`; only `public` and `graphql_public` are exposed. The internal `private` schema is not exposed through the Data API.
- Dependency graph uses same-company composite foreign keys for both task references, an advisory transaction lock and recursive cycle detection.
- Audit chain: insert trigger locks the singleton head row `FOR UPDATE`, assigns sequence from the locked head, computes SHA-256, updates the head transactionally, and immutable trigger rejects UPDATE/DELETE. Head table is not readable/updatable by anon/authenticated.
- Supabase security advisor warning `auth_leaked_password_protection` remains open; address before offering password-based sign-in.

## Migration source recovery
- 16 applied migration SQL payloads recovered from the Supabase migration ledger.
- 143,971 SQL characters committed to `supabase/migrations/`.
- All 16 GitHub files retrieved and compared exactly with the corresponding ledger values: **16/16 exact matches**.
- No recovered migration was executed during recovery.
- Clean replay against an isolated disposable database remains outstanding.

## Frontend and hosting
- Render static URL: https://exodus-holdings-operating-system.onrender.com
- Render static deployment is live on the tracked `main` branch; live production HTML independently returned HTTP 200 after the membership guard, dashboard, tenant-test control and documentation changes.
- Live public verification: HTTP 200, `text/html; charset=utf-8`, title `EHOS · Founder Gateway`.
- The page includes the read-only Chief of Staff dashboard (Overview, Portfolio, Workforce, Governance, Operations).
- Portfolio view flags AURA as not provisioned; Governance view shows the actual 10 PENDING database gates and discloses the watchdog/security warnings.
- Dashboard is RLS-scoped, bounded to recent records and contains no direct table mutations or AI execution.
- Unauthenticated browser smoke test: sign-in page visible, authenticated workspace hidden; Global execution PAUSED, Integrations PAUSED, AI execution OFF, budget R0.
- Source-level verification: 19/19 structural/security checks passed in an isolated V8 harness using the exact GitHub source files. Native Node CLI execution and hosted CI were not claimed or enabled.

## Operations readiness
- `pg_cron` and `pg_net` are not installed; `cron.job` and `cron.job_run_details` are absent.
- No periodic watchdog, stale-run recovery or alert schedule is active.
- Backup/restore drill and long-running audit concurrency/tamper tests are not complete.
- Two-company transaction-local RLS simulation passed; separate browser-issued JWT test remains outstanding.

## Interpretation
Founder authentication and the protected browser-to-database acceptance path are proven. The first read-only command dashboard, exact migration-source recovery and several database security boundaries are delivered. EHOS remains on commissioning HOLD; autonomous execution and consequential business workflows remain disabled.


## Final static source verification and backup tooling
- Manual source checks: 20/20 frontend/dashboard/security assertions passed; additional dashboard status pill tests 6/6 passed.
- Generated TypeScript public database types committed at `src/types/database.types.ts` from the live Supabase schema (45,825 characters; schema only, no row data).
- Manual backup script `scripts/backup-db.sh` and restore standard `docs/BACKUP_AND_RESTORE.md` committed under the R0 rule.
- Backup script not executed; no backup artifact created; restore drill not executed. This is deliberately recorded as BLOCKED.
- Supabase Free does not include automatic database backups; manual CLI logical exports are required. Managed Auth/Storage and secrets need separate recovery.


## Free-tier capacity snapshot — 5 December 2026

- Supabase organization plan: Free.
- Database size: 14,571,187 bytes (approximately 14 MB), against the current published 500 MB Free-plan database allowance.
- Private Storage bucket `ehos-web`: one HTML object, 13,130 bytes; bucket is not public.
- Supabase Free project inactivity policy: may pause after seven days of insufficient database activity.
- Render bandwidth metric returned six hourly observations for the sampled 30-day query, totalling approximately 1.16 MB across the returned points. The metric response was sparse and does not establish the complete monthly billing total; monitor the Render Dashboard for authoritative workspace usage.
- No paid overage is authorized.


## Backup role-catalogue decision
- Live PostgreSQL role inventory contains only Supabase-managed roles; no custom EHOS PostgreSQL roles were identified.
- Backup tooling does not export cluster roles or password hashes. Supabase platform roles are provided by the restore target; EHOS business roles/memberships are application-table data and are included in data.sql.


## Two-company RLS isolation simulation — 5 December 2026
- Simulated separate AION and PHUNGA operators inside a single rollback-only transaction.
- Switched to actual PostgreSQL `authenticated` role and set transaction-local JWT subject/claims per synthetic operator.
- AION operator saw only `aion`, its single membership and `RLS_SENTINEL_AION`; could not see `phunga`, the other membership, PHUNGA sentinel or founder release gates.
- PHUNGA operator saw only `phunga`, its single membership and `RLS_SENTINEL_PHUNGA`; could not see `aion`, the other membership, AION sentinel or founder release gates.
- Both saw 14 group-wide agent definitions as intended.
- After rollback: zero test users, memberships, sentinels or tasks; two persistent audit records; chain valid; quickcheck `ok=true`.
- Qualification: this is a database-role simulation, not two independently issued browser JWTs through the real Data API. That test remains outstanding.


## Final repository quality checks
- Dependency-free static verification script executed in an isolated JavaScript harness against the exact current GitHub copies of the HTML, generated database types, backup script and restore runbook: **16/16 checks passed**.
- The dashboard's 10 SELECT query column lists each match the generated Supabase public database type contract.
- Manual backup script passes `bash -n`; Git tree mode is executable `100755`. The dump itself remains unexecuted because the connected environment has no Supabase CLI/Docker runtime.


## Future-object privilege hardening — verified
- Applied migration `20261205195332_ehos_default_privilege_hardening_v1` revokes future `public` table/sequence/function default privileges from `PUBLIC`, `anon` and `authenticated` for objects created by the `postgres` migration owner.
- Catalog verification returned zero matching client default ACL entries; zero current EHOS table DML/TRUNCATE grants and zero column-level client DML grants.
- Database quickcheck remained `ok=true`; 31/31 EHOS RLS and FORCE RLS remained enabled; 31 policies; 14 agents; four entities; two audit records; all execution controls unchanged.

## Temporary tenant-isolation probe v3
- Protected function version 3 is JWT-required and founder-AAL2/Exodus-membership gated.
- Server-side temporary identity creation uses service-role credentials kept only in Edge Function environment; no email is sent.
- Added atomic single-flight lease, bounded/exact-count Data API reads, per-stage cleanup error handling and lease release in `finally`.
- Lease state test: acquire true, competing acquire false, release true, zero remaining locks; audit record count remains two.
- The end-to-end two-identity real-Auth probe remains **not run**. No temporary Auth users, memberships or sentinels have been created by this test.


## Final source and production checks — 5 December 2026
- Static-verification logic: **20/20 assertions passed** in an isolated V8 harness against exact current GitHub source copies. The native Node CLI script itself was not run from a local checkout during this session.
- Production Render URL returned HTTP 200 and serves the current read-only dashboard, corrected founder-membership/AAL2 gate and mobile layout.
- Dashboard query projections: all ten table/column selections match the generated Supabase database type contract; no missing fields were found.
- Final residue check: zero temporary tenant-probe users, memberships, exceptions, lock rows or tasks; two persistent audit records; audit chain valid.
- Current safety controls unchanged: global pause ON, integrations paused, AI execution OFF, governance MFA required, test mode ON, R0 incremental budget.

## Real-session tenant isolation probe — current disposition
- Tenant probe version 7 is active, JWT verification enabled, founder AAL2 and active Exodus membership gated, with run-scoped sentinel cleanup and post-delete verification; deployed source matches the repository exactly.
- It creates two temporary AION/PHUNGA operator Auth identities with confirmed synthetic `@example.invalid` addresses, creates one membership and one sentinel exception per identity, and obtains real Supabase Auth sessions using Admin `generateLink` and `verifyOtp`; no email is sent.
- It tests company, membership, exception and founder-only release-gate visibility through the real Data API using the two separate Auth JWTs. It also verifies the shared agent reference registry remains visible.
- Cleanup is staged in `finally`: delete exceptions, delete memberships, delete Auth users, compare audit counts and release the single-flight lease. The server code reports cleanup errors instead of hiding them.
- Security negative tests: approved origin 204, hostile origin 403, anonymous POST 401.
- Current independent database residue check: zero temporary users, memberships, sentinel exceptions, probe locks or tasks; two persistent audit records.
- **Status: NOT YET RUN WITH THE FOUNDER SESSION.** Do not mark tenant isolation PASS until the founder launches the probe once from the authenticated Founder Gateway and the result plus cleanup is independently checked.


## Deployed Edge Function source parity
- All six active Supabase Edge Function source entrypoints were retrieved from the deployed project and compared to the corresponding GitHub files: **6/6 exact matches**.
- Versions: ehos-app v4 (JWT required), ehos-console v5 (public read-only), ehos-founder-invite-once v2 (JWT required, inert), ehos-quickcheck v3 (public read-only), ehos-acceptance-tests v2 (JWT required), ehos-tenant-isolation-tests v7 (JWT required).
- The real-session tenant-isolation function remains temporary and not yet invoked; retire after successful proof and residue verification.


## Tenant-isolation probe incident — 5 December 2026

The first real-Auth probe stopped before creating test fixtures with `EXODUS_COMPANY_LOOKUP_FAILED`. Live PostgreSQL confirmed the active Exodus row existed. The service_role had BYPASSRLS but lacked table SELECT/INSERT/DELETE privileges on the probe's required EHOS relations. Migration `20261205204732_ehos_tenant_probe_service_role_minimum_grants_v1` grants only the minimum probe permissions; no client write grants and no UPDATE privileges were added. Edge Function v6 adds run-scoped sentinel cleanup with post-delete verification and retains the safe v5 pre-fixture diagnostic contract. Only explicitly pre-fixture failures are retryable. G11 remains PARTIAL pending a successful founder-AAL2 browser rerun and independent cleanup verification.


## Tenant probe v7 and founder UI authorization gate

- Tenant-isolation Edge Function live version: **5**, JWT verification required.
- Pre-fixture service-role errors are explicitly marked retryable only when `fixtures_created=false`; missing entities, existing leases and any post-fixture failure are not retryable by default.
- Founder Gateway tracks active Exodus membership independently and requires it with AAL2 before enabling either protected test.
- In-page retry is enabled only for a server-declared safe preflight failure. Ambiguous network failures and cleanup errors remain blocked.
- G11 stays PARTIAL pending one successful real-founder invocation and zero-residue verification.


## Tenant-probe v6 cleanup hardening

- Live version: **6**, JWT verification required.
- Exception sentinels are deleted by the two exact run-scoped descriptions, not solely by IDs returned from insert requests. This handles ambiguous insert responses.
- The probe then performs exact-count post-delete checks for both sentinels and memberships; any remaining rows or lookup error marks cleanup incomplete and keeps G11 blocked.
- This is source/runtime hardening only. The founder's real-session probe has not yet passed after the grant correction.


## Tenant probe v7 identity-cleanup assurance

The current temporary Edge Function is version **7**. Its cleanup now recovers users created under the unique run ID by scanning a bounded number of Auth user pages for the exact metadata marker and synthetic email namespace. It deletes each matched user and verifies absence through the Supabase Auth Admin API. Any incomplete scan or uncertain deletion keeps the probe failed. The real founder-authenticated isolation run remains pending.


## Tenant probe v7 Auth recovery and deletion verification

The current live tenant-isolation function is version **7**. It recovers temporary Auth users by exact run-scoped metadata if a create response is lost, deletes the run's temporary users and verifies their absence through the Auth Admin API. The scan is bounded to 10 pages of 1,000 users; scan truncation or cleanup uncertainty forces failure. This is commissioning-only code and is to be retired after a successful real-founder run and zero-residue verification.

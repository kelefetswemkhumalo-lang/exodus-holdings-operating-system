# Security remediation proposal — retire unused specialist-standard RPC

**Status:** proposed migration on a stacked review branch; not applied to any database.

## Finding

Supabase currently reports `authenticated_security_definer_function_executable` for `public.ehos_get_specialist_operating_standard()`. Live catalog inspection confirms that the function is `SECURITY DEFINER`, owned by `postgres`, with an empty function search path, and that `authenticated` currently has EXECUTE. The function checks a signed-in Exodus group-founder identity and AAL2 before reading a versioned record from `private.ehos_specialist_operating_standards`.

## Usage and dependency review

- The deployed Founder Gateway HTML checked on 7 December 2026 contains no call to the RPC or reference to its table.
- No database object dependency on the function was found in `pg_depend` beyond its own language/schema dependencies.
- All six Supabase Edge Function deployments marked `ACTIVE` were enumerated and their deployed `index.ts` source inspected. No source contains a reference to the RPC or its private backing table.

| Deployed function | Version | JWT gateway check | Source posture |
|---|---:|---|---|
| `ehos-founder-invite-once` | 2 | Required | Inert HTTP 410; invitation bootstrap retired |
| `ehos-tenant-isolation-tests` | 8 | Required | Retired test endpoint; inert HTTP 410 |
| `ehos-quickcheck` | 4 | Not required | Public minimal health diagnostic only |
| `ehos-app` | 4 | Required | Legacy endpoint; inert HTTP 410 |
| `ehos-acceptance-tests` | 2 | Required | Authenticated founder/AAL2 acceptance wrapper |
| `ehos-console` | 6 | Not required | Public minimal health page only |

The `ACTIVE` deployment label does not mean every function performs an operational workflow: three legacy endpoints intentionally return 410, and the two unauthenticated functions expose only minimal public health responses.

The `ACTIVE` label is a deployment state, not a statement that a function is operationally enabled for business work. As an additional parity check, each deployed `index.ts` was retrieved on 7 December 2026 and compared character-for-character with the corresponding entrypoint on this review branch. All six comparisons were exact:

| Function | Deployed version | `verify_jwt` | Source characters | Repository blob SHA |
|---|---:|---:|---:|---|
| `ehos-quickcheck` | 4 | false | 2,489 | `b4c1dc4646b2cbc93a8e30688f1786a31847c558` |
| `ehos-app` | 4 | true | 459 | `c9eeff9e31e753672f0d36c2d6ba74ab992cc4d6` |
| `ehos-acceptance-tests` | 2 | true | 3,542 | `11a17d9dd34a486e506460d7eca2291c63ecbbdb` |
| `ehos-console` | 6 | false | 5,106 | `13565652a3c408a950837f0cefa7089992d0a781` |
| `ehos-founder-invite-once` | 2 | true | 181 | `457e67d798edf3d720fa62a64dc02c8f99920d0b` |
| `ehos-tenant-isolation-tests` | 8 | true | 1,310 | `3bd50d0411cd7a3f3ce37ac050ea0177db5917ac` |

The repository verifier now adds regression checks for all six entrypoints: no reference to the retired specialist RPC or backing table, no privileged service-role key reference, bounded anonymous health-probe behavior, authenticated identity checks before rollback-only acceptance tests, and inert 410 behavior for retired endpoints. The deployment JWT flags above are live Supabase metadata observations; they are not inferred from source code.
- Database routine definitions, views and RLS policy expressions were searched for RPC references; no caller beyond the function itself was found. The `pg_depend` review found only the function's own language/schema dependencies.
- The available PostgREST log sample does not identify individual API routes: all 333 sampled records expose only the generic path `/` and no HTTP response-status field. It cannot establish whether this RPC was called during the sampled window or whether requests returned 4xx/5xx; do not treat these service logs as evidence that no caller exists.
- The rolling 24-hour PostgreSQL log sample contained 180 records: 21 `ERROR`, 147 `LOG` (146 with SQLSTATE `00000` and one with `08006`), and 12 `WARNING`; no `FATAL` or `PANIC` records appeared. The 21 errors comprised SQLSTATE `42703` (9), `42601` (3), `42809` (3), `42501` (2), `42P01` (2), `42883` (1) and `22023` (1). Error-query prefixes show a mixture of schema/catalog inspection, authorization/acceptance invocations, attempted DDL, and relation/function introspection. Treat these as failed management/test SQL operations requiring query-level triage, not as evidence of a database crash; the sample does not establish that every error was harmless.
- In the same rolling 24-hour sample, 212 Edge gateway records showed 211 HTTP 200 and one HTTP 403; 13 Function Edge records showed 10 HTTP 200 and three HTTP 204; 27 Auth records showed 22 HTTP 200, one HTTP 403 (`bad_jwt`), and four records without a status value. The Edge 403 was `GET /auth/v1/user` at `2026-12-06T20:55:33.646Z`, matching the Auth `bad_jwt` 403 at `2026-12-06T20:55:34.000Z`. There were 333 PostgREST log records, but their available `log_attributes` exposed no HTTP response-status field; therefore this sample cannot support a claim that PostgREST had zero HTTP 4xx/5xx responses. These are log observations, not formal availability or SLO measurements.
- The Auth sequence following the expired-token response included a successful `refresh_token` grant at `2026-12-06T20:55:35Z`, followed by further HTTP 200 Auth events through `20:56:47Z`. This is consistent with successful session refresh and subsequent Auth activity. It does not prove the branch-only Founder Gateway refresh-helper change: that code remains undeployed on `main` and still needs a controlled browser regression.
- The Founder Gateway source and repository code search show no application caller.
- The private backing table has FORCE RLS enabled. A live `has_table_privilege` check across `anon`, `authenticated`, `service_role` and `authenticator` for SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER and PostgreSQL 17's MAINTAIN privilege returned false for all 32 role/privilege pairs (four roles × eight privileges). The separate `private.ehos_audit_chain_head` table was checked against the same eight privileges and four API roles: it is also owned by `postgres`, has RLS and FORCE RLS enabled, and none of those 32 role/privilege combinations is granted. The two Supabase `rls_enabled_no_policy` informational findings correspond to these private tables; they do not indicate that any API role has direct table privileges. The `postgres` role has BYPASSRLS, while the checked API roles do not receive table grants. The private schema exposure setting remains a separate, unresolved API-surface control. The PostgreSQL 17 `has_table_privilege` function documents MAINTAIN as an allowed table-privilege argument, so it is included rather than relying on the seven-privilege list used by older PostgreSQL versions (PostgreSQL Global Development Group, n.d.).

### Separate public health-helper boundary

The public health route is a separate API by design and is not the specialist-standard RPC. Live catalog inspection shows `public.ehos_public_health()` is `SECURITY INVOKER` and delegates to `private.ehos_public_health_internal()`, which is `SECURITY DEFINER` with an empty search path. `anon` currently has `USAGE` on schema `private` and effective `EXECUTE` on that helper; it does not have EXECUTE on `private.ehos_quickcheck_internal()`. A read-only transaction with `SET LOCAL ROLE anon` returned exactly the two-field projection `{"ok":true,"status":"FOUNDATION_HEALTHY"}` from the public route. The detailed internal quickcheck returns additional diagnostic fields, but the public projection does not return those fields.

SQL `current_setting('pgrst.db_schemas', true)` did not expose the active PostgREST `db-schemas` allow-list configuration. A second read-only inspection of `pg_roles.rolconfig` found no explicit `pgrst.db_schemas` override on `authenticator`; this means the effective allow-list is not stored as a manual role override and may be managed through the Supabase Dashboard or the service default. The connected project tools do not expose the Dashboard's Data API > Exposed schemas value. Supabase documents that only schemas added to the exposed-schema list are reachable through PostgREST, and that schema exposure is separate from PostgreSQL grants (Supabase, 2026a; Supabase, 2026b). Therefore this review does **not** certify whether `private` is excluded from direct REST schema routing. If `private` were exposed, `anon` could invoke `private.ehos_public_health_internal()` directly because it has schema USAGE and function EXECUTE; however, that helper's definition returns only the two-field `ok` / `status` projection. `anon` cannot execute `private.ehos_quickcheck_internal()`, which generates the detailed diagnostics. Confirm the Dashboard allow-list before production certification. Direct private-helper REST reachability remains an explicit configuration-verification item.

- During the 7 December review, all 58 production migration payloads were retrieved from `supabase_migrations.schema_migrations.statements[1]` in bounded batches and compared with their corresponding repository files using strict UTF-8-decoded string equality: **58/58 exact matches, zero mismatches**. A persistent digest snapshot is stored in `supabase/migrations/PRODUCTION_LEDGER_SHA256_2026-12-07.md`, with SHA-256 over each ledger payload's UTF-8 bytes. `scripts/verify-static.mjs` has been extended to recalculate each applied migration's character count, UTF-8 byte count and SHA-256 digest offline; full native execution of that verifier remains outstanding. The separate proposed migration is the 59th versioned SQL file and is not included in the production ledger total.
- Effective function-privilege checks show `authenticated`, `postgres` and `supabase_admin` can currently execute the routine; `anon`, `authenticator` and `service_role` cannot. `supabase_admin` is a superuser and `postgres` owns the function. `authenticator` is a member of `authenticated` with SET ROLE enabled and INHERIT disabled, so the post-migration assertion explicitly verifies that the switched-to `authenticated` role has lost EXECUTE.
- A read-only pre-migration preflight evaluated the exact catalog predicates used by the post-migration SQL verifier: function owner `postgres`; `SECURITY DEFINER`; `proconfig @> ARRAY['search_path=""']` true; private backing table `relrowsecurity=true` and `relforcerowsecurity=true`; authenticator membership `set_option=true` and `inherit_option=false`; and owner EXECUTE retained. The observed function ACL is `{postgres=X/postgres,authenticated=X/postgres}`; effective `authenticated` EXECUTE is therefore still true before the proposed REVOKE, as expected. This confirms the verifier preconditions without changing production ACLs.

These observations support retirement of the public API grant for the known application, but they do not prove that no external undocumented consumer exists. Any such consumer will need to be identified before the proposed migration is applied.

## Proposed least-privilege change

The migration `20261207074200_ehos_revoke_unused_specialist_operating_standard_rpc_v1.sql` revokes EXECUTE from `PUBLIC`, `anon` and `authenticated`. It does not drop the function, alter the private payload, modify role definitions, or grant access to another API role. The function owner retains ordinary owner-level control.

The data and SQL function remain available for a future versioned design. Re-exposure requires a documented product consumer, API threat model, tests of founder/AAL2 enforcement, least-privilege execution, and explicit review.

## Verification required before application

1. Verify no undocumented external client depends on this public RPC.
2. Replay the new migration in a disposable database after the 58 applied migrations.
3. Run `scripts/verify-specialist-rpc-revocation.sql` in that disposable database. It checks effective EXECUTE privileges for `anon`, `authenticated`, `service_role` and `authenticator`; owner retention; the SECURITY DEFINER/empty-search-path invariant; and the private table's FORCE RLS and lack of API-role table privileges.
4. Re-run Supabase security advisors and confirm the specific authenticated SECURITY DEFINER finding is removed.
5. Run the native repository verifier and the full clean database rebuild.
6. Review and approve the migration before applying it to production.

**Production disposition:** no migration was applied; no production ACL, data, release gate, control or deployment was changed. The existing R0 policy remains in force.

## References

PostgreSQL Global Development Group (n.d.) *PostgreSQL 17: System Information Functions and Operators*. Available at: https://www.postgresql.org/docs/17/functions-info.html (Accessed: 7 December 2026).

PostgreSQL Global Development Group (n.d.) *PostgreSQL 17: Privileges*. Available at: https://www.postgresql.org/docs/17/ddl-priv.html (Accessed: 7 December 2026).

Supabase (2026a) *Using Custom Schemas*. Updated 3 September 2026. Available at: https://supabase.com/docs/guides/api/using-custom-schemas (Accessed: 7 December 2026).

Supabase (2026b) *Securing your API*. Available at: https://supabase.com/docs/guides/api/securing-your-api (Accessed: 7 December 2026).

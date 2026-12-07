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
- No matching PostgREST log entry appeared in the available recent log window.
- The Founder Gateway source and repository code search show no application caller.
- The private backing table has FORCE RLS enabled. A live `has_table_privilege` check across `anon`, `authenticated`, `service_role` and `authenticator` for SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER and PostgreSQL 17's MAINTAIN privilege returned false for all 32 role/privilege pairs (four roles × eight privileges). The PostgreSQL 17 `has_table_privilege` function documents MAINTAIN as an allowed table-privilege argument, so it is included rather than relying on the seven-privilege list used by older PostgreSQL versions (PostgreSQL Global Development Group, n.d.).

### Separate public health-helper boundary

The public health route is a separate API by design and is not the specialist-standard RPC. Live catalog inspection shows `public.ehos_public_health()` is `SECURITY INVOKER` and delegates to `private.ehos_public_health_internal()`, which is `SECURITY DEFINER` with an empty search path. `anon` currently has `USAGE` on schema `private` and effective `EXECUTE` on that helper; it does not have EXECUTE on `private.ehos_quickcheck_internal()`. A read-only transaction with `SET LOCAL ROLE anon` returned exactly the two-field projection `{"ok":true,"status":"FOUNDATION_HEALTHY"}` from the public route. The detailed internal quickcheck returns additional diagnostic fields, but the public projection does not return those fields.

The supported SQL settings inspection did not expose the project PostgREST `db-schemas` configuration. Consequently, this review does **not** certify whether `private` is excluded from direct REST schema routing; if it were exposed, the private helper current schema usage and EXECUTE privileges would make that helper directly addressable, although its observed output remains limited to `ok` and `status`. Confirm the API exposed-schema allow-list from the Supabase project configuration before production certification. The current public health route is therefore bounded by its output, but direct private-helper REST reachability remains an explicit configuration-verification item.

- During the 7 December review, the 58 applied migration source files were fetched from this branch in four batches and each file's character count was compared with its deployed-state manifest row: **58/58 matched, zero mismatches**. The separate proposed migration is the 59th versioned SQL file and is not included in the production ledger total.
- Effective function-privilege checks show `authenticated`, `postgres` and `supabase_admin` can currently execute the routine; `anon`, `authenticator` and `service_role` cannot. `supabase_admin` is a superuser and `postgres` owns the function. `authenticator` is a member of `authenticated` with `SET ROLE` enabled and `INHERIT` disabled, so the post-migration assertion explicitly verifies that the switched-to `authenticated` role has lost EXECUTE.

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

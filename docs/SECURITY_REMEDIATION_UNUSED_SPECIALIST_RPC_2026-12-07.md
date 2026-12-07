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
- Database routine definitions, views and RLS policy expressions were searched for RPC references; no caller beyond the function itself was found. The `pg_depend` review found only the function's own language/schema dependencies.
- No matching PostgREST log entry appeared in the available recent log window.
- The Founder Gateway source and repository code search show no application caller.
- The private backing table has FORCE RLS enabled. A live `has_table_privilege` check across `anon`, `authenticated`, `service_role` and `authenticator` for SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES and TRIGGER returned false for all 28 role/privilege pairs.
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

# Proposed EHOS service-role table privilege remediation

**Status:** DRAFT — pending migration and regression on the non-production PR #6 branch. No hosted database ACL or default privilege has been changed.

## Verified production finding — EH-SEC-03

The live Supabase PostgreSQL 17.12 catalogue was inspected on 7 December 2026.

- All 33 public `ehos_*` tables are owned by `postgres`.
- Effective `service_role` privileges include `TRUNCATE`, `REFERENCES`, `TRIGGER` and PostgreSQL 17 `MAINTAIN` on all 33 tables.
- The role has no effective `SELECT`, `INSERT`, `UPDATE` or `DELETE` privileges on those EHOS tables.
- The role is non-login and has `BYPASSRLS`; that attribute does not itself confer table privileges.
- The public-schema default privileges for objects created by `postgres` include `service_role=Dxtm` on tables. The inspected global default ACL for `postgres` did not contain these privileges; the grants are schema-specific.
- Earlier migration `20261205195332_ehos_default_privilege_hardening_v1.sql` revoked table/sequence defaults from `anon` and `authenticated`, but did not revoke these four privileges from `service_role`.
- The temporary tenant-probe migrations granted and later revoked selected CRUD privileges. They did not remove the separate destructive/structural default privileges.

This is a verified database-authority finding. It does not, by itself, prove a remotely exploitable application route. The currently reviewed frontend and six Edge Function sources did not demonstrate a route that exposes arbitrary SQL execution as `service_role`.

## Proposed narrow correction

Migration:

`supabase/pending_migrations/20261207120000_ehos_minimise_service_role_table_privileges_v1.sql`

It:

1. Requires the expected `postgres` migration owner and `service_role`.
2. Fails closed unless the known 33 EHOS public tables are present and owned by `postgres`.
3. Stops if service_role has unexpected CRUD access or if a global default grant makes the schema-level correction insufficient.
4. Revokes only `TRUNCATE`, `REFERENCES`, `TRIGGER` and `MAINTAIN` from the 33 existing EHOS tables.
5. Revokes those same privileges from future public tables created by `postgres`.
6. Post-validates the effective privileges and default ACL.
7. Does not grant or revoke SELECT/INSERT/UPDATE/DELETE, alter RLS, change table ownership or modify Supabase-managed schemas.

## Regression coverage

`supabase/tests/ehos_service_role_privilege_regression.sql` and `scripts/assurance/assert-service-role-local-replay.sql` verify:

- PostgreSQL 17 and the expected 61-migration local replay.
- All 33 EHOS public tables remain postgres-owned.
- No effective CRUD, TRUNCATE, REFERENCES, TRIGGER or MAINTAIN privileges remain for service_role on those tables.
- No matching service_role global or public-schema table default remains for postgres.
- A newly created public table owned by postgres does not grant table privileges to service_role, anon or authenticated.
- The temporary table is removed by transaction rollback.

The runner captures the post-migration ACL/default-ACL digest and compares it after each rollback-only regression.

## Validation boundary

The live catalogue inspection is verified. The proposed migration, assertions and regression have not been executed in isolated PostgreSQL 17. They remain unverified until the full 58 → 61 → 58 local replay and rollback run completes.

Do not apply the migration to production until:
- isolated PostgreSQL 17 replay succeeds;
- the regression and rollback checks pass;
- application/service-role dependency tracing is reviewed;
- effective permissions are independently inspected after the migration;
- the release candidate receives the required review and founder approval.

Production posture remains unchanged. All execution controls remain fail-closed and all formal release gates remain PENDING.

## Read-only ACL source audit — 7 December 2026
The live database was re-queried at table, ACL-grantee and default-privilege level:

- EHOS public tables: **33**, all owned by `postgres`; unexpected owners: **0**.
- Effective `service_role` CRUD: **0/33** for SELECT, INSERT, UPDATE and DELETE.
- Effective elevated privileges: **TRUNCATE 33/33; REFERENCES 33/33; TRIGGER 33/33; MAINTAIN 33/33**.
- `aclexplode(relacl)` confirms these four grants are direct ACL entries for `service_role` on all 33 tables, not merely inherited from another application role.
- `postgres` has **0** matching global table default privileges for `service_role`, and **4** matching schema-specific default entries in `public` (one for each elevated privilege).

These observations support the proposed narrow table-level and schema-specific `ALTER DEFAULT PRIVILEGES ... REVOKE` statements. They do not prove the post-migration state or future-table probe; the isolated PostgreSQL 17 migration and rollback regression remains required. No production ACL or default privilege was changed.
## References

PostgreSQL Global Development Group (2026a) *PostgreSQL 17 Documentation: 5.8 Privileges*. Available at: https://www.postgresql.org/docs/17/ddl-priv.html (Accessed: 7 December 2026).

PostgreSQL Global Development Group (2026b) *PostgreSQL 17 Documentation: ALTER DEFAULT PRIVILEGES*. Available at: https://www.postgresql.org/docs/17/sql-alterdefaultprivileges.html (Accessed: 7 December 2026).

The PostgreSQL 17 reference defines table privileges including TRUNCATE, REFERENCES, TRIGGER and MAINTAIN. It also specifies that schema-specific default privileges add to global defaults, so a schema-scoped REVOKE cannot undo a global GRANT. The migration's global-default preflight is therefore a material safety condition, not a cosmetic assertion.

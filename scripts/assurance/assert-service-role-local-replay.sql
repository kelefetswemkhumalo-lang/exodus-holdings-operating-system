-- Local-only assertions for EH-SEC-03 after the three pending security migrations.
DO $ehos_service_role_local_replay$
DECLARE
  v_migrations integer;
  v_tables integer;
  v_wrong_owners integer;
  v_effective_privileges integer;
  v_default_privileges integer;
  v_global_default_privileges integer;
BEGIN
  IF current_setting('server_version_num')::integer / 10000 <> 17 THEN
    RAISE EXCEPTION 'FAIL: expected PostgreSQL 17';
  END IF;

  SELECT count(*) INTO v_migrations
  FROM supabase_migrations.schema_migrations
  WHERE version ~ '^[0-9]{14}$';
  IF v_migrations <> 61 THEN
    RAISE EXCEPTION 'FAIL: expected 61 migration records after three pending security migrations, got %', v_migrations;
  END IF;

  SELECT count(*) INTO v_tables
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND left(c.relname, 5) = 'ehos_'
    AND c.relkind IN ('r', 'p');
  IF v_tables <> 33 THEN
    RAISE EXCEPTION 'FAIL: expected 33 EHOS public tables, got %', v_tables;
  END IF;

  SELECT count(*) INTO v_wrong_owners
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND left(c.relname, 5) = 'ehos_'
    AND c.relkind IN ('r', 'p')
    AND c.relowner <> 'postgres'::regrole;
  IF v_wrong_owners <> 0 THEN
    RAISE EXCEPTION 'FAIL: % EHOS tables are not owned by postgres', v_wrong_owners;
  END IF;

  SELECT count(*) INTO v_effective_privileges
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND left(c.relname, 5) = 'ehos_'
    AND c.relkind IN ('r', 'p')
    AND (
      has_table_privilege('service_role', c.oid, 'SELECT')
      OR has_table_privilege('service_role', c.oid, 'INSERT')
      OR has_table_privilege('service_role', c.oid, 'UPDATE')
      OR has_table_privilege('service_role', c.oid, 'DELETE')
      OR has_table_privilege('service_role', c.oid, 'TRUNCATE')
      OR has_table_privilege('service_role', c.oid, 'REFERENCES')
      OR has_table_privilege('service_role', c.oid, 'TRIGGER')
      OR has_table_privilege('service_role', c.oid, 'MAINTAIN')
    );
  IF v_effective_privileges <> 0 THEN
    RAISE EXCEPTION 'FAIL: service_role has % effective table privileges across EHOS public tables', v_effective_privileges;
  END IF;

  SELECT count(*) INTO v_default_privileges
  FROM pg_catalog.pg_default_acl d
  JOIN pg_catalog.pg_namespace n ON n.oid = d.defaclnamespace
  CROSS JOIN LATERAL pg_catalog.aclexplode(d.defaclacl) a
  WHERE d.defaclrole = 'postgres'::regrole
    AND n.nspname = 'public'
    AND d.defaclobjtype = 'r'
    AND a.grantee = 'service_role'::regrole
    AND a.privilege_type IN ('TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN');
  IF v_default_privileges <> 0 THEN
    RAISE EXCEPTION 'FAIL: postgres public-table defaults still grant destructive/structural privileges to service_role';
  END IF;

  SELECT count(*) INTO v_global_default_privileges
  FROM pg_catalog.pg_default_acl d
  CROSS JOIN LATERAL pg_catalog.aclexplode(d.defaclacl) a
  WHERE d.defaclrole = 'postgres'::regrole
    AND d.defaclobjtype = 'r'
    AND d.defaclnamespace = 0
    AND a.grantee = 'service_role'::regrole
    AND a.privilege_type IN ('TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN');
  IF v_global_default_privileges <> 0 THEN
    RAISE EXCEPTION 'FAIL: postgres global table defaults grant prohibited privileges to service_role';
  END IF;
END;
$ehos_service_role_local_replay$;

SELECT
  'PASS' AS result,
  current_setting('server_version') AS postgres_version,
  61 AS migration_count,
  33 AS EHOS_public_tables,
  'service_role has no effective CRUD, TRUNCATE, REFERENCES, TRIGGER or MAINTAIN privilege on EHOS tables; postgres public-table defaults are least-privilege' AS verification;

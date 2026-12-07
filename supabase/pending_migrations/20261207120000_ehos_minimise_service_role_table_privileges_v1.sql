-- EH-SEC-03: remove unnecessary destructive/structural privileges from service_role.
-- Scope: the 33 existing EHOS public tables and future public tables created by postgres.
-- This migration deliberately preserves all existing CRUD privileges (none are expected).

DO $service_role_acl_preflight$
DECLARE
  v_ehos_tables integer;
  v_wrong_owners integer;
  v_unexpected_crud integer;
  v_global_default_privileges integer;
BEGIN
  IF current_user <> 'postgres' THEN
    RAISE EXCEPTION 'EH-SEC-03 requires the postgres migration owner; current_user=%', current_user;
  END IF;

  IF to_regrole('service_role') IS NULL THEN
    RAISE EXCEPTION 'EH-SEC-03 preflight failed: service_role does not exist';
  END IF;

  SELECT count(*) INTO v_ehos_tables
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND left(c.relname, 5) = 'ehos_'
    AND c.relkind IN ('r', 'p');

  IF v_ehos_tables <> 33 THEN
    RAISE EXCEPTION 'EH-SEC-03 scope changed: expected 33 EHOS public tables, found %; inspect before remediation', v_ehos_tables;
  END IF;

  SELECT count(*) INTO v_wrong_owners
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND left(c.relname, 5) = 'ehos_'
    AND c.relkind IN ('r', 'p')
    AND c.relowner <> 'postgres'::regrole;

  IF v_wrong_owners <> 0 THEN
    RAISE EXCEPTION 'EH-SEC-03 preflight failed: % EHOS tables are not owned by postgres', v_wrong_owners;
  END IF;

  SELECT count(*) INTO v_unexpected_crud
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
    );

  IF v_unexpected_crud <> 0 THEN
    RAISE EXCEPTION 'EH-SEC-03 preflight stopped: service_role has unexpected CRUD access on % EHOS tables; trace dependencies before changing grants', v_unexpected_crud;
  END IF;

  -- A per-schema REVOKE cannot cancel a global default grant. Fail closed if
  -- the inspected PostgreSQL owner has acquired such a global grant later.
  SELECT count(*) INTO v_global_default_privileges
  FROM pg_catalog.pg_default_acl d
  CROSS JOIN LATERAL pg_catalog.aclexplode(d.defaclacl) a
  WHERE d.defaclrole = 'postgres'::regrole
    AND d.defaclobjtype = 'r'
    AND d.defaclnamespace = 0
    AND a.grantee = 'service_role'::regrole
    AND a.privilege_type IN ('TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN');

  IF v_global_default_privileges <> 0 THEN
    RAISE EXCEPTION 'EH-SEC-03 preflight stopped: postgres has global service_role table defaults; a separately scoped remediation is required';
  END IF;
END;
$service_role_acl_preflight$;

DO $service_role_acl_revoke$
DECLARE
  v_table record;
BEGIN
  FOR v_table IN
    SELECT c.relname
    FROM pg_catalog.pg_class c
    JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND left(c.relname, 5) = 'ehos_'
      AND c.relkind IN ('r', 'p')
    ORDER BY c.relname
  LOOP
    EXECUTE format(
      'REVOKE TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE %I.%I FROM service_role',
      'public',
      v_table.relname
    );
  END LOOP;
END;
$service_role_acl_revoke$;

-- Prevent the same unnecessary privileges from being inherited by future
-- public tables created by the postgres migration owner.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLES FROM service_role;

DO $service_role_acl_postflight$
DECLARE
  v_remaining_privileges integer;
  v_default_privileges integer;
  v_crud_privileges integer;
BEGIN
  SELECT count(*) INTO v_remaining_privileges
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND left(c.relname, 5) = 'ehos_'
    AND c.relkind IN ('r', 'p')
    AND (
      has_table_privilege('service_role', c.oid, 'TRUNCATE')
      OR has_table_privilege('service_role', c.oid, 'REFERENCES')
      OR has_table_privilege('service_role', c.oid, 'TRIGGER')
      OR has_table_privilege('service_role', c.oid, 'MAINTAIN')
    );

  IF v_remaining_privileges <> 0 THEN
    RAISE EXCEPTION 'EH-SEC-03 postflight failed: service_role retains prohibited effective privileges on % EHOS tables', v_remaining_privileges;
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
    RAISE EXCEPTION 'EH-SEC-03 postflight failed: postgres public-table defaults still grant prohibited service_role privileges';
  END IF;

  SELECT count(*) INTO v_crud_privileges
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
    );

  IF v_crud_privileges <> 0 THEN
    RAISE EXCEPTION 'EH-SEC-03 postflight failed: unexpected CRUD privileges detected on % EHOS tables', v_crud_privileges;
  END IF;
END;
$service_role_acl_postflight$;

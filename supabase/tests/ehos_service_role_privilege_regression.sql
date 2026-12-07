-- Rollback-only regression for EH-SEC-03. Run only in isolated PostgreSQL 17.
\set ON_ERROR_STOP on
BEGIN;

DO $ehos_service_role_privilege_regression$
DECLARE
  v_tables integer;
  v_wrong_owners integer;
  v_effective_privileges integer;
  v_default_privileges integer;
  v_probe_oid oid;
  v_privilege text;
BEGIN
  IF current_setting('server_version_num')::integer / 10000 <> 17 THEN
    RAISE EXCEPTION 'FAIL: service-role regression requires PostgreSQL 17';
  END IF;

  IF current_user <> 'postgres' THEN
    RAISE EXCEPTION 'FAIL: run regression as postgres; current_user=%', current_user;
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
    RAISE EXCEPTION 'FAIL: % EHOS tables have unexpected owners', v_wrong_owners;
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
    RAISE EXCEPTION 'FAIL: service_role retains % effective privileges on EHOS tables', v_effective_privileges;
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
    RAISE EXCEPTION 'FAIL: future public tables inherit prohibited service_role privileges';
  END IF;

  IF to_regclass('public.ehos_service_role_acl_probe_20261207') IS NOT NULL THEN
    RAISE EXCEPTION 'FAIL: temporary ACL probe relation already exists';
  END IF;

  EXECUTE 'CREATE TABLE public.ehos_service_role_acl_probe_20261207 (id bigint PRIMARY KEY)';
  v_probe_oid := to_regclass('public.ehos_service_role_acl_probe_20261207');

  FOREACH v_privilege IN ARRAY ARRAY[
    'SELECT', 'INSERT', 'UPDATE', 'DELETE',
    'TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN'
  ]
  LOOP
    IF has_table_privilege('service_role', v_probe_oid, v_privilege) THEN
      RAISE EXCEPTION 'FAIL: service_role inherited % on a newly created public table', v_privilege;
    END IF;

    IF has_table_privilege('anon', v_probe_oid, v_privilege) THEN
      RAISE EXCEPTION 'FAIL: anon inherited % on a newly created postgres-owned public table', v_privilege;
    END IF;

    IF has_table_privilege('authenticated', v_probe_oid, v_privilege) THEN
      RAISE EXCEPTION 'FAIL: authenticated inherited % on a newly created postgres-owned public table', v_privilege;
    END IF;
  END LOOP;

  RAISE NOTICE 'PASS: 33 existing EHOS tables have no effective service_role table privileges';
  RAISE NOTICE 'PASS: postgres public-table defaults do not grant prohibited service_role privileges';
  RAISE NOTICE 'PASS: newly created public table grants no table privilege to service_role, anon or authenticated';
END;
$ehos_service_role_privilege_regression$;

ROLLBACK;

DO $ehos_service_role_probe_rollback$
BEGIN
  IF to_regclass('public.ehos_service_role_acl_probe_20261207') IS NOT NULL THEN
    RAISE EXCEPTION 'FAIL: rollback-only service-role ACL probe relation persisted';
  END IF;
END;
$ehos_service_role_probe_rollback$;

SELECT 'PASS' AS result,
       'Service-role privileges are least-privilege on existing EHOS tables and newly created postgres-owned public tables; probe DDL rolled back' AS verification;

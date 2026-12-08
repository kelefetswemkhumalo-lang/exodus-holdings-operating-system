-- Run only after the 58 production migrations and the proposed RPC revocation
-- migration have been replayed in a disposable database.
-- Read-only assertion: no tables, privileges, settings or records are modified.
DO $ehos_specialist_rpc_revocation_assertions$
DECLARE
  v_function_oid oid;
  v_role text;
  v_privilege text;
  v_api_roles text[] := ARRAY['anon', 'authenticated', 'service_role', 'authenticator'];
  v_table_privileges text[] := ARRAY[
    'SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER', 'MAINTAIN'
  ];
BEGIN
  v_function_oid := to_regprocedure(
    'public.ehos_get_specialist_operating_standard()'
  )::oid;

  IF v_function_oid IS NULL THEN
    RAISE EXCEPTION 'FAIL: specialist operating-standard function is missing';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_proc AS p
    JOIN pg_catalog.pg_roles AS r ON r.oid = p.proowner
    WHERE p.oid = v_function_oid
      AND p.prosecdef
      AND r.rolname = 'postgres'
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'FAIL: function owner, SECURITY DEFINER or empty search_path invariant changed';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_auth_members AS m
    JOIN pg_catalog.pg_roles AS granted_role ON granted_role.oid = m.roleid
    JOIN pg_catalog.pg_roles AS member_role ON member_role.oid = m.member
    WHERE member_role.rolname = 'authenticator'
      AND granted_role.rolname = 'authenticated'
      AND m.set_option
      AND NOT m.inherit_option
  ) THEN
    RAISE EXCEPTION 'FAIL: authenticator-to-authenticated SET ROLE path changed';
  END IF;

  FOREACH v_role IN ARRAY v_api_roles LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = v_role
    ) THEN
      RAISE EXCEPTION 'FAIL: expected role % does not exist', v_role;
    END IF;

    IF pg_catalog.has_function_privilege(v_role, v_function_oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'FAIL: role % still has effective EXECUTE on specialist RPC', v_role;
    END IF;
  END LOOP;

  IF NOT pg_catalog.has_function_privilege('postgres', v_function_oid, 'EXECUTE') THEN
    RAISE EXCEPTION 'FAIL: function owner lost EXECUTE privilege';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_class AS c
    JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
    WHERE n.nspname = 'private'
      AND c.relname = 'ehos_specialist_operating_standards'
      AND c.relkind IN ('r', 'p')
      AND c.relrowsecurity
      AND c.relforcerowsecurity
  ) THEN
    RAISE EXCEPTION 'FAIL: private operating-standard table or FORCE RLS invariant missing';
  END IF;

  FOREACH v_role IN ARRAY v_api_roles LOOP
    FOREACH v_privilege IN ARRAY v_table_privileges LOOP
      IF pg_catalog.has_table_privilege(
        v_role,
        'private.ehos_specialist_operating_standards',
        v_privilege
      ) THEN
        RAISE EXCEPTION 'FAIL: role % has effective % on private operating-standard table',
          v_role, v_privilege;
      END IF;
    END LOOP;
  END LOOP;
END;
$ehos_specialist_rpc_revocation_assertions$;

SELECT
  'PASS'::text AS result,
  'RPC execution denied to API roles; owner retained; private table remains FORCE RLS with no API-role table privileges'::text AS verification;

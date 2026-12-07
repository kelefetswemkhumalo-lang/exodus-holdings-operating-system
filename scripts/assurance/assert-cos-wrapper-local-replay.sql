-- Local-only assertion for the Chief of Staff wrapper privilege correction.
DO $ehos_cos_wrapper_local_replay$
DECLARE
  v_helpers integer;
  v_wrappers integer;
  v_migrations integer;
BEGIN
  IF current_setting('server_version_num')::integer / 10000 <> 17 THEN
    RAISE EXCEPTION 'FAIL: expected PostgreSQL 17';
  END IF;
  SELECT count(*) INTO v_migrations
  FROM supabase_migrations.schema_migrations
  WHERE version ~ '^[0-9]{14}$';
  IF v_migrations <> 61 THEN
    RAISE EXCEPTION 'FAIL: expected 61 migration records after all three pending migrations, got %',v_migrations;
  END IF;

  SELECT count(*) INTO v_helpers
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='private'
    AND (
      p.oid::regprocedure::text='private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text)'
      OR p.oid::regprocedure::text='private.ehos_founder_review_manual_result_internal(uuid,text,text)'
      OR p.oid::regprocedure::text='private.ehos_release_ready_chief_of_staff_tasks_internal(uuid)'
    )
    AND p.proowner='postgres'::regrole
    AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=""']::text[]
    AND position('private.ehos_is_group_founder()' in lower(pg_catalog.pg_get_functiondef(p.oid)))>0
    AND position('private.ehos_mfa_satisfied()' in lower(pg_catalog.pg_get_functiondef(p.oid)))>0
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('service_role',p.oid,'EXECUTE')
    AND NOT EXISTS (
      SELECT 1 FROM pg_catalog.aclexplode(coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))) acl
      WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE'
    );

  SELECT count(*) INTO v_wrappers
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND (
      p.oid::regprocedure::text='ehos_accept_chief_of_staff_plan(uuid,jsonb,text)'
      OR p.oid::regprocedure::text='ehos_founder_review_manual_result(uuid,text,text)'
      OR p.oid::regprocedure::text='ehos_release_ready_chief_of_staff_tasks(uuid)'
    )
    AND NOT p.prosecdef
    AND p.proconfig @> ARRAY['search_path=""']::text[]
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('service_role',p.oid,'EXECUTE')
    AND NOT EXISTS (
      SELECT 1 FROM pg_catalog.aclexplode(coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))) acl
      WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE'
    );

  IF v_helpers<>3 OR v_wrappers<>3 THEN
    RAISE EXCEPTION 'FAIL: expected 3 authenticated-only private helpers and 3 authenticated-only invoker wrappers; got % and %',v_helpers,v_wrappers;
  END IF;
END
$ehos_cos_wrapper_local_replay$;

SELECT 'PASS' AS result,
       (SELECT count(*) FROM supabase_migrations.schema_migrations WHERE version ~ '^[0-9]{14}$') AS migration_count,
       'Private helpers are SECURITY DEFINER, postgres-owned, founder/AAL2 guarded and authenticated-only; public wrappers remain SECURITY INVOKER and authenticated-only' AS verification;

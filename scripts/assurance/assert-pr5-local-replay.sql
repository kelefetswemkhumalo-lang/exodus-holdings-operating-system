-- Local-only PR #5 migration replay assertions.
-- Expected only after the 58-migration baseline and all three pending security migrations.
DO $ehos_pr5_local_replay$
DECLARE
  v_major integer;
  v_migrations integer;
  v_functions integer;
  v_exodus integer;
  v_workspace integer;
  v_mfa boolean;
BEGIN
  v_major := current_setting('server_version_num')::integer / 10000;
  IF v_major <> 17 THEN
    RAISE EXCEPTION 'FAIL: expected PostgreSQL 17, got %', v_major;
  END IF;

  SELECT count(*) INTO v_migrations
  FROM supabase_migrations.schema_migrations
  WHERE version ~ '^[0-9]{14}$';
  IF v_migrations <> 61 THEN
    RAISE EXCEPTION 'FAIL: expected 61 migration records, got %', v_migrations;
  END IF;

  SELECT count(*) INTO v_exodus
  FROM public.ehos_companies
  WHERE slug='exodus' AND is_active;
  IF v_exodus < 1 THEN
    RAISE EXCEPTION 'FAIL: active Exodus company fixture missing';
  END IF;

  SELECT count(*) INTO v_workspace
  FROM public.ehos_workspaces w
  JOIN public.ehos_companies c ON c.id=w.company_id
  WHERE c.slug='exodus' AND w.slug='default' AND w.status='ACTIVE';
  IF v_workspace < 1 THEN
    RAISE EXCEPTION 'FAIL: active default Exodus workspace fixture missing';
  END IF;

  SELECT enabled INTO v_mfa
  FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';
  IF v_mfa IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'FAIL: require_mfa_for_governance must be true in the local fixture';
  END IF;

  SELECT count(*) INTO v_functions
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='private'
    AND (
      (p.proname='ehos_add_evidence_internal'
       AND p.oid::regprocedure::text='private.ehos_add_evidence_internal(uuid,text,text,text,text)')
      OR
      (p.proname='ehos_add_task_dependency_internal'
       AND p.oid::regprocedure::text='private.ehos_add_task_dependency_internal(uuid,uuid)')
    )
    AND p.proowner='postgres'::regrole
    AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=""']::text[]
    AND p.prorettype='jsonb'::regtype
    AND position('require_mfa_for_governance' in lower(pg_catalog.pg_get_functiondef(p.oid))) > 0
    AND position('is distinct from false' in lower(pg_catalog.pg_get_functiondef(p.oid))) > 0
    AND position('mfa_aal2_required' in lower(pg_catalog.pg_get_functiondef(p.oid))) > 0
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT EXISTS (
      SELECT 1
      FROM pg_catalog.aclexplode(
        coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))
      ) acl
      WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE'
    );

  IF v_functions <> 2 THEN
    RAISE EXCEPTION 'FAIL: expected both MFA-hardened function definitions and ACLs, got %', v_functions;
  END IF;
END;
$ehos_pr5_local_replay$;

SELECT
  'PASS' AS result,
  current_setting('server_version') AS postgres_version,
  (SELECT count(*) FROM supabase_migrations.schema_migrations WHERE version ~ '^[0-9]{14}$') AS migration_count,
  (SELECT count(*) FROM public.ehos_companies WHERE slug='exodus' AND is_active) AS active_exodus_count,
  (SELECT count(*) FROM public.ehos_workspaces w JOIN public.ehos_companies c ON c.id=w.company_id WHERE c.slug='exodus' AND w.slug='default' AND w.status='ACTIVE') AS active_default_workspace_count,
  'Both evidence and dependency internals are SECURITY DEFINER, owner postgres, empty search_path, MFA-gated and authenticated-executable' AS verification;

-- Restore the authenticated execution path required by existing SECURITY INVOKER wrappers.
-- The internal SECURITY DEFINER functions retain founder and AAL2 guards.
BEGIN;
DO $preflight$
DECLARE v_internal_count integer; v_wrapper_count integer;
BEGIN
  SELECT count(*) INTO v_internal_count
  FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='private'
    AND ((p.proname='ehos_accept_chief_of_staff_plan_internal' AND p.oid::regprocedure::text='private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text)')
      OR (p.proname='ehos_founder_review_manual_result_internal' AND p.oid::regprocedure::text='private.ehos_founder_review_manual_result_internal(uuid,text,text)')
      OR (p.proname='ehos_release_ready_chief_of_staff_tasks_internal' AND p.oid::regprocedure::text='private.ehos_release_ready_chief_of_staff_tasks_internal(uuid)'))
    AND p.proowner='postgres'::regrole AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=""']::text[]
    AND position('auth.uid()' in lower(pg_catalog.pg_get_functiondef(p.oid)))>0
    AND position('private.ehos_is_group_founder()' in lower(pg_catalog.pg_get_functiondef(p.oid)))>0
    AND position('private.ehos_mfa_satisfied()' in lower(pg_catalog.pg_get_functiondef(p.oid)))>0;
  IF v_internal_count<>3 THEN RAISE EXCEPTION 'COS_EXECUTE_FIX_PREFLIGHT_FAILED: internal helpers %/3',v_internal_count; END IF;

  SELECT count(*) INTO v_wrapper_count
  FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND ((p.proname='ehos_accept_chief_of_staff_plan' AND p.oid::regprocedure::text='ehos_accept_chief_of_staff_plan(uuid,jsonb,text)')
      OR (p.proname='ehos_founder_review_manual_result' AND p.oid::regprocedure::text='ehos_founder_review_manual_result(uuid,text,text)')
      OR (p.proname='ehos_release_ready_chief_of_staff_tasks' AND p.oid::regprocedure::text='ehos_release_ready_chief_of_staff_tasks(uuid)'))
    AND NOT p.prosecdef AND p.proconfig @> ARRAY['search_path=""']::text[]
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('service_role',p.oid,'EXECUTE')
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.aclexplode(coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))) acl WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE');
  IF v_wrapper_count<>3 THEN RAISE EXCEPTION 'COS_EXECUTE_FIX_PREFLIGHT_FAILED: invoker wrappers %/3',v_wrapper_count; END IF;
  IF NOT pg_catalog.has_schema_privilege('authenticated','private','USAGE') THEN RAISE EXCEPTION 'COS_EXECUTE_FIX_PREFLIGHT_FAILED: authenticated lacks private USAGE'; END IF;
END;
$preflight$;

REVOKE ALL ON FUNCTION private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION private.ehos_founder_review_manual_result_internal(uuid,text,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION private.ehos_release_ready_chief_of_staff_tasks_internal(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.ehos_founder_review_manual_result_internal(uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION private.ehos_release_ready_chief_of_staff_tasks_internal(uuid) TO authenticated;

DO $postflight$
DECLARE v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='private'
    AND (p.oid::regprocedure::text='private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text)'
      OR p.oid::regprocedure::text='private.ehos_founder_review_manual_result_internal(uuid,text,text)'
      OR p.oid::regprocedure::text='private.ehos_release_ready_chief_of_staff_tasks_internal(uuid)')
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('service_role',p.oid,'EXECUTE')
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.aclexplode(coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))) acl WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE');
  IF v_count<>3 THEN RAISE EXCEPTION 'COS_EXECUTE_FIX_POSTFLIGHT_FAILED: helper privilege count %/3',v_count; END IF;
END;
$postflight$;
COMMIT;

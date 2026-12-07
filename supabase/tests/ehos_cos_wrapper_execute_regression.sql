-- EHOS Chief of Staff public-wrapper/private-helper EXECUTE regression.
-- Synthetic founder claims are transaction-local; this is not signed-JWT HTTP.
-- All Auth/membership fixtures and test rows are rolled back. Never COMMIT.

BEGIN;

CREATE TEMP TABLE ehos_cos_wrapper_probe (
  check_name text PRIMARY KEY,
  result text NOT NULL,
  observed text NOT NULL
) ON COMMIT DROP;

CREATE TEMP TABLE ehos_cos_wrapper_fixture (
  user_id uuid PRIMARY KEY,
  company_id uuid NOT NULL
) ON COMMIT DROP;

DO $fixture$
DECLARE
  v_user uuid := gen_random_uuid();
  v_company uuid;
BEGIN
  SELECT id INTO v_company
  FROM public.ehos_companies
  WHERE slug='exodus' AND is_active
  LIMIT 1;

  IF v_company IS NULL THEN
    RAISE EXCEPTION 'TEST_FIXTURE_MISSING_EXODUS_COMPANY';
  END IF;

  INSERT INTO auth.users(id,aud,role,email,created_at,updated_at)
  VALUES (
    v_user,'authenticated','authenticated',
    'ehos-cos-wrapper-'||v_user::text||'@example.invalid',
    pg_catalog.clock_timestamp(),pg_catalog.clock_timestamp()
  );

  INSERT INTO public.ehos_memberships(company_id,user_id,role_code,is_active)
  VALUES(v_company,v_user,'founder',true);

  INSERT INTO pg_temp.ehos_cos_wrapper_fixture(user_id,company_id)
  VALUES(v_user,v_company);
END
$fixture$;

GRANT SELECT ON ehos_cos_wrapper_fixture TO authenticated;
GRANT INSERT ON ehos_cos_wrapper_probe TO authenticated;

SELECT set_config(
  'request.jwt.claim.sub',
  (SELECT user_id::text FROM pg_temp.ehos_cos_wrapper_fixture),
  true
);
SELECT set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub',(SELECT user_id::text FROM pg_temp.ehos_cos_wrapper_fixture),
    'role','authenticated',
    'aal','aal1'
  )::text,
  true
);

SET LOCAL ROLE authenticated;

DO $aal1$
DECLARE
  v_message text;
BEGIN
  BEGIN
    PERFORM public.ehos_accept_chief_of_staff_plan(NULL::uuid,NULL::jsonb,'probe');
    RAISE EXCEPTION 'PROBE_PLAN_ACCEPTANCE_RETURNED_WITH_AAL1';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN
      RAISE EXCEPTION 'PLAN_ACCEPTANCE_DID_NOT_REACH_MFA_GUARD: %',v_message;
    END IF;
  END;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AAL1_PLAN_ACCEPTANCE_REACHED_MFA_GUARD','PASS',v_message);

  BEGIN
    PERFORM public.ehos_founder_review_manual_result(NULL::uuid,'REJECT','probe');
    RAISE EXCEPTION 'PROBE_FOUNDER_REVIEW_RETURNED_WITH_AAL1';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN
      RAISE EXCEPTION 'FOUNDER_REVIEW_DID_NOT_REACH_MFA_GUARD: %',v_message;
    END IF;
  END;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AAL1_FOUNDER_REVIEW_REACHED_MFA_GUARD','PASS',v_message);

  BEGIN
    PERFORM public.ehos_release_ready_chief_of_staff_tasks(NULL::uuid);
    RAISE EXCEPTION 'PROBE_TASK_RELEASE_RETURNED_WITH_AAL1';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN
      RAISE EXCEPTION 'TASK_RELEASE_DID_NOT_REACH_MFA_GUARD: %',v_message;
    END IF;
  END;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AAL1_TASK_RELEASE_REACHED_MFA_GUARD','PASS',v_message);
END
$aal1$;

RESET ROLE;

SELECT set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub',(SELECT user_id::text FROM pg_temp.ehos_cos_wrapper_fixture),
    'role','authenticated',
    'aal','aal2'
  )::text,
  true
);

SET LOCAL ROLE authenticated;

DO $aal2$
DECLARE
  v_message text;
BEGIN
  BEGIN
    PERFORM public.ehos_accept_chief_of_staff_plan(NULL::uuid,NULL::jsonb,'probe');
    RAISE EXCEPTION 'PROBE_PLAN_ACCEPTANCE_RETURNED_WITH_INVALID_INPUT';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'VALID_CHIEF_OF_STAFF_PLAN_AND_FOUNDER_RATIONALE_REQUIRED' THEN
      RAISE EXCEPTION 'PLAN_ACCEPTANCE_DID_NOT_REACH_INPUT_GUARD: %',v_message;
    END IF;
  END;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AAL2_PLAN_ACCEPTANCE_REACHED_INPUT_GUARD','PASS',v_message);

  BEGIN
    PERFORM public.ehos_founder_review_manual_result(NULL::uuid,'REJECT','probe');
    RAISE EXCEPTION 'PROBE_FOUNDER_REVIEW_RETURNED_WITH_INVALID_INPUT';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'VALID_MANUAL_RUN_DECISION_AND_RATIONALE_REQUIRED' THEN
      RAISE EXCEPTION 'FOUNDER_REVIEW_DID_NOT_REACH_INPUT_GUARD: %',v_message;
    END IF;
  END;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AAL2_FOUNDER_REVIEW_REACHED_INPUT_GUARD','PASS',v_message);

  BEGIN
    PERFORM public.ehos_release_ready_chief_of_staff_tasks(NULL::uuid);
    RAISE EXCEPTION 'PROBE_TASK_RELEASE_RETURNED_WITH_INVALID_INPUT';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'PLAN_ID_REQUIRED' THEN
      RAISE EXCEPTION 'TASK_RELEASE_DID_NOT_REACH_INPUT_GUARD: %',v_message;
    END IF;
  END;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AAL2_TASK_RELEASE_REACHED_INPUT_GUARD','PASS',v_message);
END
$aal2$;

RESET ROLE;

DO $metadata$
DECLARE
  v_internal integer;
  v_wrappers integer;
BEGIN
  SELECT count(*) INTO v_internal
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
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('service_role',p.oid,'EXECUTE')
    AND NOT EXISTS (
      SELECT 1 FROM pg_catalog.aclexplode(
        coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))
      ) acl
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
      SELECT 1 FROM pg_catalog.aclexplode(
        coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))
      ) acl
      WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE'
    );

  IF v_internal<>3 OR v_wrappers<>3 THEN
    RAISE EXCEPTION 'COS_WRAPPER_METADATA_OR_ACL_FAILURE: internal=%/3 wrappers=%/3',v_internal,v_wrappers;
  END IF;
END
$metadata$;

INSERT INTO pg_temp.ehos_cos_wrapper_probe
VALUES('HELPER_AND_WRAPPER_ACL_METADATA_PRESERVED','PASS','Three postgres-owned private SECURITY DEFINER helpers and three public SECURITY INVOKER wrappers retain authenticated-only execution boundaries');

DO $audit$
DECLARE
  v_result jsonb;
BEGIN
  SELECT private.ehos_verify_audit_chain_internal() INTO v_result;
  IF coalesce((v_result->>'valid')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'COS_WRAPPER_AUDIT_CHAIN_INVALID: %',v_result::text;
  END IF;
  INSERT INTO pg_temp.ehos_cos_wrapper_probe
  VALUES('AUDIT_CHAIN_VALID','PASS',v_result::text);
END
$audit$;

SELECT check_name,result,observed
FROM pg_temp.ehos_cos_wrapper_probe
ORDER BY check_name;

ROLLBACK;

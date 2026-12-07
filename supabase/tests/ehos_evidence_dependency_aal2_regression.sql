-- EHOS AAL2 regression for evidence submission and dependency writes.
-- A synthetic Auth user and founder membership are created inside this transaction.
-- Transaction-local founder/AAL claims are used for database-function testing.
-- This is NOT a signed-JWT, PostgREST, browser, concurrency, or penetration test.
-- Requires an administrative SQL connection with access to auth.users.
-- Run only in a disposable or explicitly rollback-only database transaction.
-- Never replace the final ROLLBACK with COMMIT.

BEGIN;

CREATE TEMP TABLE ehos_evidence_dependency_probe (
  check_name text PRIMARY KEY,
  result text NOT NULL,
  observed text NOT NULL
) ON COMMIT DROP;

DO $block$
DECLARE
  v_user uuid;
  v_company uuid;
  v_workspace uuid;
  v_evidence_task uuid;
  v_a uuid;
  v_b uuid;
  v_override_a uuid;
  v_override_b uuid;
  v_result jsonb;
  v_message text;
  v_count integer;
  v_metadata_count integer;
  v_audit jsonb;
BEGIN
  SELECT id
    INTO v_company
  FROM public.ehos_companies
  WHERE slug='exodus'
    AND is_active;

  IF v_company IS NULL THEN
    RAISE EXCEPTION 'TEST_FIXTURE_MISSING_EXODUS_COMPANY';
  END IF;

  SELECT id
    INTO v_workspace
  FROM public.ehos_workspaces
  WHERE company_id=v_company
    AND slug='default'
    AND status='ACTIVE';

  IF v_workspace IS NULL THEN
    RAISE EXCEPTION 'TEST_FIXTURE_MISSING_DEFAULT_WORKSPACE';
  END IF;

  -- Create a synthetic, non-login Auth fixture inside this transaction.
  -- Its ID is used only by transaction-local JWT claim injection below.
  v_user := gen_random_uuid();

  INSERT INTO auth.users(
    id,aud,role,email,created_at,updated_at
  )
  VALUES(
    v_user,
    'authenticated',
    'authenticated',
    'ehos-regression-'||v_user::text||'@example.invalid',
    pg_catalog.clock_timestamp(),
    pg_catalog.clock_timestamp()
  );

  INSERT INTO public.ehos_memberships(
    company_id,user_id,role_code,is_active
  )
  VALUES(v_company,v_user,'founder',true);

  IF NOT EXISTS (
    SELECT 1
    FROM public.ehos_system_controls
    WHERE key='require_mfa_for_governance'
      AND enabled=true
  ) THEN
    RAISE EXCEPTION 'TEST_REQUIRES_GOVERNANCE_MFA_ENABLED';
  END IF;

  INSERT INTO public.ehos_tasks(
    company_id,workspace_id,assigned_agent_number,created_by,
    title,objective,idempotency_key,requires_evidence
  )
  VALUES(
    v_company,v_workspace,1,v_user,
    'AAL2 evidence probe','Rollback-only evidence MFA regression',
    'aal2-evidence-'||gen_random_uuid()::text,false
  )
  RETURNING id INTO v_evidence_task;

  INSERT INTO public.ehos_tasks(
    company_id,workspace_id,assigned_agent_number,created_by,
    title,objective,idempotency_key,requires_evidence
  )
  VALUES(
    v_company,v_workspace,1,v_user,
    'AAL2 dependency A','Rollback-only dependency MFA regression',
    'aal2-dep-a-'||gen_random_uuid()::text,false
  )
  RETURNING id INTO v_a;

  INSERT INTO public.ehos_tasks(
    company_id,workspace_id,assigned_agent_number,created_by,
    title,objective,idempotency_key,requires_evidence
  )
  VALUES(
    v_company,v_workspace,1,v_user,
    'AAL2 dependency B','Rollback-only dependency MFA regression',
    'aal2-dep-b-'||gen_random_uuid()::text,false
  )
  RETURNING id INTO v_b;

  INSERT INTO public.ehos_tasks(
    company_id,workspace_id,assigned_agent_number,created_by,
    title,objective,idempotency_key,requires_evidence
  )
  VALUES(
    v_company,v_workspace,1,v_user,
    'AAL2 override dependency A','Rollback-only override regression',
    'aal2-override-a-'||gen_random_uuid()::text,false
  )
  RETURNING id INTO v_override_a;

  INSERT INTO public.ehos_tasks(
    company_id,workspace_id,assigned_agent_number,created_by,
    title,objective,idempotency_key,requires_evidence
  )
  VALUES(
    v_company,v_workspace,1,v_user,
    'AAL2 override dependency B','Rollback-only override regression',
    'aal2-override-b-'||gen_random_uuid()::text,false
  )
  RETURNING id INTO v_override_b;

  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_user::text,'role','authenticated','aal','aal1')::text,
    true
  );

  BEGIN
    PERFORM public.ehos_add_evidence(
      v_evidence_task,'HUMAN_ATTESTATION','AAL1 evidence must be denied',NULL,NULL
    );
    RAISE EXCEPTION 'PROBE_EXPECTED_EVIDENCE_AAL2_DENIAL_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN RAISE; END IF;
  END;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL1_EVIDENCE_DENIED','PASS',v_message);

  SELECT count(*) INTO v_count
  FROM public.ehos_evidence_items
  WHERE task_id=v_evidence_task
    AND submitted_by=v_user;

  IF v_count<>0 THEN
    RAISE EXCEPTION 'PROBE_AAL1_EVIDENCE_ROW_WAS_INSERTED';
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL1_EVIDENCE_NOT_INSERTED','PASS','No evidence row exists after denied AAL1 request');

  BEGIN
    PERFORM public.ehos_add_task_dependency(v_a,v_b);
    RAISE EXCEPTION 'PROBE_EXPECTED_DEPENDENCY_AAL2_DENIAL_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN RAISE; END IF;
  END;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL1_DEPENDENCY_DENIED','PASS',v_message);

  SELECT count(*) INTO v_count
  FROM public.ehos_task_dependencies
  WHERE task_id=v_a
    AND depends_on_task_id=v_b;

  IF v_count<>0 THEN
    RAISE EXCEPTION 'PROBE_AAL1_DEPENDENCY_ROW_WAS_INSERTED';
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL1_DEPENDENCY_NOT_INSERTED','PASS','No dependency row exists after denied AAL1 request');

  UPDATE public.ehos_system_controls
  SET enabled=false
  WHERE key='require_mfa_for_governance';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'TEST_MFA_CONTROL_ROW_MISSING_BEFORE_OVERRIDE';
  END IF;

  v_result := public.ehos_add_evidence(
    v_evidence_task,'HUMAN_ATTESTATION','AAL1 explicit override evidence accepted',NULL,NULL
  );
  IF coalesce((v_result->>'ok')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AAL1_EVIDENCE_EXPLICIT_OVERRIDE_FAILED: %',v_result::text;
  END IF;
  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL1_EVIDENCE_EXPLICIT_FALSE_OVERRIDE','PASS',v_result::text);

  v_result := public.ehos_add_task_dependency(v_override_a,v_override_b);
  IF coalesce((v_result->>'created')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AAL1_DEPENDENCY_EXPLICIT_OVERRIDE_FAILED: %',v_result::text;
  END IF;
  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL1_DEPENDENCY_EXPLICIT_FALSE_OVERRIDE','PASS',v_result::text);

  SELECT count(*) INTO v_count
  FROM public.ehos_evidence_items
  WHERE task_id=v_evidence_task AND submitted_by=v_user;
  IF v_count<>1 THEN
    RAISE EXCEPTION 'PROBE_AAL1_OVERRIDE_EVIDENCE_EXPECTED_ONE_ROW_GOT_%',v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.ehos_task_dependencies
  WHERE task_id=v_override_a AND depends_on_task_id=v_override_b;
  IF v_count<>1 THEN
    RAISE EXCEPTION 'PROBE_AAL1_OVERRIDE_DEPENDENCY_EXPECTED_ONE_EDGE_GOT_%',v_count;
  END IF;

  UPDATE public.ehos_system_controls
  SET enabled=true
  WHERE key='require_mfa_for_governance';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'TEST_MFA_CONTROL_ROW_MISSING_AFTER_OVERRIDE';
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('GOVERNANCE_MFA_CONTROL_REENABLED','PASS','MFA control restored to true inside the rollback transaction');

  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_user::text,'role','authenticated','aal','aal2')::text,
    true
  );

  v_result := public.ehos_add_evidence(
    v_evidence_task,'HUMAN_ATTESTATION','AAL2 evidence submission accepted',NULL,NULL
  );

  IF coalesce((v_result->>'ok')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AAL2_EVIDENCE_SUBMISSION_FAILED: %',v_result::text;
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL2_EVIDENCE_ACCEPTED','PASS',v_result::text);

  v_result := public.ehos_add_task_dependency(v_a,v_b);

  IF coalesce((v_result->>'created')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AAL2_DEPENDENCY_CREATION_FAILED: %',v_result::text;
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AAL2_DEPENDENCY_ACCEPTED','PASS',v_result::text);

  v_result := public.ehos_add_task_dependency(v_a,v_b);

  IF coalesce((v_result->>'idempotent_replay')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AAL2_DEPENDENCY_REPLAY_NOT_IDEMPOTENT: %',v_result::text;
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('DEPENDENCY_REPLAY_IDEMPOTENT','PASS',v_result::text);

  SELECT count(*)
    INTO v_metadata_count
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='private'
    AND (
      (p.proname='ehos_add_evidence_internal'
       AND p.oid::regprocedure::text='private.ehos_add_evidence_internal(uuid,text,text,text,text)'
       AND p.proargnames=ARRAY['p_task_id','p_evidence_type','p_description','p_source_uri','p_sha256_hex']::text[])
      OR
      (p.proname='ehos_add_task_dependency_internal'
       AND p.oid::regprocedure::text='private.ehos_add_task_dependency_internal(uuid,uuid)'
       AND p.proargnames=ARRAY['p_task_id','p_depends_on_task_id']::text[])
    )
    AND p.prorettype='jsonb'::regtype
    AND p.proowner='postgres'::regrole
    AND p.prosecdef=true
    AND p.proconfig @> ARRAY['search_path=""']::text[]
    AND p.provolatile='v'
    AND p.proisstrict=false
    AND p.proleakproof=false
    AND p.proparallel='u'
    AND p.procost=100
    AND p.prorows=0
    AND p.pronargdefaults=0
    AND has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT has_function_privilege('anon',p.oid,'EXECUTE')
    AND NOT EXISTS (
      SELECT 1
      FROM pg_catalog.aclexplode(
        coalesce(p.proacl,pg_catalog.acldefault('f',p.proowner))
      ) acl
      WHERE acl.grantee=0
        AND acl.privilege_type='EXECUTE'
    );

  IF v_metadata_count<>2 THEN
    RAISE EXCEPTION 'PROBE_FUNCTION_METADATA_OR_EXECUTE_PRIVILEGES_NOT_PRESERVED: %',v_metadata_count;
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES(
    'FUNCTION_METADATA_AND_EXECUTE_PRIVILEGES_PRESERVED',
    'PASS',
    'Both signatures, argument names, JSONB return type, owner, SECURITY DEFINER, empty search_path, execution attributes, and authenticated-only EXECUTE ACL match the established contract'
  );

  SELECT private.ehos_verify_audit_chain_internal()
    INTO v_audit;

  IF coalesce((v_audit->>'valid')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AUDIT_CHAIN_INVALID: %',v_audit::text;
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('AUDIT_CHAIN_VALID','PASS',v_audit::text);
  DELETE FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'TEST_MFA_CONTROL_ROW_MISSING_BEFORE_FAIL_CLOSED_CASE';
  END IF;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('MISSING_MFA_CONTROL_CONFIGURATION','PASS','Control row removed transaction-locally; helper must fail closed');

  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_user::text,'role','authenticated','aal','aal1')::text,
    true
  );

  SELECT count(*) INTO v_count
  FROM public.ehos_evidence_items
  WHERE task_id=v_evidence_task AND submitted_by=v_user;

  BEGIN
    PERFORM public.ehos_add_evidence(
      v_evidence_task,'HUMAN_ATTESTATION','Missing MFA setting must deny evidence',NULL,NULL
    );
    RAISE EXCEPTION 'PROBE_MISSING_MFA_EVIDENCE_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN RAISE; END IF;
  END;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('MISSING_MFA_EVIDENCE_DENIED','PASS',v_message);

  IF (SELECT count(*) FROM public.ehos_evidence_items
      WHERE task_id=v_evidence_task AND submitted_by=v_user)<>v_count THEN
    RAISE EXCEPTION 'PROBE_MISSING_MFA_EVIDENCE_ROW_WAS_INSERTED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.ehos_task_dependencies
  WHERE task_id=v_a AND depends_on_task_id=v_b;

  BEGIN
    PERFORM public.ehos_add_task_dependency(v_a,v_b);
    RAISE EXCEPTION 'PROBE_MISSING_MFA_DEPENDENCY_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message<>'MFA_AAL2_REQUIRED' THEN RAISE; END IF;
  END;

  INSERT INTO pg_temp.ehos_evidence_dependency_probe
  VALUES('MISSING_MFA_DEPENDENCY_DENIED','PASS',v_message);

  IF (SELECT count(*) FROM public.ehos_task_dependencies
      WHERE task_id=v_a AND depends_on_task_id=v_b)<>v_count THEN
    RAISE EXCEPTION 'PROBE_MISSING_MFA_DEPENDENCY_ROW_WAS_INSERTED';
  END IF;

END
$block$;

SELECT check_name,result,observed
FROM pg_temp.ehos_evidence_dependency_probe
ORDER BY check_name;

ROLLBACK;

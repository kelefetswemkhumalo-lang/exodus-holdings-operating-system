-- EHOS rollback-only task FSM and dependency regression suite.
-- Run with an administrative SQL connection in a disposable or commissioned database.
-- This harness injects transaction-local founder/AAL claims for database-function tests.
-- It is NOT a signed-JWT, PostgREST, browser, concurrency, or penetration test.
-- Every business-row mutation is enclosed by the final ROLLBACK. Never change to COMMIT.

BEGIN;
CREATE TEMP TABLE ehos_fsm_probe (
  check_name text PRIMARY KEY,
  result text NOT NULL,
  observed text NOT NULL
) ON COMMIT DROP;

DO $block$
DECLARE
  v_user uuid;
  v_company uuid;
  v_workspace uuid;
  v_fsm uuid;
  v_a uuid;
  v_b uuid;
  v_parent uuid;
  v_child uuid;
  v_msg text;
  v_res jsonb;
  v_audit jsonb;
  v_status text;
  v_events integer;
BEGIN
  SELECT m.user_id,m.company_id INTO v_user,v_company
  FROM public.ehos_memberships m
  JOIN public.ehos_companies c ON c.id=m.company_id
  WHERE c.slug='exodus' AND m.role_code='founder' AND m.is_active
  LIMIT 1;
  IF v_user IS NULL THEN RAISE EXCEPTION 'TEST_FIXTURE_MISSING_FOUNDER'; END IF;

  SELECT id INTO v_workspace FROM public.ehos_workspaces
  WHERE company_id=v_company AND slug='default' AND status='ACTIVE';
  IF v_workspace IS NULL THEN RAISE EXCEPTION 'TEST_FIXTURE_MISSING_DEFAULT_WORKSPACE'; END IF;

  INSERT INTO public.ehos_tasks(company_id,workspace_id,assigned_agent_number,created_by,title,objective,idempotency_key,requires_evidence)
  VALUES(v_company,v_workspace,1,v_user,'FSM probe','Rollback-only state machine test','probe-fsm-'||gen_random_uuid()::text,false)
  RETURNING id INTO v_fsm;
  INSERT INTO public.ehos_tasks(company_id,workspace_id,assigned_agent_number,created_by,title,objective,idempotency_key,requires_evidence)
  VALUES(v_company,v_workspace,1,v_user,'Dependency A','Rollback-only dependency graph A','probe-a-'||gen_random_uuid()::text,false)
  RETURNING id INTO v_a;
  INSERT INTO public.ehos_tasks(company_id,workspace_id,assigned_agent_number,created_by,title,objective,idempotency_key,requires_evidence)
  VALUES(v_company,v_workspace,1,v_user,'Dependency B','Rollback-only dependency graph B','probe-b-'||gen_random_uuid()::text,false)
  RETURNING id INTO v_b;
  INSERT INTO public.ehos_tasks(company_id,workspace_id,assigned_agent_number,created_by,title,objective,idempotency_key,requires_evidence)
  VALUES(v_company,v_workspace,1,v_user,'Parent task','Rollback-only dependency parent','probe-parent-'||gen_random_uuid()::text,false)
  RETURNING id INTO v_parent;
  INSERT INTO public.ehos_tasks(company_id,workspace_id,assigned_agent_number,created_by,title,objective,idempotency_key,requires_evidence)
  VALUES(v_company,v_workspace,1,v_user,'Child task','Rollback-only dependency child','probe-child-'||gen_random_uuid()::text,false)
  RETURNING id INTO v_child;

  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);

  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub',v_user::text,'role','authenticated','aal','aal1')::text,true);
  BEGIN
    PERFORM public.ehos_transition_task(v_fsm,'BLOCKED','AAL1 should be denied');
    RAISE EXCEPTION 'PROBE_EXPECTED_AAL2_DENIAL_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'MFA_AAL2_REQUIRED' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('AAL1_TRANSITION_DENIED','PASS',v_msg);

  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub',v_user::text,'role','authenticated','aal','aal2')::text,true);

  BEGIN
    UPDATE public.ehos_tasks SET id=gen_random_uuid() WHERE id=v_fsm;
    RAISE EXCEPTION 'PROBE_EXPECTED_IMMUTABLE_ID_REJECTION_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'IMMUTABLE_TASK_IDENTITY_FIELDS' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('TASK_ID_IMMUTABLE','PASS',v_msg);

  BEGIN
    UPDATE public.ehos_tasks SET status='COMPLETED' WHERE id=v_fsm;
    RAISE EXCEPTION 'PROBE_EXPECTED_INVALID_TRANSITION_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'INVALID_TASK_STATE_TRANSITION' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('RECEIVED_TO_COMPLETED','PASS',v_msg);

  UPDATE public.ehos_tasks SET status='SCOPED' WHERE id=v_fsm;
  BEGIN
    UPDATE public.ehos_tasks SET status='IN PROGRESS' WHERE id=v_fsm;
    RAISE EXCEPTION 'PROBE_EXPECTED_INVALID_JUMP_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'INVALID_TASK_STATE_TRANSITION' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('SCOPED_TO_IN_PROGRESS_DIRECT','PASS',v_msg);

  UPDATE public.ehos_tasks SET status='QUEUED' WHERE id=v_fsm;
  UPDATE public.ehos_tasks SET status='ASSIGNED' WHERE id=v_fsm;
  UPDATE public.ehos_tasks SET status='IN PROGRESS' WHERE id=v_fsm;
  INSERT INTO pg_temp.ehos_fsm_probe
  VALUES('VALID_FSM_PATH','PASS','RECEIVED > SCOPED > QUEUED > ASSIGNED > IN PROGRESS');

  BEGIN
    PERFORM public.ehos_transition_task(v_fsm,'WAITING FOR FOUNDER','founder review request');
    RAISE EXCEPTION 'PROBE_EXPECTED_DEDICATED_PATH_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'USE_DEDICATED_FOUNDER_GOVERNANCE_PATH' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('FOUNDER_STATE_DEDICATED_PATH','PASS',v_msg);

  BEGIN
    PERFORM public.ehos_transition_task(v_fsm,'BLOCKED','bad');
    RAISE EXCEPTION 'PROBE_EXPECTED_REASON_REJECTION_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'VALID_TRANSITION_REASON_REQUIRED' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('SHORT_REASON_REJECTED','PASS',v_msg);

  PERFORM public.ehos_transition_task(v_fsm,'BLOCKED','Blocked for rollback-only test');
  BEGIN
    PERFORM public.ehos_transition_task(v_fsm,'IN PROGRESS','Attempt prohibited direct recovery');
    RAISE EXCEPTION 'PROBE_EXPECTED_BLOCKED_RECOVERY_REJECTION_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'INVALID_TASK_STATE_TRANSITION' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('BLOCKED_TO_IN_PROGRESS_REJECTED','PASS',v_msg);

  SELECT public.ehos_add_task_dependency(v_a,v_b) INTO v_res;
  IF coalesce((v_res->>'created')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_EXPECTED_DEPENDENCY_CREATE';
  END IF;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('DEPENDENCY_CREATE','PASS',v_res::text);

  SELECT public.ehos_add_task_dependency(v_a,v_b) INTO v_res;
  IF coalesce((v_res->>'idempotent_replay')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_EXPECTED_DEPENDENCY_IDEMPOTENT_REPLAY';
  END IF;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('DEPENDENCY_IDEMPOTENT_REPLAY','PASS',v_res::text);

  BEGIN
    PERFORM public.ehos_add_task_dependency(v_b,v_a);
    RAISE EXCEPTION 'PROBE_EXPECTED_CYCLE_REJECTION_BUT_SUCCEEDED';
  EXCEPTION WHEN check_violation THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'DEPENDENCY_CYCLE_DETECTED' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('DEPENDENCY_CYCLE_REJECTED','PASS',v_msg);

  BEGIN
    PERFORM public.ehos_add_task_dependency(v_a,v_a);
    RAISE EXCEPTION 'PROBE_EXPECTED_SELF_DEPENDENCY_REJECTION_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'SELF_DEPENDENCY_NOT_ALLOWED' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('SELF_DEPENDENCY_REJECTED','PASS',v_msg);

  PERFORM public.ehos_add_task_dependency(v_child,v_parent);
  UPDATE public.ehos_tasks SET status='SCOPED' WHERE id=v_child;
  BEGIN
    UPDATE public.ehos_tasks SET status='QUEUED' WHERE id=v_child;
    RAISE EXCEPTION 'PROBE_EXPECTED_DEPENDENCY_HOLD_BUT_SUCCEEDED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_msg=MESSAGE_TEXT;
    IF v_msg<>'TASK_DEPENDENCIES_NOT_COMPLETED' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('DEPENDENCY_HOLD_ENFORCED','PASS',v_msg);

  SELECT private.ehos_verify_audit_chain_internal() INTO v_audit;
  IF coalesce((v_audit->>'valid')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'PROBE_AUDIT_CHAIN_INVALID: %',v_audit::text;
  END IF;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('AUDIT_CHAIN_VALID_DURING_MUTATIONS','PASS',v_audit::text);

  SELECT count(*) INTO v_events FROM public.ehos_task_events
  WHERE task_id=v_fsm AND event_type='TASK_STATUS_CHANGED';
  IF v_events<>5 THEN RAISE EXCEPTION 'PROBE_EXPECTED_FIVE_TASK_STATUS_EVENTS_GOT_%',v_events; END IF;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('TASK_EVENT_TRAIL_COMPLETE','PASS','Five successful state transitions generated five task events');

  SELECT status INTO v_status FROM public.ehos_tasks WHERE id=v_fsm;
  IF v_status<>'BLOCKED' THEN RAISE EXCEPTION 'PROBE_UNEXPECTED_FINAL_STATUS_%',v_status; END IF;
  INSERT INTO pg_temp.ehos_fsm_probe VALUES('FINAL_STATE_VERIFIED','PASS',v_status);
END
$block$;

SELECT check_name,result,observed
FROM pg_temp.ehos_fsm_probe
ORDER BY check_name;
ROLLBACK;

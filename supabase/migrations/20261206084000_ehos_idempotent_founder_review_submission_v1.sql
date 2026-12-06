-- EHOS: make founder-review submission safely replayable.
-- This migration is additive, transactional and compatible with the existing RPC signature.
-- It does not change any execution control or create business records.

DO $migration$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM public.ehos_approval_requests
    WHERE status='PENDING'
    GROUP BY company_id,task_id
    HAVING count(*) > 1
  ) THEN
    RAISE EXCEPTION 'PENDING_APPROVAL_DUPLICATES_EXIST; reconcile before enabling unique index';
  END IF;
END;
$migration$;

CREATE UNIQUE INDEX IF NOT EXISTS ehos_approval_requests_one_pending_per_task_idx
  ON public.ehos_approval_requests(company_id,task_id)
  WHERE status='PENDING';

CREATE OR REPLACE FUNCTION private.ehos_submit_for_founder_internal(
  p_task_id uuid,
  p_summary text,
  p_why text,
  p_risks text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_task public.ehos_tasks%rowtype;
  v_request public.ehos_approval_requests%rowtype;
  v_role text;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION USING errcode='28000', message='AUTHENTICATION_REQUIRED';
  END IF;

  IF NOT private.ehos_mfa_satisfied() THEN
    RAISE EXCEPTION USING errcode='42501', message='MFA_AAL2_REQUIRED';
  END IF;

  IF p_task_id IS NULL
    OR p_summary IS NULL
    OR length(btrim(p_summary)) < 5
    OR length(btrim(p_summary)) > 2000
    OR p_why IS NULL
    OR length(btrim(p_why)) < 5
    OR length(btrim(p_why)) > 2000
    OR (p_risks IS NOT NULL AND length(btrim(p_risks)) > 4000)
  THEN
    RAISE EXCEPTION USING errcode='22023', message='VALID_APPROVAL_SUMMARY_REASON_AND_RISK_LIMITS_REQUIRED';
  END IF;

  SELECT * INTO v_task
  FROM public.ehos_tasks
  WHERE id=p_task_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode='P0002', message='TASK_NOT_FOUND';
  END IF;

  SELECT role_code INTO v_role
  FROM public.ehos_memberships
  WHERE company_id=v_task.company_id
    AND user_id=v_user
    AND is_active
    AND role_code IN ('founder','company_admin','operator')
  LIMIT 1;

  IF v_role IS NULL AND NOT private.ehos_is_group_founder() THEN
    RAISE EXCEPTION USING errcode='42501', message='COMPANY_EXECUTION_ROLE_REQUIRED';
  END IF;

  -- A committed first request leaves the task in WAITING FOR FOUNDER.
  -- The task row lock serialises retries; the unique partial index is the backstop.
  SELECT * INTO v_request
  FROM public.ehos_approval_requests
  WHERE company_id=v_task.company_id
    AND task_id=v_task.id
    AND status='PENDING'
  ORDER BY created_at DESC
  LIMIT 1;

  IF FOUND THEN
    IF v_task.status <> 'WAITING FOR FOUNDER' THEN
      RAISE EXCEPTION USING errcode='55000', message='PENDING_APPROVAL_TASK_STATE_MISMATCH';
    END IF;
    IF v_request.proposed_by_user_id IS DISTINCT FROM v_user THEN
      RAISE EXCEPTION USING errcode='42501', message='PENDING_FOUNDER_REQUEST_EXISTS';
    END IF;
    RETURN pg_catalog.jsonb_build_object(
      'ok',true,
      'created',false,
      'idempotent_replay',true,
      'approval_request_id',v_request.id,
      'task_id',v_task.id,
      'status','WAITING FOR FOUNDER'
    );
  END IF;

  IF v_task.status NOT IN ('IN PROGRESS','WAITING FOR REVIEW') THEN
    RAISE EXCEPTION USING errcode='55000', message='TASK_NOT_READY_FOR_FOUNDER_REVIEW';
  END IF;

  INSERT INTO public.ehos_approval_requests(
    company_id,
    task_id,
    proposed_by_user_id,
    proposal_summary,
    why_required,
    unresolved_risks
  )
  VALUES(
    v_task.company_id,
    v_task.id,
    v_user,
    btrim(p_summary),
    btrim(p_why),
    NULLIF(btrim(coalesce(p_risks,'')),'')
  )
  ON CONFLICT (company_id,task_id) WHERE status='PENDING'
  DO NOTHING
  RETURNING * INTO v_request;

  IF v_request.id IS NULL THEN
    SELECT * INTO v_request
    FROM public.ehos_approval_requests
    WHERE company_id=v_task.company_id
      AND task_id=v_task.id
      AND status='PENDING'
    ORDER BY created_at DESC
    LIMIT 1;

    IF NOT FOUND OR v_request.proposed_by_user_id IS DISTINCT FROM v_user THEN
      RAISE EXCEPTION USING errcode='42501', message='PENDING_FOUNDER_REQUEST_EXISTS';
    END IF;

    RETURN pg_catalog.jsonb_build_object(
      'ok',true,
      'created',false,
      'idempotent_replay',true,
      'approval_request_id',v_request.id,
      'task_id',v_task.id,
      'status','WAITING FOR FOUNDER'
    );
  END IF;

  UPDATE public.ehos_tasks
  SET status='WAITING FOR FOUNDER'
  WHERE id=p_task_id;

  RETURN pg_catalog.jsonb_build_object(
    'ok',true,
    'created',true,
    'idempotent_replay',false,
    'approval_request_id',v_request.id,
    'task_id',p_task_id,
    'status','WAITING FOR FOUNDER'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION private.ehos_acceptance_test_internal()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_original_sub text:=current_setting('request.jwt.claim.sub',true);
  v_original_claims text:=current_setting('request.jwt.claims',true);
  v_original_claim text:=current_setting('request.jwt.claim',true);
  v_operator uuid:=gen_random_uuid();
  v_founder uuid:=gen_random_uuid();
  v_aion_operator uuid:=gen_random_uuid();
  v_exodus uuid;
  v_aion uuid;
  v_parent uuid;
  v_child uuid;
  v_self_task uuid;
  v_evidence uuid;
  v_request uuid;
  v_out jsonb;
  v_chain jsonb;
  v_tests jsonb;
  v_suffix text:=replace(gen_random_uuid()::text,'-','');
  v_global boolean:=false;
  v_integration boolean:=false;
  v_ai boolean:=false;
  v_idem boolean:=false;
  v_tenant boolean:=false;
  v_cycle boolean:=false;
  v_dependency boolean:=false;
  v_released boolean:=false;
  v_flow boolean:=false;
  v_no_self boolean:=false;
  v_submit_idempotent boolean:=false;
begin
  if auth.uid() is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;

  begin
    select id into v_exodus from public.ehos_companies where slug='exodus';
    select id into v_aion from public.ehos_companies where slug='aion';

    insert into auth.users(id,aud,role,email,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
    values
      (v_operator,'authenticated','authenticated','ehos-acceptance-operator-'||v_suffix||'@example.invalid',now(),'{"provider":"email"}'::jsonb,'{"temporary":true}'::jsonb,now(),now()),
      (v_founder,'authenticated','authenticated','ehos-acceptance-founder-'||v_suffix||'@example.invalid',now(),'{"provider":"email"}'::jsonb,'{"temporary":true}'::jsonb,now(),now()),
      (v_aion_operator,'authenticated','authenticated','ehos-acceptance-aion-'||v_suffix||'@example.invalid',now(),'{"provider":"email"}'::jsonb,'{"temporary":true}'::jsonb,now(),now());
    insert into public.ehos_memberships(company_id,user_id,role_code)
    values(v_exodus,v_operator,'operator'),(v_exodus,v_founder,'founder'),(v_aion,v_aion_operator,'operator');

    perform pg_catalog.set_config('request.jwt.claim.sub',v_operator::text,true);
    perform pg_catalog.set_config('request.jwt.claims',
      pg_catalog.jsonb_build_object('sub',v_operator::text,'role','authenticated','aal','aal2')::text,true);
    v_tenant:=private.ehos_has_company_access(v_exodus) and not private.ehos_has_company_access(v_aion);

    update public.ehos_system_controls set enabled=true where key='global_pause';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic global pause test',1::smallint,'LOW','accept-global-'||v_suffix);
      raise exception using errcode='P0001',message='GLOBAL_PAUSE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='GLOBAL_PAUSE_ACTIVE' then v_global:=true; else raise; end if;
    end;

    update public.ehos_system_controls set enabled=false where key='global_pause';
    update public.ehos_system_controls set enabled=true where key='integration_pause';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic integration pause test',1::smallint,'LOW','accept-integration-'||v_suffix);
      raise exception using errcode='P0001',message='INTEGRATION_PAUSE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='INTEGRATION_PAUSE_ACTIVE' then v_integration:=true; else raise; end if;
    end;

    update public.ehos_system_controls set enabled=false where key='integration_pause';
    update public.ehos_system_controls set enabled=true where key='ai_execution_enabled';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic disabled AI test',1::smallint,'LOW','accept-ai-disabled-'||v_suffix);
      raise exception using errcode='P0001',message='AI_DISABLED_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='AI_EXECUTION_NOT_YET_APPROVED' then v_ai:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=false where key='ai_execution_enabled';

    v_out:=public.ehos_create_task(v_exodus,'Acceptance parent task',1::smallint,'MEDIUM','accept-parent-'||v_suffix);
    v_parent:=(v_out->'task'->>'id')::uuid;
    v_out:=public.ehos_create_task(v_exodus,'Acceptance dependent task',1::smallint,'MEDIUM','accept-child-'||v_suffix);
    v_child:=(v_out->'task'->>'id')::uuid;

    perform public.ehos_add_task_dependency(v_child,v_parent);
    begin
      perform public.ehos_add_task_dependency(v_parent,v_child);
      raise exception using errcode='P0001',message='DEPENDENCY_CYCLE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='DEPENDENCY_CYCLE_DETECTED' then v_cycle:=true; else raise; end if;
    end;

    perform public.ehos_transition_task(v_child,'SCOPED','acceptance scope');
    begin
      perform public.ehos_transition_task(v_child,'QUEUED','parent still open');
      raise exception using errcode='P0001',message='DEPENDENCY_COMPLETION_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='TASK_DEPENDENCIES_NOT_COMPLETED' then v_dependency:=true; else raise; end if;
    end;

    v_out:=public.ehos_create_task(v_exodus,'Acceptance idempotency task',1::smallint,'LOW','accept-idem-'||v_suffix);
    v_out:=public.ehos_create_task(v_exodus,'Acceptance idempotency task',1::smallint,'LOW','accept-idem-'||v_suffix);
    v_idem:=coalesce((v_out->>'idempotent_replay')::boolean,false);

    perform public.ehos_transition_task(v_parent,'SCOPED','scope');
    perform public.ehos_transition_task(v_parent,'QUEUED','queue');
    perform public.ehos_transition_task(v_parent,'ASSIGNED','assign');
    perform public.ehos_transition_task(v_parent,'IN PROGRESS','start');
    perform public.ehos_transition_task(v_parent,'WAITING FOR REVIEW','review');

    v_out:=public.ehos_add_evidence(v_parent,'HUMAN_ATTESTATION','Synthetic evidence generated only in rollback-only acceptance test',null,null);
    v_evidence:=(v_out->>'evidence_id')::uuid;
    v_out:=public.ehos_submit_for_founder(v_parent,'Synthetic acceptance deliverable','Validate evidence and independent founder approval',null);
    v_request:=(v_out->>'approval_request_id')::uuid;
    v_out:=public.ehos_submit_for_founder(v_parent,'Synthetic acceptance deliverable','Validate evidence and independent founder approval',null);
    v_submit_idempotent:=coalesce((v_out->>'idempotent_replay')::boolean,false)
      and (v_out->>'approval_request_id')::uuid=v_request;

    perform pg_catalog.set_config('request.jwt.claim.sub',v_founder::text,true);
    perform pg_catalog.set_config('request.jwt.claims',
      pg_catalog.jsonb_build_object('sub',v_founder::text,'role','authenticated','aal','aal2')::text,true);
    perform public.ehos_verify_evidence(v_evidence,'VERIFIED',null);
    perform public.ehos_decide_approval(v_request,'APPROVE','Synthetic independent acceptance approval');
    if not exists(select 1 from public.ehos_tasks where id=v_parent and status='COMPLETED') then
      raise exception using errcode='P0001',message='TASK_COMPLETION_GATE_FAILED';
    end if;
    v_flow:=true;
    perform public.ehos_transition_task(v_child,'QUEUED','parent completed');
    v_released:=true;

    v_out:=public.ehos_create_task(v_exodus,'Acceptance self approval restriction test',1::smallint,'LOW','accept-self-'||v_suffix);
    v_self_task:=(v_out->'task'->>'id')::uuid;
    perform public.ehos_transition_task(v_self_task,'SCOPED','scope');
    perform public.ehos_transition_task(v_self_task,'QUEUED','queue');
    perform public.ehos_transition_task(v_self_task,'ASSIGNED','assign');
    perform public.ehos_transition_task(v_self_task,'IN PROGRESS','start');
    perform public.ehos_transition_task(v_self_task,'WAITING FOR REVIEW','review');
    v_out:=public.ehos_submit_for_founder(v_self_task,'Founder-proposed test deliverable','A proposer must never approve their own work',null);
    v_request:=(v_out->>'approval_request_id')::uuid;
    begin
      perform public.ehos_decide_approval(v_request,'APPROVE','This self approval should fail');
      raise exception using errcode='P0001',message='SELF_APPROVAL_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='NO_SELF_APPROVAL' then v_no_self:=true; else raise; end if;
    end;

    v_chain:=private.ehos_verify_audit_chain_internal();
    v_tests:=pg_catalog.jsonb_build_object(
      'global_pause_blocks_task_creation',v_global,
      'integration_pause_blocks_task_creation',v_integration,
      'ai_execution_flag_blocks_task_creation',v_ai,
      'company_access_predicate_isolation',v_tenant,
      'idempotency_replay',v_idem,
      'founder_submission_idempotency',v_submit_idempotent,
      'dependency_cycle_rejected',v_cycle,
      'unfinished_dependency_blocks_queue',v_dependency,
      'verified_evidence_and_independent_approval_complete_task',v_flow,
      'completed_parent_releases_child',v_released,
      'founder_self_approval_rejected',v_no_self,
      'audit_chain_valid',coalesce((v_chain->>'valid')::boolean,false)
    );
    if exists(select 1 from pg_catalog.jsonb_each(v_tests) e where e.value<>'true'::jsonb) then
      raise exception using errcode='P0001',message='ACCEPTANCE_ASSERTION_FAILED:'||v_tests::text;
    end if;
    raise exception using errcode='P0001',message='EHOS_TEST_ROLLBACK:'||
      pg_catalog.jsonb_build_object('ok',true,'tests',v_tests,'audit_chain',v_chain)::text;

  exception when sqlstate 'P0001' then
    perform pg_catalog.set_config('request.jwt.claim.sub',coalesce(v_original_sub,''),true);
    perform pg_catalog.set_config('request.jwt.claims',coalesce(v_original_claims,''),true);
    perform pg_catalog.set_config('request.jwt.claim',coalesce(v_original_claim,''),true);
    if sqlerrm like 'EHOS_TEST_ROLLBACK:%' then
      return substring(sqlerrm from length('EHOS_TEST_ROLLBACK:')+1)::jsonb;
    end if;
    return pg_catalog.jsonb_build_object('ok',false,'error',sqlerrm,'test_scope_rolled_back',true);

  when others then
    perform pg_catalog.set_config('request.jwt.claim.sub',coalesce(v_original_sub,''),true);
    perform pg_catalog.set_config('request.jwt.claims',coalesce(v_original_claims,''),true);
    perform pg_catalog.set_config('request.jwt.claim',coalesce(v_original_claim,''),true);
    return pg_catalog.jsonb_build_object('ok',false,'sqlstate',sqlstate,'error',sqlerrm,'test_scope_rolled_back',true);
  end;
end;
$function$


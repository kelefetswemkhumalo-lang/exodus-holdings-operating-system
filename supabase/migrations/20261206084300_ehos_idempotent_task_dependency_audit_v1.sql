-- EHOS dependency creation: deduplicate both relationship and audit event on retry.
CREATE OR REPLACE FUNCTION private.ehos_add_task_dependency_internal(
  p_task_id uuid,
  p_depends_on_task_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_company uuid;
  v_role text;
  v_cycle boolean;
  v_dependency_id uuid;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION USING errcode='28000', message='AUTHENTICATION_REQUIRED';
  END IF;

  SELECT company_id INTO v_company
  FROM public.ehos_tasks
  WHERE id=p_task_id;

  IF v_company IS NULL THEN
    RAISE EXCEPTION USING errcode='P0002', message='TASK_NOT_FOUND';
  END IF;

  SELECT role_code INTO v_role
  FROM public.ehos_memberships
  WHERE company_id=v_company
    AND user_id=v_user
    AND is_active
    AND role_code IN ('founder','company_admin','operator')
  LIMIT 1;

  IF v_role IS NULL AND NOT private.ehos_is_group_founder() THEN
    RAISE EXCEPTION USING errcode='42501', message='COMPANY_EXECUTION_ROLE_REQUIRED';
  END IF;

  IF p_depends_on_task_id IS NULL OR p_task_id=p_depends_on_task_id THEN
    RAISE EXCEPTION USING errcode='22023', message='SELF_DEPENDENCY_NOT_ALLOWED';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_company::text,0)
  );

  WITH RECURSIVE reach(task_id) AS (
    SELECT p_depends_on_task_id
    UNION
    SELECT d.depends_on_task_id
    FROM public.ehos_task_dependencies d
    JOIN reach r ON r.task_id=d.task_id
    WHERE d.company_id=v_company
  )
  SELECT EXISTS(
    SELECT 1 FROM reach WHERE task_id=p_task_id
  ) INTO v_cycle;

  IF v_cycle THEN
    RAISE EXCEPTION USING errcode='23514', message='DEPENDENCY_CYCLE_DETECTED';
  END IF;

  INSERT INTO public.ehos_task_dependencies(
    company_id,task_id,depends_on_task_id,created_by
  )
  VALUES(v_company,p_task_id,p_depends_on_task_id,v_user)
  ON CONFLICT(company_id,task_id,depends_on_task_id) DO NOTHING
  RETURNING id INTO v_dependency_id;

  IF v_dependency_id IS NULL THEN
    RETURN pg_catalog.jsonb_build_object(
      'ok',true,
      'created',false,
      'idempotent_replay',true,
      'company_id',v_company,
      'task_id',p_task_id,
      'depends_on_task_id',p_depends_on_task_id
    );
  END IF;

  INSERT INTO public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  )
  VALUES(
    v_company,v_user,'TASK_DEPENDENCY_ADDED','ehos_tasks',p_task_id,
    pg_catalog.jsonb_build_object('depends_on_task_id',p_depends_on_task_id)
  );

  RETURN pg_catalog.jsonb_build_object(
    'ok',true,
    'created',true,
    'idempotent_replay',false,
    'dependency_id',v_dependency_id,
    'company_id',v_company,
    'task_id',p_task_id,
    'depends_on_task_id',p_depends_on_task_id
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
  v_dependency_idem boolean:=false;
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

    v_out:=public.ehos_add_task_dependency(v_child,v_parent);
    v_out:=public.ehos_add_task_dependency(v_child,v_parent);
    v_dependency_idem:=coalesce((v_out->>'idempotent_replay')::boolean,false);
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
      'dependency_addition_idempotent',v_dependency_idem,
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


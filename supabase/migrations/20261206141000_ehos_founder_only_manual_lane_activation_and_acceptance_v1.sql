begin;
CREATE OR REPLACE FUNCTION private.ehos_activate_manual_lane_internal(p_confirmation text, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid:=auth.uid();
  v_exodus uuid;
  v_global boolean;
  v_task_intake boolean;
  v_manual boolean;
  v_integrations boolean;
  v_ai boolean;
  v_test boolean;
  v_mfa boolean;
  v_ai_flag boolean;
  v_customer_flag boolean;
  v_finance_flag boolean;
begin
  if v_actor is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_confirmation is distinct from 'ACTIVATE ZERO-COST MANUAL LANE'
    or p_reason is null or length(btrim(p_reason))<15 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='EXPLICIT_MANUAL_LANE_CONFIRMATION_AND_REASON_REQUIRED';
  end if;

  select id into v_exodus from public.ehos_companies
  where slug='exodus' and is_active;
  if v_exodus is null then
    raise exception using errcode='P0002',message='ACTIVE_EXODUS_ENTITY_REQUIRED';
  end if;

  -- The group founder is the sole operating principal. No second human account
  -- is required; founder AAL2 and the server-side kill-switch checks remain mandatory.

  select enabled into v_global from public.ehos_system_controls where key='global_pause';
  select enabled into v_task_intake from public.ehos_system_controls where key='task_intake_enabled';
  select enabled into v_manual from public.ehos_system_controls where key='manual_execution_enabled';
  select enabled into v_integrations from public.ehos_system_controls where key='integration_pause';
  select enabled into v_ai from public.ehos_system_controls where key='ai_execution_enabled';
  select enabled into v_test from public.ehos_system_controls where key='test_mode';
  select enabled into v_mfa from public.ehos_system_controls where key='require_mfa_for_governance';
  select enabled into v_ai_flag from public.ehos_feature_flags where key='ai_provider_execution';
  select enabled into v_customer_flag from public.ehos_feature_flags where key='external_customer_messaging';
  select enabled into v_finance_flag from public.ehos_feature_flags where key='finance_mutations';

  if v_global is null or v_task_intake is null or v_manual is null
    or v_integrations is null or v_ai is null or v_test is null or v_mfa is null
    or v_ai_flag is null or v_customer_flag is null or v_finance_flag is null then
    raise exception using errcode='55000',message='MANUAL_LANE_CONTROL_REGISTER_INCOMPLETE';
  end if;

  if v_test is not true or v_mfa is not true then
    raise exception using errcode='55000',message='TEST_MODE_AND_GOVERNANCE_MFA_MUST_REMAIN_ENABLED';
  end if;
  if v_integrations is not true then
    raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED';
  end if;
  if v_ai is not false or v_ai_flag is not false then
    raise exception using errcode='55000',message='AI_PROVIDER_API_EXECUTION_MUST_REMAIN_DISABLED';
  end if;
  if v_customer_flag is not false or v_finance_flag is not false then
    raise exception using errcode='55000',message='CUSTOMER_MESSAGING_AND_FINANCE_MUTATIONS_MUST_REMAIN_DISABLED';
  end if;

  if v_global is false and v_task_intake is true and v_manual is true then
    return pg_catalog.jsonb_build_object(
      'ok',true,'already_active',true,'execution_mode','MANUAL_FREE_TIER',
      'global_pause',false,'task_intake_enabled',true,'manual_execution_enabled',true,
      'integration_pause',true,'ai_execution_enabled',false,'test_mode',true,
      'external_customer_messaging',false,'finance_mutations',false
    );
  end if;

  update public.ehos_system_controls set enabled=false
  where key='global_pause';
  update public.ehos_system_controls set enabled=true
  where key in ('task_intake_enabled','manual_execution_enabled');

  insert into public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  )
  values(
    v_exodus,v_actor,'ZERO_COST_MANUAL_LANE_ACTIVATED','ehos_system_controls',null,
    pg_catalog.jsonb_build_object(
      'reason',btrim(p_reason),
      'execution_mode','MANUAL_FREE_TIER',
      'global_pause',false,
      'task_intake_enabled',true,
      'manual_execution_enabled',true,
      'integration_pause',true,
      'ai_execution_enabled',false,
      'ai_provider_execution',false,
      'test_mode',true,
      'external_customer_messaging',false,
      'finance_mutations',false,
      'external_api_called',false,
      'declared_execution_budget_zar',0
    )
  );

  return pg_catalog.jsonb_build_object(
    'ok',true,'already_active',false,'execution_mode','MANUAL_FREE_TIER',
    'global_pause',false,'task_intake_enabled',true,'manual_execution_enabled',true,
    'integration_pause',true,'ai_execution_enabled',false,'test_mode',true,
    'external_customer_messaging',false,'finance_mutations',false,
    'declared_execution_budget_zar',0
  );
end;
$function$
;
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
  v_manual_task uuid;
  v_manual_run uuid;
  v_manual_recovery_task uuid;
  v_manual_recovery_run uuid;
  v_manual_evidence uuid;
  v_manual_request uuid;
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
  v_task_intake_control boolean:=false;
  v_manual_control boolean:=false;
  v_manual_run_idem boolean:=false;
  v_manual_heartbeat boolean:=false;
  v_manual_completion boolean:=false;
  v_manual_approval boolean:=false;
  v_manual_recovery boolean:=false;
  v_manual_completion_idem boolean:=false;
  v_manual_start_key_conflict boolean:=false;
  v_task_payload_conflict boolean:=false;
  v_manual_recovery_idem boolean:=false;
  v_manual_lane_activated boolean:=false;
  v_manual_lane_deactivated boolean:=false;
  v_manual_lane_no_operator_blocked boolean:=false;
  v_manual_lane_auto_paused boolean:=false;
  v_task_integration_guard boolean:=false;
  v_start_integration_guard boolean:=false;
  v_heartbeat_integration_guard boolean:=false;
  v_complete_integration_guard boolean:=false;
  v_operator_membership_id uuid;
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

    update public.ehos_memberships set is_active=false
      where company_id=v_exodus and user_id=v_operator and role_code='operator';
    v_out:=public.ehos_activate_manual_lane(
      'ACTIVATE ZERO-COST MANUAL LANE',
      'Acceptance fixture proves the founder may operate without a second human account.'
    );
    v_manual_lane_no_operator_blocked:=coalesce((v_out->>'ok')::boolean,false)
      and (v_out->>'global_pause')::boolean=false
      and (v_out->>'task_intake_enabled')::boolean=true
      and (v_out->>'manual_execution_enabled')::boolean=true
      and (v_out->>'integration_pause')::boolean=true
      and (v_out->>'ai_execution_enabled')::boolean=false
      and (v_out->>'test_mode')::boolean=true;
    if not v_manual_lane_no_operator_blocked then
      raise exception using errcode='P0001',message='FOUNDER_ONLY_ACTIVATION_FAILED';
    end if;
    update public.ehos_memberships set is_active=true
      where company_id=v_exodus and user_id=v_operator and role_code='operator';

    v_out:=public.ehos_activate_manual_lane(
      'ACTIVATE ZERO-COST MANUAL LANE',
      'Acceptance fixture verifies restricted R0 manual lane activation.'
    );
    v_manual_lane_activated:=coalesce((v_out->>'ok')::boolean,false)
      and v_out->>'execution_mode'='MANUAL_FREE_TIER'
      and (v_out->>'global_pause')::boolean=false
      and (v_out->>'task_intake_enabled')::boolean=true
      and (v_out->>'manual_execution_enabled')::boolean=true
      and (v_out->>'integration_pause')::boolean=true
      and (v_out->>'ai_execution_enabled')::boolean=false
      and (v_out->>'test_mode')::boolean=true;

    perform pg_catalog.set_config('request.jwt.claim.sub',v_operator::text,true);
    perform pg_catalog.set_config('request.jwt.claims',
      pg_catalog.jsonb_build_object('sub',v_operator::text,'role','authenticated','aal','aal2')::text,true);
    v_tenant:=private.ehos_has_company_access(v_exodus) and not private.ehos_has_company_access(v_aion);

    update public.ehos_system_controls set enabled=true where key='global_pause';
    update public.ehos_system_controls set enabled=true where key='task_intake_enabled';
    update public.ehos_system_controls set enabled=true where key='manual_execution_enabled';
    update public.ehos_feature_flags set enabled=false where key='ai_provider_execution';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic global pause test',1::smallint,'LOW','accept-global-'||v_suffix);
      raise exception using errcode='P0001',message='GLOBAL_PAUSE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='GLOBAL_PAUSE_ACTIVE' then v_global:=true; else raise; end if;
    end;

    update public.ehos_system_controls set enabled=false where key='global_pause';

    update public.ehos_system_controls set enabled=false where key='task_intake_enabled';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic disabled task intake test',1::smallint,'LOW','accept-intake-off-'||v_suffix);
      raise exception using errcode='P0001',message='TASK_INTAKE_DISABLED_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='TASK_INTAKE_DISABLED' then v_task_intake_control:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=true where key='task_intake_enabled';

    update public.ehos_system_controls set enabled=false where key='integration_pause';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic task intake with integrations unpaused',1::smallint,'LOW','accept-integration-intake-guard-'||v_suffix);
      raise exception using errcode='P0001',message='TASK_INTAKE_INTEGRATION_GUARD_NOT_ENFORCED';
    exception when others then
      if sqlerrm='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED' then v_task_integration_guard:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=true where key='integration_pause';

    v_out:=public.ehos_create_task(v_exodus,'Synthetic manual intake while integrations paused',1::smallint,'LOW','accept-integration-'||v_suffix);
    v_manual_task:=(v_out->'task'->>'id')::uuid;
    v_integration:=coalesce((v_out->>'created')::boolean,false)
      and (select enabled from public.ehos_system_controls where key='integration_pause');

    update public.ehos_system_controls set enabled=true where key='ai_execution_enabled';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic disabled AI provider test',1::smallint,'LOW','accept-ai-disabled-'||v_suffix);
      raise exception using errcode='P0001',message='AI_DISABLED_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE' then v_ai:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=false where key='ai_execution_enabled';

    perform public.ehos_transition_task(v_manual_task,'SCOPED','acceptance manual scope');
    perform public.ehos_transition_task(v_manual_task,'QUEUED','acceptance manual queue');

    update public.ehos_system_controls set enabled=false where key='manual_execution_enabled';
    begin
      perform public.ehos_start_manual_execution(v_manual_task,'accept-manual-disabled-'||v_suffix);
      raise exception using errcode='P0001',message='MANUAL_EXECUTION_DISABLED_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='MANUAL_EXECUTION_DISABLED' then v_manual_control:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=true where key='manual_execution_enabled';

    update public.ehos_system_controls set enabled=false where key='integration_pause';
    begin
      perform public.ehos_start_manual_execution(v_manual_task,'accept-integration-start-guard-'||v_suffix);
      raise exception using errcode='P0001',message='MANUAL_START_INTEGRATION_GUARD_NOT_ENFORCED';
    exception when others then
      if sqlerrm='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED' then v_start_integration_guard:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=true where key='integration_pause';

    v_out:=public.ehos_start_manual_execution(v_manual_task,'accept-manual-run-'||v_suffix);
    v_manual_run:=(v_out->>'run_id')::uuid;
    v_out:=public.ehos_start_manual_execution(v_manual_task,'accept-manual-run-'||v_suffix);
    v_manual_run_idem:=coalesce((v_out->>'idempotent_replay')::boolean,false)
      and (v_out->>'run_id')::uuid=v_manual_run;

    update public.ehos_system_controls set enabled=false where key='integration_pause';
    begin
      perform public.ehos_heartbeat_manual_execution(v_manual_run,
        pg_catalog.jsonb_build_object('stage','ACCEPTANCE','checkpoint','integration guard'));
      raise exception using errcode='P0001',message='MANUAL_HEARTBEAT_INTEGRATION_GUARD_NOT_ENFORCED';
    exception when others then
      if sqlerrm='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED' then v_heartbeat_integration_guard:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=true where key='integration_pause';

    v_out:=public.ehos_heartbeat_manual_execution(v_manual_run,
      pg_catalog.jsonb_build_object('stage','ACCEPTANCE','checkpoint','heartbeat'));
    v_manual_heartbeat:=coalesce((v_out->>'ok')::boolean,false)
      and (v_out->>'lease_expires_at') is not null;

    update public.ehos_system_controls set enabled=false where key='integration_pause';
    begin
      perform public.ehos_complete_manual_execution(
        v_manual_run,
        'Synthetic manual execution output. It records a zero-cost, manually operated free-tier result for acceptance testing.',
        null,null,true
      );
      raise exception using errcode='P0001',message='MANUAL_COMPLETION_INTEGRATION_GUARD_NOT_ENFORCED';
    exception when others then
      if sqlerrm='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED' then v_complete_integration_guard:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=true where key='integration_pause';

    v_out:=public.ehos_complete_manual_execution(
      v_manual_run,
      'Synthetic manual execution output. It records a zero-cost, manually operated free-tier result for acceptance testing.',
      null,null,true
    );
    v_manual_evidence:=(v_out->>'evidence_id')::uuid;
    v_manual_completion:=coalesce((v_out->>'ok')::boolean,false)
      and v_out->>'run_status'='SUCCEEDED'
      and v_out->>'task_status'='WAITING FOR REVIEW'
      and v_out->>'evidence_status'='PENDING'
      and (v_out->>'declared_cost_zar')::numeric=0;

    v_out:=public.ehos_complete_manual_execution(
      v_manual_run,
      'Synthetic manual execution output. It records a zero-cost, manually operated free-tier result for acceptance testing.',
      null,null,true
    );
    v_manual_completion_idem:=coalesce((v_out->>'idempotent_replay')::boolean,false)
      and (v_out->>'evidence_id')::uuid=v_manual_evidence;

    v_out:=public.ehos_submit_for_founder(
      v_manual_task,
      'Synthetic zero-cost manual execution result',
      'Verify the manual output and independently approve the governed acceptance task',
      'Acceptance fixture only; no external action or provider API call.'
    );
    v_manual_request:=(v_out->>'approval_request_id')::uuid;

    v_out:=public.ehos_create_task(v_exodus,'Acceptance manual lease recovery task',1::smallint,'LOW','accept-manual-recovery-'||v_suffix);
    v_manual_recovery_task:=(v_out->'task'->>'id')::uuid;
    begin
      perform public.ehos_start_manual_execution(v_manual_recovery_task,'accept-manual-run-'||v_suffix);
      raise exception using errcode='P0001',message='MANUAL_RUN_KEY_TASK_BINDING_NOT_ENFORCED';
    exception when others then
      if sqlerrm='MANUAL_RUN_IDEMPOTENCY_KEY_REUSED_FOR_DIFFERENT_TASK' then v_manual_start_key_conflict:=true; else raise; end if;
    end;
    perform public.ehos_transition_task(v_manual_recovery_task,'SCOPED','scope recovery test');
    perform public.ehos_transition_task(v_manual_recovery_task,'QUEUED','queue recovery test');
    v_out:=public.ehos_start_manual_execution(v_manual_recovery_task,'accept-manual-expiry-'||v_suffix);
    v_manual_recovery_run:=(v_out->>'run_id')::uuid;
    update public.ehos_agent_runs
      set lease_expires_at=pg_catalog.clock_timestamp()-interval '1 minute'
      where id=v_manual_recovery_run;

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
    begin
      perform public.ehos_create_task(v_exodus,'Changed request with the same idempotency key',1::smallint,'LOW','accept-idem-'||v_suffix);
      raise exception using errcode='P0001',message='TASK_IDEMPOTENCY_PAYLOAD_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_TASK_PAYLOAD' then v_task_payload_conflict:=true; else raise; end if;
    end;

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

    perform public.ehos_verify_evidence(v_manual_evidence,'VERIFIED',null);
    perform public.ehos_decide_approval(v_manual_request,'APPROVE','Synthetic independent founder approval of manual zero-cost execution');
    v_manual_approval:=exists(
      select 1 from public.ehos_tasks where id=v_manual_task and status='COMPLETED'
    );

    v_out:=public.ehos_recover_expired_manual_execution(
      v_manual_recovery_run,
      'Acceptance test: expired manual lease recovered by the founder.'
    );
    v_manual_recovery:=coalesce((v_out->>'ok')::boolean,false)
      and v_out->>'run_status'='TIMED_OUT'
      and v_out->>'task_status'='BLOCKED';
    v_out:=public.ehos_recover_expired_manual_execution(
      v_manual_recovery_run,
      'Acceptance test: replay the same expired manual run recovery.'
    );
    v_manual_recovery_idem:=coalesce((v_out->>'idempotent_replay')::boolean,false)
      and v_out->>'run_status'='TIMED_OUT';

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

    v_out:=public.ehos_activate_manual_lane(
      'ACTIVATE ZERO-COST MANUAL LANE',
      'Acceptance fixture reopens the lane to prove the last-operator revocation auto-pause.'
    );
    if coalesce((v_out->>'ok')::boolean,false) is not true
      or (v_out->>'global_pause')::boolean is distinct from false
      or (v_out->>'task_intake_enabled')::boolean is distinct from true
      or (v_out->>'manual_execution_enabled')::boolean is distinct from true then
      raise exception using errcode='P0001',message='AUTO_PAUSE_PRECONDITION_ACTIVATION_FAILED';
    end if;

    select id into v_operator_membership_id
      from public.ehos_memberships
      where company_id=v_exodus and user_id=v_operator and role_code='operator' and is_active;
    v_out:=public.ehos_revoke_company_membership(
      v_operator_membership_id,
      'Acceptance fixture revokes the last independent operator membership.'
    );
    v_manual_lane_auto_paused:=
      coalesce((select enabled from public.ehos_system_controls where key='global_pause'),false)
      and not coalesce((select enabled from public.ehos_system_controls where key='task_intake_enabled'),true)
      and not coalesce((select enabled from public.ehos_system_controls where key='manual_execution_enabled'),true)
      and exists(
        select 1 from public.ehos_audit_events
        where company_id=v_exodus
          and event_type='MANUAL_LANE_AUTO_PAUSED_NO_INDEPENDENT_OPERATOR'
          and payload->>'revoked_membership_id'=v_operator_membership_id::text
      );

    v_out:=public.ehos_deactivate_manual_lane(
      'Acceptance fixture verifies emergency manual lane deactivation.'
    );
    v_manual_lane_deactivated:=coalesce((v_out->>'ok')::boolean,false)
      and (v_out->>'global_pause')::boolean=true
      and (v_out->>'task_intake_enabled')::boolean=false
      and (v_out->>'manual_execution_enabled')::boolean=false;

    v_chain:=private.ehos_verify_audit_chain_internal();
    v_tests:=pg_catalog.jsonb_build_object(
      'global_pause_blocks_task_creation',v_global,
      'task_intake_control_blocks_task_creation',v_task_intake_control,
      'integration_pause_does_not_block_internal_manual_intake',v_integration,
      'ai_execution_flag_blocks_manual_intake',v_ai,
      'manual_execution_control_blocks_run_start',v_manual_control,
      'manual_run_idempotency',v_manual_run_idem,
      'manual_run_heartbeat',v_manual_heartbeat,
      'manual_run_zero_cost_completion_and_pending_evidence',v_manual_completion,
      'manual_run_completion_idempotency',v_manual_completion_idem,
      'manual_run_start_key_task_binding',v_manual_start_key_conflict,
      'task_idempotency_payload_binding',v_task_payload_conflict,
      'manual_run_independent_founder_approval',v_manual_approval,
      'expired_manual_run_recovery',v_manual_recovery,
      'manual_run_recovery_idempotency',v_manual_recovery_idem,
      'manual_lane_founder_only_activation',v_manual_lane_no_operator_blocked,
      'manual_lane_founder_aal2_activation',v_manual_lane_activated,
      'manual_lane_auto_pauses_after_last_operator_revoked',v_manual_lane_auto_paused,
      'task_intake_requires_integration_pause',v_task_integration_guard,
      'manual_start_requires_integration_pause',v_start_integration_guard,
      'manual_heartbeat_requires_integration_pause',v_heartbeat_integration_guard,
      'manual_completion_requires_integration_pause',v_complete_integration_guard,
      'manual_lane_founder_aal2_emergency_deactivation',v_manual_lane_deactivated,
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
;
commit;
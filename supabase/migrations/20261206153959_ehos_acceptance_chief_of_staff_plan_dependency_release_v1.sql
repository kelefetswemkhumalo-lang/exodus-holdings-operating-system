create or replace function private.ehos_acceptance_test_internal()
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$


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
  v_founder_cos_task uuid;
  v_founder_cos_run uuid;
  v_founder_cos_first jsonb;
  v_founder_cos_replay jsonb;
  v_founder_cos_reviewed boolean:=false;
  v_founder_cos_review_idempotent boolean:=false;
  v_founder_cos_not_independent boolean:=false;
  v_founder_cos_task_completed boolean:=false;
  v_cos_plan jsonb;
  v_cos_plan_id uuid;
  v_cos_root_task uuid;
  v_cos_dependent_task uuid;
  v_cos_synthesis_task uuid;
  v_cos_child_run uuid;
  v_cos_child_result jsonb;
  v_cos_release jsonb;
  v_cos_plan_acceptance boolean:=false;
  v_cos_plan_replay boolean:=false;
  v_cos_root_queued boolean:=false;
  v_cos_dependent_released boolean:=false;
  v_cos_synthesis_waits boolean:=false;
  v_cos_synthesis_released boolean:=false;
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

    -- Founder-only Chief of Staff execution and founder acceptance test.
    -- At this point the synthetic operator has been revoked and the lane auto-paused.
    -- The synthetic founder must be able to reopen and complete work without a second human.
    v_out:=public.ehos_activate_manual_lane(
      'ACTIVATE ZERO-COST MANUAL LANE',
      'Acceptance fixture proves founder-only Chief of Staff execution and review.'
    );
    if coalesce((v_out->>'ok')::boolean,false) is not true
      or (v_out->>'global_pause')::boolean is distinct from false
      or (v_out->>'task_intake_enabled')::boolean is distinct from true
      or (v_out->>'manual_execution_enabled')::boolean is distinct from true then
      raise exception using errcode='P0001',message='FOUNDER_ONLY_COS_ACTIVATION_FAILED';
    end if;

    v_out:=public.ehos_create_task(
      v_aion,
      'Acceptance AION Chief of Staff planning task',
      15::smallint,
      'LOW',
      'accept-founder-cos-'||v_suffix
    );
    v_founder_cos_task:=(v_out->'task'->>'id')::uuid;
    perform public.ehos_transition_task(v_founder_cos_task,'SCOPED','Founder-only CoS acceptance scope');
    perform public.ehos_transition_task(v_founder_cos_task,'QUEUED','Founder-only CoS acceptance queue');

    v_out:=public.ehos_start_manual_execution(v_founder_cos_task,'accept-founder-cos-run-'||v_suffix);
    v_founder_cos_run:=(v_out->>'run_id')::uuid;
    if coalesce((v_out->>'ok')::boolean,false) is not true
      or v_out->>'execution_mode'<>'MANUAL_FREE_TIER'
      or coalesce((v_out->>'provider_api_called')::boolean,true) is not false
      or not exists(
        select 1 from public.ehos_agent_runs
        where id=v_founder_cos_run
          and claimed_by_user_id=v_founder
          and agent_number=15
          and execution_mode='MANUAL_FREE_TIER'
          and metering_status='NOT_METERED'
      ) then
      raise exception using errcode='P0001',message='FOUNDER_ONLY_COS_RUN_START_FAILED';
    end if;

    v_founder_cos_first:=public.ehos_complete_manual_execution(
      v_founder_cos_run,
      'Synthetic Chief of Staff output for founder-only acceptance. This rollback-only test validates provenance, risk disclosure, source review and founder decision capture.',
      null,null,true
    );
    if coalesce((v_founder_cos_first->>'ok')::boolean,false) is not true
      or v_founder_cos_first->>'run_status'<>'SUCCEEDED'
      or v_founder_cos_first->>'evidence_status'<>'PENDING'
      or (v_founder_cos_first->>'declared_cost_zar')::numeric<>0 then
      raise exception using errcode='P0001',message='FOUNDER_ONLY_COS_COMPLETION_FAILED';
    end if;

    v_cos_plan:=pg_catalog.jsonb_build_object(
      'version','1.0',
      'objective','Coordinate AION operations and risk review into a founder-ready decision report.',
      'work_items',pg_catalog.jsonb_build_array(
        pg_catalog.jsonb_build_object(
          'ref','ops',
          'title','AION operations workflow review',
          'objective','Review one synthetic AION operating workflow, its sequence, dependencies, control points and measurable completion criteria.',
          'agent_number',1,
          'priority','LOW',
          'acceptance_criteria',pg_catalog.jsonb_build_array(
            'The workflow stages and owner responsibilities are identified.',
            'Control points, dependencies and unresolved assumptions are recorded.'
          )
        ),
        pg_catalog.jsonb_build_object(
          'ref','risk',
          'title','AION risk control review',
          'objective','Review the synthetic AION workflow for operational, data-integrity and compliance risks after the operations work item is completed.',
          'agent_number',5,
          'priority','LOW',
          'depends_on',pg_catalog.jsonb_build_array('ops'),
          'acceptance_criteria',pg_catalog.jsonb_build_array(
            'Material risks and control gaps are documented with severity.',
            'Each proposed mitigation has an owner and a verifiable acceptance test.'
          )
        )
      )
    );

    v_founder_cos_first:=public.ehos_accept_chief_of_staff_plan(
      v_founder_cos_run,
      v_cos_plan,
      'Acceptance fixture: approve the two-stage AION operations and risk plan after schema, provenance, assignment and dependency validation.'
    );
    v_cos_plan_id:=(v_founder_cos_first->>'plan_id')::uuid;
    v_cos_root_task:=(v_founder_cos_first->'child_task_map'->'work_items'->>'ops')::uuid;
    v_cos_dependent_task:=(v_founder_cos_first->'child_task_map'->'work_items'->>'risk')::uuid;
    v_cos_synthesis_task:=(v_founder_cos_first->'child_task_map'->>'synthesis_task_id')::uuid;

    v_cos_plan_acceptance:=coalesce((v_founder_cos_first->>'ok')::boolean,false)
      and v_founder_cos_first->>'status'='ACCEPTED'
      and (v_founder_cos_first->>'task_count')::integer=2
      and jsonb_array_length(v_founder_cos_first->'root_task_ids_queued')=1
      and v_cos_plan_id is not null
      and v_cos_root_task is not null
      and v_cos_dependent_task is not null
      and v_cos_synthesis_task is not null
      and exists(
        select 1 from public.ehos_chief_of_staff_plans
        where id=v_cos_plan_id
          and parent_task_id=v_founder_cos_task
          and parent_run_id=v_founder_cos_run
          and accepted_by=v_founder
      );
    v_founder_cos_reviewed:=v_cos_plan_acceptance
      and (select status='COMPLETED' from public.ehos_tasks where id=v_founder_cos_task);
    v_founder_cos_not_independent:=(v_founder_cos_first->>'independent_second_person_review')='false';

    v_founder_cos_replay:=public.ehos_accept_chief_of_staff_plan(
      v_founder_cos_run,
      v_cos_plan,
      'Acceptance fixture: approve the two-stage AION operations and risk plan after schema, provenance, assignment and dependency validation.'
    );
    v_cos_plan_replay:=coalesce((v_founder_cos_replay->>'idempotent_replay')::boolean,false)
      and v_founder_cos_replay->>'plan_id'=v_founder_cos_first->>'plan_id'
      and v_founder_cos_replay->'child_task_map'=v_founder_cos_first->'child_task_map';
    v_founder_cos_review_idempotent:=v_cos_plan_replay;

    v_cos_root_queued:=exists(
      select 1 from public.ehos_tasks where id=v_cos_root_task and status='QUEUED'
    ) and exists(
      select 1 from public.ehos_tasks where id=v_cos_dependent_task and status='SCOPED'
    ) and exists(
      select 1 from public.ehos_tasks where id=v_cos_synthesis_task and status='SCOPED'
    );

    v_founder_cos_task_completed:=v_founder_cos_reviewed
      and exists(
        select 1 from public.ehos_approval_requests
        where id=(v_founder_cos_first->>'approval_request_id')::uuid
          and proposed_by_user_id is null
          and proposed_by_agent_number=15
          and source_agent_run_id=v_founder_cos_run
          and review_mode='FOUNDER_REVIEW_OF_AGENT_OUTPUT'
          and status='APPROVED'
      ) and exists(
        select 1 from public.ehos_evidence_items
        where task_id=v_founder_cos_task
          and verification_status='VERIFIED'
          and verified_by=v_founder
      );

    -- Complete the root specialist task; only its dependent specialist should be released.
    v_out:=public.ehos_start_manual_execution(v_cos_root_task,'accept-cos-root-'||v_suffix);
    v_cos_child_run:=(v_out->>'run_id')::uuid;
    v_cos_child_result:=public.ehos_complete_manual_execution(
      v_cos_child_run,
      'Synthetic AION operations output. Workflow stages, owner responsibilities, control points and dependencies were checked for the rollback-only test.',
      null,null,true
    );
    if coalesce((v_cos_child_result->>'ok')::boolean,false) is not true
      or v_cos_child_result->>'task_status'<>'WAITING FOR REVIEW' then
      raise exception using errcode='P0001',message='CHIEF_OF_STAFF_ROOT_SPECIALIST_COMPLETION_FAILED';
    end if;
    v_out:=public.ehos_founder_review_manual_result(
      v_cos_child_run,
      'APPROVE',
      'Acceptance fixture: operations deliverable satisfies the synthetic plan criteria and may release the dependent risk work.'
    );
    if coalesce((v_out->>'ok')::boolean,false) is not true
      or v_out->>'task_status'<>'COMPLETED' then
      raise exception using errcode='P0001',message='CHIEF_OF_STAFF_ROOT_SPECIALIST_REVIEW_FAILED';
    end if;
    v_cos_release:=public.ehos_release_ready_chief_of_staff_tasks(v_cos_plan_id);
    v_cos_dependent_released:=coalesce((v_cos_release->>'queued_count')::integer,0)=1
      and exists(select 1 from public.ehos_tasks where id=v_cos_dependent_task and status='QUEUED')
      and exists(select 1 from public.ehos_tasks where id=v_cos_synthesis_task and status='SCOPED');

    -- Complete the dependent risk task; synthesis can queue only after both work items finish.
    v_out:=public.ehos_start_manual_execution(v_cos_dependent_task,'accept-cos-risk-'||v_suffix);
    v_cos_child_run:=(v_out->>'run_id')::uuid;
    v_cos_child_result:=public.ehos_complete_manual_execution(
      v_cos_child_run,
      'Synthetic AION risk output. Risk severity, control gaps, accountable owners and verifiable mitigations were checked for the rollback-only test.',
      null,null,true
    );
    if coalesce((v_cos_child_result->>'ok')::boolean,false) is not true
      or v_cos_child_result->>'task_status'<>'WAITING FOR REVIEW' then
      raise exception using errcode='P0001',message='CHIEF_OF_STAFF_DEPENDENT_SPECIALIST_COMPLETION_FAILED';
    end if;
    v_out:=public.ehos_founder_review_manual_result(
      v_cos_child_run,
      'APPROVE',
      'Acceptance fixture: risk deliverable satisfies the synthetic plan criteria and all specialist dependencies are complete.'
    );
    if coalesce((v_out->>'ok')::boolean,false) is not true
      or v_out->>'task_status'<>'COMPLETED' then
      raise exception using errcode='P0001',message='CHIEF_OF_STAFF_DEPENDENT_SPECIALIST_REVIEW_FAILED';
    end if;
    v_cos_release:=public.ehos_release_ready_chief_of_staff_tasks(v_cos_plan_id);
    v_cos_synthesis_waits:=exists(
      select 1 from public.ehos_tasks where id=v_cos_synthesis_task and status='SCOPED'
    );
    v_cos_synthesis_released:=coalesce((v_cos_release->>'queued_count')::integer,0)=1
      and exists(select 1 from public.ehos_tasks where id=v_cos_synthesis_task and status='QUEUED');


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
      'founder_only_chief_of_staff_run_started',v_founder_cos_run is not null,
      'founder_only_chief_of_staff_review_recorded',v_founder_cos_reviewed,
      'founder_only_chief_of_staff_review_idempotent',v_founder_cos_review_idempotent,
      'founder_only_review_not_misrepresented_as_independent',v_founder_cos_not_independent,
      'founder_only_chief_of_staff_task_completed',v_founder_cos_task_completed,
      'chief_of_staff_plan_acceptance_creates_task_graph',v_cos_plan_acceptance,
      'chief_of_staff_plan_acceptance_is_idempotent',v_cos_plan_replay,
      'chief_of_staff_plan_founder_approval_completes_parent',v_founder_cos_task_completed,
      'chief_of_staff_root_task_queued_and_dependencies_held',v_cos_root_queued,
      'chief_of_staff_dependency_released_after_root_completion',v_cos_dependent_released,
      'chief_of_staff_synthesis_released_after_all_specialists',v_cos_synthesis_released,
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


$function$;
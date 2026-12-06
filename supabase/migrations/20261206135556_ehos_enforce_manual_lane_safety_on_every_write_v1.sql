-- Re-check external integration, AI/API, customer-messaging and finance controls at every manual execution step.
CREATE OR REPLACE FUNCTION private.ehos_create_task_internal(p_company_id uuid, p_instruction text, p_agent_number smallint, p_priority text, p_idempotency_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid := auth.uid();
  v_role text;
  v_company public.ehos_companies%rowtype;
  v_agent public.ehos_agents%rowtype;
  v_workspace public.ehos_workspaces%rowtype;
  v_existing public.ehos_tasks%rowtype;
  v_task public.ehos_tasks%rowtype;
  v_control boolean;
begin
  if v_user is null then
    raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED';
  end if;

  if p_company_id is null or p_instruction is null
    or length(btrim(p_instruction))<5 or length(p_instruction)>10000
    or p_priority is null or p_priority not in ('LOW','MEDIUM','HIGH','CRITICAL')
    or p_agent_number is null
    or p_idempotency_key is null or length(p_idempotency_key)<12 or length(p_idempotency_key)>128 then
    raise exception using errcode='22023',message='INVALID_TASK_INPUT';
  end if;

  select m.role_code into v_role from public.ehos_memberships m
  where m.company_id=p_company_id and m.user_id=v_user and m.is_active
    and m.role_code in ('founder','company_admin','operator')
  order by case m.role_code when 'founder' then 1 when 'company_admin' then 2 else 3 end limit 1;

  if v_role is null and not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;

  select * into v_existing from public.ehos_tasks
  where company_id=p_company_id and idempotency_key=p_idempotency_key;
  if found then
    if v_existing.objective is distinct from btrim(p_instruction)
      or v_existing.assigned_agent_number is distinct from p_agent_number
      or v_existing.priority is distinct from p_priority then
      raise exception using errcode='22023',message='IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_TASK_PAYLOAD';
    end if;
    return pg_catalog.jsonb_build_object('created',false,'idempotent_replay',true,'task',pg_catalog.to_jsonb(v_existing));
  end if;

  select * into v_company from public.ehos_companies where id=p_company_id and is_active;
  if not found then raise exception using errcode='P0002',message='COMPANY_NOT_FOUND_OR_INACTIVE'; end if;
  if v_company.is_paused then raise exception using errcode='55000',message='COMPANY_PAUSED'; end if;

  select * into v_workspace from public.ehos_workspaces
  where company_id=p_company_id and slug='default' and status='ACTIVE';
  if not found then raise exception using errcode='55000',message='ACTIVE_DEFAULT_WORKSPACE_REQUIRED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='require_mfa_for_governance';
  if coalesce(v_control,true) and not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;

  select enabled into v_control from public.ehos_system_controls where key='global_pause';
  if coalesce(v_control,true) then raise exception using errcode='55000',message='GLOBAL_PAUSE_ACTIVE'; end if;

  select enabled into v_control from public.ehos_system_controls where key='task_intake_enabled';
  if not coalesce(v_control,false) then raise exception using errcode='55000',message='TASK_INTAKE_DISABLED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='manual_execution_enabled';
  if not coalesce(v_control,false) then raise exception using errcode='55000',message='MANUAL_EXECUTION_DISABLED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='integration_pause';
  if not coalesce(v_control,false) then raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_control,false) then
    raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE';
  end if;

  select enabled into v_control from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_control,true) then
    raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED';
  end if;
  select enabled into v_control from public.ehos_feature_flags where key='external_customer_messaging';
  if coalesce(v_control,true) then raise exception using errcode='55000',message='CUSTOMER_MESSAGING_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_control from public.ehos_feature_flags where key='finance_mutations';
  if coalesce(v_control,true) then raise exception using errcode='55000',message='FINANCE_MUTATIONS_MUST_REMAIN_DISABLED'; end if;

  select * into v_agent from public.ehos_agents where agent_number=p_agent_number;
  if not found or not v_agent.is_enabled or v_agent.is_paused then
    raise exception using errcode='55000',message='AGENT_DISABLED_OR_PAUSED';
  end if;

  insert into public.ehos_tasks(
    company_id,workspace_id,assigned_agent_number,created_by,title,objective,priority,idempotency_key
  )
  values(
    p_company_id,v_workspace.id,p_agent_number,v_user,
    left(btrim(p_instruction),90),btrim(p_instruction),p_priority,p_idempotency_key
  )
  on conflict(company_id,idempotency_key) do nothing
  returning * into v_task;

  if v_task.id is null then
    select * into v_task from public.ehos_tasks where company_id=p_company_id and idempotency_key=p_idempotency_key;
    return pg_catalog.jsonb_build_object('created',false,'idempotent_replay',true,'task',pg_catalog.to_jsonb(v_task));
  end if;

  insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
  values(p_company_id,v_task.id,v_user,'TASK_RECEIVED',
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority,'workspace_id',v_workspace.id,'execution_mode','MANUAL_FREE_TIER'));

  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(p_company_id,v_user,'TASK_CREATED','ehos_tasks',v_task.id,
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority,'idempotency_key',p_idempotency_key,'execution_mode','MANUAL_FREE_TIER'));

  return pg_catalog.jsonb_build_object('created',true,'idempotent_replay',false,'task',pg_catalog.to_jsonb(v_task));
end;
$function$
;
CREATE OR REPLACE FUNCTION private.ehos_start_manual_execution_internal(p_task_id uuid, p_idempotency_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid := auth.uid();
  v_task public.ehos_tasks%rowtype;
  v_agent public.ehos_agents%rowtype;
  v_run public.ehos_agent_runs%rowtype;
  v_role text;
  v_enabled boolean;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_task_id is null or p_idempotency_key is null or length(p_idempotency_key) not between 12 and 128 then
    raise exception using errcode='22023',message='VALID_TASK_AND_IDEMPOTENCY_KEY_REQUIRED';
  end if;

  select enabled into v_enabled from public.ehos_system_controls where key='global_pause';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='GLOBAL_PAUSE_ACTIVE'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='manual_execution_enabled';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='MANUAL_EXECUTION_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='integration_pause';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_enabled,false) then raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='external_customer_messaging';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='CUSTOMER_MESSAGING_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='finance_mutations';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='FINANCE_MUTATIONS_MUST_REMAIN_DISABLED'; end if;

  select * into v_task from public.ehos_tasks where id=p_task_id for update;
  if not found then raise exception using errcode='P0002',message='TASK_NOT_FOUND'; end if;

  select role_code into v_role from public.ehos_memberships
  where company_id=v_task.company_id and user_id=v_user and is_active
    and role_code in ('founder','company_admin','operator')
  order by case role_code when 'founder' then 1 when 'company_admin' then 2 else 3 end limit 1;
  if v_role is null and not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;

  select * into v_run from public.ehos_agent_runs
  where company_id=v_task.company_id and execution_mode='MANUAL_FREE_TIER'
    and idempotency_key=p_idempotency_key
  for update;
  if found then
    if v_run.claimed_by_user_id is distinct from v_user then
      raise exception using errcode='42501',message='MANUAL_RUN_IDEMPOTENCY_KEY_OWNED_BY_ANOTHER_OPERATOR';
    end if;
    if v_run.task_id is distinct from p_task_id then
      raise exception using errcode='22023',message='MANUAL_RUN_IDEMPOTENCY_KEY_REUSED_FOR_DIFFERENT_TASK';
    end if;
    return pg_catalog.jsonb_build_object('ok',true,'created',false,'idempotent_replay',true,
      'run_id',v_run.id,'task_id',v_run.task_id,'run_status',v_run.status,'lease_expires_at',v_run.lease_expires_at);
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_task.id::text,0));

  select * into v_run from public.ehos_agent_runs
  where company_id=v_task.company_id and task_id=v_task.id
    and execution_mode='MANUAL_FREE_TIER' and status='RUNNING'
  for update;

  if found then
    if v_run.lease_expires_at is not null and v_run.lease_expires_at <= pg_catalog.clock_timestamp() then
      update public.ehos_agent_runs set status='TIMED_OUT',ended_at=pg_catalog.clock_timestamp(),
        error_code='MANUAL_LEASE_EXPIRED',error_message='Manual work lease expired; founder recovery is required.',
        lease_expires_at=null
      where id=v_run.id;
      if v_task.status='IN PROGRESS' then
        update public.ehos_tasks set status='BLOCKED' where id=v_task.id;
      end if;
      insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
      values(v_task.company_id,v_task.id,v_user,'MANUAL_RUN_LEASE_EXPIRED',
        pg_catalog.jsonb_build_object('run_id',v_run.id,'previous_owner',v_run.claimed_by_user_id));
      insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
      values(v_task.company_id,v_user,'MANUAL_RUN_LEASE_EXPIRED','ehos_agent_runs',v_run.id,
        pg_catalog.jsonb_build_object('task_id',v_task.id,'task_blocked',v_task.status='IN PROGRESS'));
      return pg_catalog.jsonb_build_object('ok',false,'code','MANUAL_RUN_EXPIRED','run_id',v_run.id,'task_id',v_task.id,'task_status','BLOCKED');
    end if;
    raise exception using errcode='55000',message='TASK_ALREADY_HAS_ACTIVE_MANUAL_RUN';
  end if;

  if v_task.status not in ('QUEUED','ASSIGNED','IN PROGRESS') then
    raise exception using errcode='55000',message='TASK_MUST_BE_QUEUED_ASSIGNED_OR_IN_PROGRESS';
  end if;
  if exists (
    select 1 from public.ehos_task_dependencies d
    join public.ehos_tasks parent on parent.id=d.depends_on_task_id and parent.company_id=d.company_id
    where d.company_id=v_task.company_id and d.task_id=v_task.id and parent.status<>'COMPLETED'
  ) then
    raise exception using errcode='55000',message='TASK_DEPENDENCIES_NOT_COMPLETED';
  end if;

  select * into v_agent from public.ehos_agents where agent_number=v_task.assigned_agent_number;
  if not found or not v_agent.is_enabled or v_agent.is_paused then
    raise exception using errcode='55000',message='AGENT_DISABLED_OR_PAUSED';
  end if;

  if v_task.status='QUEUED' then
    update public.ehos_tasks set status='ASSIGNED' where id=v_task.id;
  end if;
  if v_task.status in ('QUEUED','ASSIGNED') then
    update public.ehos_tasks set status='IN PROGRESS' where id=v_task.id;
  end if;

  insert into public.ehos_agent_runs(
    company_id,task_id,agent_number,provider,model_name,run_role,status,verification_status,
    prompt_tokens,completion_tokens,started_at,execution_mode,claimed_by_user_id,idempotency_key,
    heartbeat_at,lease_expires_at,last_checkpoint,declared_cost_zar,zero_cost_attested,metering_status
  )
  values(
    v_task.company_id,v_task.id,v_task.assigned_agent_number,'MANUAL_FREE_TIER','USER_SELECTED_FREE_UI',
    'SPECIALIST','RUNNING','HUMAN_REVIEW_REQUIRED',0,0,pg_catalog.clock_timestamp(),
    'MANUAL_FREE_TIER',v_user,p_idempotency_key,pg_catalog.clock_timestamp(),
    pg_catalog.clock_timestamp()+interval '30 minutes','{}'::jsonb,0,false,'NOT_METERED'
  )
  returning * into v_run;

  insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
  values(v_task.company_id,v_task.id,v_user,'MANUAL_RUN_STARTED',
    pg_catalog.jsonb_build_object('run_id',v_run.id,'agent_number',v_task.assigned_agent_number,'execution_mode','MANUAL_FREE_TIER','lease_expires_at',v_run.lease_expires_at));
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_task.company_id,v_user,'MANUAL_RUN_STARTED','ehos_agent_runs',v_run.id,
    pg_catalog.jsonb_build_object('task_id',v_task.id,'agent_number',v_task.assigned_agent_number,'cost_mode','ZERO_COST_MANUAL','external_api_called',false));

  return pg_catalog.jsonb_build_object('ok',true,'created',true,'idempotent_replay',false,
    'run_id',v_run.id,'task_id',v_task.id,'run_status',v_run.status,'lease_expires_at',v_run.lease_expires_at,
    'execution_mode','MANUAL_FREE_TIER','provider_api_called',false);
end;
$function$
;
CREATE OR REPLACE FUNCTION private.ehos_heartbeat_manual_execution_internal(p_run_id uuid, p_checkpoint jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid:=auth.uid();
  v_run public.ehos_agent_runs%rowtype;
  v_enabled boolean;
  v_new_lease timestamptz;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_run_id is null or p_checkpoint is null or jsonb_typeof(p_checkpoint)<>'object'
    or length(p_checkpoint::text)>5000 then
    raise exception using errcode='22023',message='INVALID_MANUAL_RUN_CHECKPOINT';
  end if;

  select enabled into v_enabled from public.ehos_system_controls where key='global_pause';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='GLOBAL_PAUSE_ACTIVE'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='manual_execution_enabled';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='MANUAL_EXECUTION_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='integration_pause';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_enabled,false) then raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='external_customer_messaging';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='CUSTOMER_MESSAGING_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='finance_mutations';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='FINANCE_MUTATIONS_MUST_REMAIN_DISABLED'; end if;

  select * into v_run from public.ehos_agent_runs where id=p_run_id for update;
  if not found or v_run.execution_mode<>'MANUAL_FREE_TIER' then
    raise exception using errcode='P0002',message='MANUAL_RUN_NOT_FOUND';
  end if;
  if v_run.claimed_by_user_id is distinct from v_user then
    raise exception using errcode='42501',message='MANUAL_RUN_OWNER_REQUIRED';
  end if;
  if not exists(
    select 1 from public.ehos_memberships m
    where m.company_id=v_run.company_id and m.user_id=v_user and m.is_active
      and m.role_code in ('founder','company_admin','operator')
  ) and not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;
  if v_run.status<>'RUNNING' then raise exception using errcode='55000',message='MANUAL_RUN_NOT_ACTIVE'; end if;
  if v_run.lease_expires_at is null or v_run.lease_expires_at<=pg_catalog.clock_timestamp() then
    raise exception using errcode='55000',message='MANUAL_RUN_LEASE_EXPIRED';
  end if;

  v_new_lease:=pg_catalog.clock_timestamp()+interval '30 minutes';
  update public.ehos_agent_runs set heartbeat_at=pg_catalog.clock_timestamp(),
    lease_expires_at=v_new_lease,last_checkpoint=p_checkpoint
  where id=p_run_id;

  return pg_catalog.jsonb_build_object('ok',true,'run_id',p_run_id,'heartbeat_at',pg_catalog.clock_timestamp(),'lease_expires_at',v_new_lease);
end;
$function$
;
CREATE OR REPLACE FUNCTION private.ehos_complete_manual_execution_internal(p_run_id uuid, p_result_summary text, p_source_uri text DEFAULT NULL::text, p_result_sha256 text DEFAULT NULL::text, p_zero_cost_attestation boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid:=auth.uid();
  v_run public.ehos_agent_runs%rowtype;
  v_task public.ehos_tasks%rowtype;
  v_artifact public.ehos_agent_artifacts%rowtype;
  v_evidence public.ehos_evidence_items%rowtype;
  v_enabled boolean;
  v_now timestamptz:=pg_catalog.clock_timestamp();
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_run_id is null or p_result_summary is null
    or length(btrim(p_result_summary))<20 or length(p_result_summary)>5000
    or (p_source_uri is not null and p_source_uri !~ '^https://')
    or (p_result_sha256 is not null and p_result_sha256 !~ '^[0-9a-f]{64}$')
    or coalesce(p_zero_cost_attestation,false) is not true then
    raise exception using errcode='22023',message='VALID_RESULT_AND_ZERO_COST_ATTESTATION_REQUIRED';
  end if;

  select enabled into v_enabled from public.ehos_system_controls where key='global_pause';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='GLOBAL_PAUSE_ACTIVE'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='manual_execution_enabled';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='MANUAL_EXECUTION_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='integration_pause';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_enabled,false) then raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='external_customer_messaging';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='CUSTOMER_MESSAGING_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='finance_mutations';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='FINANCE_MUTATIONS_MUST_REMAIN_DISABLED'; end if;

  select * into v_run from public.ehos_agent_runs where id=p_run_id for update;
  if not found or v_run.execution_mode<>'MANUAL_FREE_TIER' then
    raise exception using errcode='P0002',message='MANUAL_RUN_NOT_FOUND';
  end if;
  if v_run.claimed_by_user_id is distinct from v_user then
    raise exception using errcode='42501',message='MANUAL_RUN_OWNER_REQUIRED';
  end if;
  if not exists(
    select 1 from public.ehos_memberships m
    where m.company_id=v_run.company_id and m.user_id=v_user and m.is_active
      and m.role_code in ('founder','company_admin','operator')
  ) and not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;

  if v_run.status='SUCCEEDED' then
    if v_run.zero_cost_attested is distinct from true
      or v_run.result_summary is distinct from btrim(p_result_summary)
      or v_run.result_sha256 is distinct from p_result_sha256
      or v_run.last_checkpoint->>'completion_source_uri' is distinct from p_source_uri then
      raise exception using errcode='22023',message='MANUAL_RUN_ALREADY_COMPLETED_WITH_DIFFERENT_PAYLOAD';
    end if;
    if v_run.last_checkpoint->>'completion_artifact_id' is null
      or v_run.last_checkpoint->>'completion_evidence_id' is null then
      raise exception using errcode='XX000',message='MANUAL_RUN_COMPLETION_REFERENCE_MISSING';
    end if;
    select * into v_artifact from public.ehos_agent_artifacts
    where id=(v_run.last_checkpoint->>'completion_artifact_id')::uuid
      and agent_run_id=v_run.id and task_id=v_run.task_id;
    if not found then raise exception using errcode='XX000',message='MANUAL_RUN_ARTIFACT_REFERENCE_INVALID'; end if;
    select * into v_evidence from public.ehos_evidence_items
    where id=(v_run.last_checkpoint->>'completion_evidence_id')::uuid
      and task_id=v_run.task_id and submitted_by=v_user;
    if not found then raise exception using errcode='XX000',message='MANUAL_RUN_EVIDENCE_REFERENCE_INVALID'; end if;
    return pg_catalog.jsonb_build_object(
      'ok',true,'idempotent_replay',true,'run_id',v_run.id,'task_id',v_run.task_id,
      'artifact_id',v_artifact.id,'evidence_id',v_evidence.id,'run_status','SUCCEEDED',
      'task_status','WAITING FOR REVIEW','evidence_status','PENDING','declared_cost_zar',0,
      'zero_cost_attested',true,'founder_review_required',true
    );
  end if;
  if v_run.status<>'RUNNING' then raise exception using errcode='55000',message='MANUAL_RUN_NOT_ACTIVE'; end if;
  if v_run.lease_expires_at is null or v_run.lease_expires_at<=v_now then
    raise exception using errcode='55000',message='MANUAL_RUN_LEASE_EXPIRED';
  end if;

  select * into v_task from public.ehos_tasks where id=v_run.task_id and company_id=v_run.company_id for update;
  if not found or v_task.status<>'IN PROGRESS' then
    raise exception using errcode='55000',message='TASK_NOT_IN_MANUAL_EXECUTION';
  end if;

  insert into public.ehos_agent_artifacts(company_id,task_id,agent_run_id,artifact_type,content,content_sha256)
  values(v_run.company_id,v_task.id,v_run.id,'MANUAL_RESULT',
    pg_catalog.jsonb_build_object(
      'summary',btrim(p_result_summary),
      'source_uri',p_source_uri,
      'result_sha256',p_result_sha256,
      'execution_mode','MANUAL_FREE_TIER',
      'provider_api_called',false,
      'zero_cost_attested',true,
      'completed_by',v_user,
      'created_at',v_now
    ),p_result_sha256)
  returning * into v_artifact;

  insert into public.ehos_evidence_items(company_id,task_id,submitted_by,evidence_type,source_uri,sha256_hex,description)
  values(v_run.company_id,v_task.id,v_user,'HUMAN_ATTESTATION',p_source_uri,p_result_sha256,
    left('Manual execution output submitted for independent review: '||btrim(p_result_summary),2000))
  returning * into v_evidence;

  update public.ehos_agent_runs set status='SUCCEEDED',verification_status='HUMAN_REVIEW_REQUIRED',
    ended_at=v_now,heartbeat_at=v_now,lease_expires_at=null,
    result_summary=btrim(p_result_summary),result_sha256=p_result_sha256,
    declared_cost_zar=0,zero_cost_attested=true,metering_status='NOT_METERED',
    last_checkpoint=coalesce(last_checkpoint,'{}'::jsonb) || pg_catalog.jsonb_build_object(
      'completion_artifact_id',v_artifact.id,
      'completion_evidence_id',v_evidence.id,
      'completion_source_uri',p_source_uri
    ),
    latency_ms=greatest(0,((extract(epoch from (v_now-coalesce(started_at,v_now)))*1000)::integer))
  where id=v_run.id;

  update public.ehos_tasks set status='WAITING FOR REVIEW' where id=v_task.id;

  insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
  values(v_run.company_id,v_task.id,v_user,'MANUAL_RUN_COMPLETED',
    pg_catalog.jsonb_build_object('run_id',v_run.id,'artifact_id',v_artifact.id,'evidence_id',v_evidence.id,'verification_status','PENDING'));
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_run.company_id,v_user,'MANUAL_RUN_COMPLETED','ehos_agent_runs',v_run.id,
    pg_catalog.jsonb_build_object('task_id',v_task.id,'artifact_id',v_artifact.id,'evidence_id',v_evidence.id,'declared_cost_zar',0,'zero_cost_attested',true,'provider_api_called',false));

  return pg_catalog.jsonb_build_object('ok',true,'run_id',v_run.id,'task_id',v_task.id,
    'artifact_id',v_artifact.id,'evidence_id',v_evidence.id,'run_status','SUCCEEDED',
    'task_status','WAITING FOR REVIEW','evidence_status','PENDING','declared_cost_zar',0,
    'zero_cost_attested',true,'founder_review_required',true);
end;
$function$
;

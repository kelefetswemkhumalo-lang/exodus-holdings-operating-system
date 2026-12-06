
create or replace function private.ehos_start_manual_execution_internal(
  p_task_id uuid,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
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
  select enabled into v_enabled from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_enabled,false) then raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED'; end if;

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
    return pg_catalog.jsonb_build_object('ok',true,'created',false,'idempotent_replay',true,
      'run_id',v_run.id,'task_id',v_task.id,'run_status',v_run.status,'lease_expires_at',v_run.lease_expires_at);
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
$function$;

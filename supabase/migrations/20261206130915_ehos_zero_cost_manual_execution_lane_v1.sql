
-- EHOS zero-cost manual free-tier execution lane.
-- No provider API calls, external integrations, customer actions or finance mutations are introduced.

alter table public.ehos_agent_runs
  add column if not exists execution_mode text not null default 'AI_API',
  add column if not exists claimed_by_user_id uuid references auth.users(id),
  add column if not exists idempotency_key text,
  add column if not exists heartbeat_at timestamptz,
  add column if not exists lease_expires_at timestamptz,
  add column if not exists last_checkpoint jsonb not null default '{}'::jsonb,
  add column if not exists result_summary text,
  add column if not exists result_sha256 text,
  add column if not exists declared_cost_zar numeric(12,2) not null default 0,
  add column if not exists zero_cost_attested boolean not null default false,
  add column if not exists metering_status text not null default 'NOT_APPLICABLE';

alter table public.ehos_agent_runs
  drop constraint if exists ehos_agent_runs_execution_mode_check,
  add constraint ehos_agent_runs_execution_mode_check
    check (execution_mode in ('AI_API','MANUAL_FREE_TIER')),
  drop constraint if exists ehos_agent_runs_manual_mode_check,
  add constraint ehos_agent_runs_manual_mode_check
    check (
      execution_mode <> 'MANUAL_FREE_TIER'
      or (
        provider = 'MANUAL_FREE_TIER'
        and model_name = 'USER_SELECTED_FREE_UI'
        and prompt_tokens = 0
        and completion_tokens = 0
        and metering_status = 'NOT_METERED'
      )
    ),
  drop constraint if exists ehos_agent_runs_result_sha256_check,
  add constraint ehos_agent_runs_result_sha256_check
    check (result_sha256 is null or result_sha256 ~ '^[0-9a-f]{64}$'),
  drop constraint if exists ehos_agent_runs_declared_cost_check,
  add constraint ehos_agent_runs_declared_cost_check
    check (declared_cost_zar >= 0),
  drop constraint if exists ehos_agent_runs_metering_status_check,
  add constraint ehos_agent_runs_metering_status_check
    check (metering_status in ('METERED','NOT_METERED','NOT_APPLICABLE')),
  drop constraint if exists ehos_agent_runs_idempotency_key_check,
  add constraint ehos_agent_runs_idempotency_key_check
    check (idempotency_key is null or length(idempotency_key) between 12 and 128),
  drop constraint if exists ehos_agent_runs_checkpoint_object_check,
  add constraint ehos_agent_runs_checkpoint_object_check
    check (jsonb_typeof(last_checkpoint) = 'object');

create unique index if not exists ehos_agent_runs_one_active_manual_task_idx
  on public.ehos_agent_runs(company_id,task_id)
  where execution_mode='MANUAL_FREE_TIER' and status='RUNNING';

create unique index if not exists ehos_agent_runs_manual_idempotency_idx
  on public.ehos_agent_runs(company_id,idempotency_key)
  where execution_mode='MANUAL_FREE_TIER' and idempotency_key is not null;

insert into public.ehos_system_controls(key,enabled,description)
values
 ('task_intake_enabled',false,'Allows internal task intake into the governed queue; requires an active manual execution lane and global pause OFF.'),
 ('manual_execution_enabled',false,'Allows human-bridged, zero-cost manual specialist runs using a user-managed free interface; no API calls or automated provider execution.')
on conflict(key) do nothing;

update public.ehos_system_controls
set description='Emergency global execution stop. ON blocks all manual task intake and manual execution; OFF does not enable AI providers or external integrations.'
where key='global_pause';

update public.ehos_system_controls
set description='Stops automated external integrations and provider API calls. It does not block internal database workflows or manually user-operated free-tier interfaces.'
where key='integration_pause';

update public.ehos_system_controls
set description='AI provider API execution remains disabled. The manual free-tier lane is separate and must not invoke paid or metered APIs.'
where key='ai_execution_enabled';

create or replace function private.ehos_create_task_internal(
  p_company_id uuid,
  p_instruction text,
  p_agent_number smallint,
  p_priority text,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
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
    return pg_catalog.jsonb_build_object('created',false,'idempotent_replay',true,'task',pg_catalog.to_jsonb(v_existing));
  end if;

  select * into v_company from public.ehos_companies where id=p_company_id and is_active;
  if not found then raise exception using errcode='P0002',message='COMPANY_NOT_FOUND_OR_INACTIVE'; end if;
  if v_company.is_paused then raise exception using errcode='55000',message='COMPANY_PAUSED'; end if;

  select * into v_workspace from public.ehos_workspaces
  where company_id=p_company_id and slug='default' and status='ACTIVE';
  if not found then raise exception using errcode='55000',message='ACTIVE_DEFAULT_WORKSPACE_REQUIRED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='global_pause';
  if coalesce(v_control,true) then raise exception using errcode='55000',message='GLOBAL_PAUSE_ACTIVE'; end if;

  select enabled into v_control from public.ehos_system_controls where key='task_intake_enabled';
  if not coalesce(v_control,false) then raise exception using errcode='55000',message='TASK_INTAKE_DISABLED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='manual_execution_enabled';
  if not coalesce(v_control,false) then raise exception using errcode='55000',message='MANUAL_EXECUTION_DISABLED'; end if;

  select enabled into v_control from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_control,false) then
    raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE';
  end if;

  select enabled into v_control from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_control,true) then
    raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED';
  end if;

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
$function$;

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

  if v_task.status not in ('QUEUED','ASSIGNED') then
    raise exception using errcode='55000',message='TASK_MUST_BE_QUEUED_OR_ASSIGNED';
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
  update public.ehos_tasks set status='IN PROGRESS' where id=v_task.id;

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

create or replace function private.ehos_heartbeat_manual_execution_internal(
  p_run_id uuid,
  p_checkpoint jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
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

  select * into v_run from public.ehos_agent_runs where id=p_run_id for update;
  if not found or v_run.execution_mode<>'MANUAL_FREE_TIER' then
    raise exception using errcode='P0002',message='MANUAL_RUN_NOT_FOUND';
  end if;
  if v_run.claimed_by_user_id is distinct from v_user then
    raise exception using errcode='42501',message='MANUAL_RUN_OWNER_REQUIRED';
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
$function$;

create or replace function private.ehos_complete_manual_execution_internal(
  p_run_id uuid,
  p_result_summary text,
  p_source_uri text default null,
  p_result_sha256 text default null,
  p_zero_cost_attestation boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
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
  select enabled into v_enabled from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_enabled,false) then raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE'; end if;

  select * into v_run from public.ehos_agent_runs where id=p_run_id for update;
  if not found or v_run.execution_mode<>'MANUAL_FREE_TIER' then
    raise exception using errcode='P0002',message='MANUAL_RUN_NOT_FOUND';
  end if;
  if v_run.claimed_by_user_id is distinct from v_user then
    raise exception using errcode='42501',message='MANUAL_RUN_OWNER_REQUIRED';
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
$function$;

create or replace function private.ehos_recover_expired_manual_execution_internal(
  p_run_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user uuid:=auth.uid();
  v_run public.ehos_agent_runs%rowtype;
  v_task public.ehos_tasks%rowtype;
  v_now timestamptz:=pg_catalog.clock_timestamp();
begin
  if v_user is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_run_id is null or p_reason is null or length(btrim(p_reason))<10 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='RECOVERY_REASON_REQUIRED';
  end if;

  select * into v_run from public.ehos_agent_runs where id=p_run_id for update;
  if not found or v_run.execution_mode<>'MANUAL_FREE_TIER' then
    raise exception using errcode='P0002',message='MANUAL_RUN_NOT_FOUND';
  end if;
  if v_run.status<>'RUNNING' then raise exception using errcode='55000',message='MANUAL_RUN_NOT_ACTIVE'; end if;
  if v_run.lease_expires_at is null or v_run.lease_expires_at>v_now then
    raise exception using errcode='55000',message='MANUAL_RUN_LEASE_NOT_EXPIRED';
  end if;

  select * into v_task from public.ehos_tasks where id=v_run.task_id and company_id=v_run.company_id for update;
  if not found then raise exception using errcode='P0002',message='TASK_NOT_FOUND'; end if;
  if v_task.status='IN PROGRESS' then
    update public.ehos_tasks set status='BLOCKED' where id=v_task.id;
  elsif v_task.status<>'BLOCKED' then
    raise exception using errcode='55000',message='TASK_NOT_RECOVERABLE_FROM_CURRENT_STATE';
  end if;

  update public.ehos_agent_runs set status='TIMED_OUT',ended_at=v_now,
    error_code='MANUAL_LEASE_EXPIRED',error_message=left(btrim(p_reason),1000),
    lease_expires_at=null,heartbeat_at=v_now
  where id=v_run.id;

  insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
  values(v_run.company_id,v_task.id,v_user,'MANUAL_RUN_RECOVERED',
    pg_catalog.jsonb_build_object('run_id',v_run.id,'reason',btrim(p_reason),'previous_owner',v_run.claimed_by_user_id));
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_run.company_id,v_user,'MANUAL_RUN_RECOVERED','ehos_agent_runs',v_run.id,
    pg_catalog.jsonb_build_object('task_id',v_task.id,'reason',btrim(p_reason),'task_status','BLOCKED'));

  return pg_catalog.jsonb_build_object('ok',true,'run_id',v_run.id,'task_id',v_task.id,
    'run_status','TIMED_OUT','task_status','BLOCKED','requeue_requires_governed_transitions',true);
end;
$function$;

-- Public entry points are SECURITY INVOKER wrappers; the server-side routines enforce AAL2 and company authority.
create or replace function public.ehos_start_manual_execution(p_task_id uuid,p_idempotency_key text)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_start_manual_execution_internal($1,$2); $function$;

create or replace function public.ehos_heartbeat_manual_execution(p_run_id uuid,p_checkpoint jsonb default '{}'::jsonb)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_heartbeat_manual_execution_internal($1,$2); $function$;

create or replace function public.ehos_complete_manual_execution(
  p_run_id uuid,p_result_summary text,p_source_uri text default null,
  p_result_sha256 text default null,p_zero_cost_attestation boolean default false
)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_complete_manual_execution_internal($1,$2,$3,$4,$5); $function$;

create or replace function public.ehos_recover_expired_manual_execution(p_run_id uuid,p_reason text)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_recover_expired_manual_execution_internal($1,$2); $function$;

revoke all on function public.ehos_start_manual_execution(uuid,text) from public;
revoke all on function public.ehos_heartbeat_manual_execution(uuid,jsonb) from public;
revoke all on function public.ehos_complete_manual_execution(uuid,text,text,text,boolean) from public;
revoke all on function public.ehos_recover_expired_manual_execution(uuid,text) from public;
grant execute on function public.ehos_start_manual_execution(uuid,text) to authenticated;
grant execute on function public.ehos_heartbeat_manual_execution(uuid,jsonb) to authenticated;
grant execute on function public.ehos_complete_manual_execution(uuid,text,text,text,boolean) to authenticated;
grant execute on function public.ehos_recover_expired_manual_execution(uuid,text) to authenticated;

revoke all on function private.ehos_start_manual_execution_internal(uuid,text) from public;
revoke all on function private.ehos_heartbeat_manual_execution_internal(uuid,jsonb) from public;
revoke all on function private.ehos_complete_manual_execution_internal(uuid,text,text,text,boolean) from public;
revoke all on function private.ehos_recover_expired_manual_execution_internal(uuid,text) from public;
grant execute on function private.ehos_start_manual_execution_internal(uuid,text) to authenticated;
grant execute on function private.ehos_heartbeat_manual_execution_internal(uuid,jsonb) to authenticated;
grant execute on function private.ehos_complete_manual_execution_internal(uuid,text,text,text,boolean) to authenticated;
grant execute on function private.ehos_recover_expired_manual_execution_internal(uuid,text) to authenticated;

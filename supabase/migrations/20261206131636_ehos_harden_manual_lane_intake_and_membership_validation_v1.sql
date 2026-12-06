-- Restore database-enforced AAL2 for task intake and harden membership email validation.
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
$function$
;
CREATE OR REPLACE FUNCTION private.ehos_grant_company_membership_internal(p_company_id uuid, p_email text, p_role_code text, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid:=auth.uid();
  v_user uuid;
  v_membership public.ehos_memberships%rowtype;
  v_company public.ehos_companies%rowtype;
  v_email text:=lower(btrim(coalesce(p_email,'')));
begin
  if v_actor is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_company_id is null or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$'
    or p_role_code is null
    or p_role_code not in ('operator','company_admin','finance_readonly','auditor','viewer')
    or p_reason is null or length(btrim(p_reason))<10 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='VALID_COMPANY_EMAIL_ROLE_AND_REASON_REQUIRED';
  end if;

  select * into v_company from public.ehos_companies where id=p_company_id and is_active for share;
  if not found then raise exception using errcode='P0002',message='ACTIVE_COMPANY_NOT_FOUND'; end if;

  select u.id into v_user from auth.users u where lower(u.email)=v_email limit 1;
  if v_user is null then raise exception using errcode='P0002',message='AUTH_USER_NOT_PROVISIONED'; end if;
  if v_user=v_actor then raise exception using errcode='42501',message='FOUNDER_CANNOT_GRANT_ROLE_TO_SELF'; end if;

  insert into public.ehos_memberships(company_id,user_id,role_code,is_active)
  values(p_company_id,v_user,p_role_code,true)
  on conflict(company_id,user_id,role_code)
  do update set is_active=true
  returning * into v_membership;

  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(p_company_id,v_actor,'COMPANY_MEMBERSHIP_GRANTED','ehos_memberships',v_membership.id,
    pg_catalog.jsonb_build_object(
      'target_user_id',v_user,
      'target_email',v_email,
      'role_code',p_role_code,
      'reason',btrim(p_reason)
    ));

  return pg_catalog.jsonb_build_object(
    'ok',true,
    'membership_id',v_membership.id,
    'company_id',p_company_id,
    'user_id',v_user,
    'email',v_email,
    'role_code',p_role_code,
    'is_active',true
  );
end;
$function$
;

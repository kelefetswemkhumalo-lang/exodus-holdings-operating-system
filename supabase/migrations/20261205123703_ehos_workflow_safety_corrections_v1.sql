
create or replace function private.ehos_create_task_internal(
  p_company_id uuid,
  p_instruction text,
  p_agent_number smallint,
  p_priority text,
  p_idempotency_key text
)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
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
  select enabled into v_control from public.ehos_system_controls where key='integration_pause';
  if coalesce(v_control,true) then raise exception using errcode='55000',message='INTEGRATION_PAUSE_ACTIVE'; end if;
  select enabled into v_control from public.ehos_system_controls where key='require_mfa_for_governance';
  if coalesce(v_control,true) and not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  select enabled into v_control from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_control,false) then raise exception using errcode='55000',message='AI_EXECUTION_NOT_YET_APPROVED'; end if;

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
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority,'workspace_id',v_workspace.id));
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(p_company_id,v_user,'TASK_CREATED','ehos_tasks',v_task.id,
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority,'idempotency_key',p_idempotency_key));
  return pg_catalog.jsonb_build_object('created',true,'idempotent_replay',false,'task',pg_catalog.to_jsonb(v_task));
end;
$fn$;

create or replace function private.ehos_decide_approval_internal(p_request_id uuid,p_decision text,p_rationale text)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_req public.ehos_approval_requests%rowtype;
  v_task public.ehos_tasks%rowtype;
begin
  if v_user is null or not private.ehos_is_group_founder() then raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED'; end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_decision is null or p_decision not in ('APPROVE','REVISE','REJECT','HOLD')
     or p_rationale is null or length(btrim(p_rationale))<5 then
    raise exception using errcode='22023',message='VALID_DECISION_AND_RATIONALE_REQUIRED';
  end if;
  select * into v_req from public.ehos_approval_requests where id=p_request_id for update;
  if not found then raise exception using errcode='P0002',message='APPROVAL_REQUEST_NOT_FOUND'; end if;
  if v_req.status<>'PENDING' then raise exception using errcode='55000',message='APPROVAL_REQUEST_ALREADY_DECIDED'; end if;
  if v_req.proposed_by_user_id=v_user then raise exception using errcode='42501',message='NO_SELF_APPROVAL'; end if;
  select * into v_task from public.ehos_tasks where id=v_req.task_id for update;
  if v_task.status<>'WAITING FOR FOUNDER' then raise exception using errcode='55000',message='TASK_NOT_AWAITING_FOUNDER'; end if;

  insert into public.ehos_approval_decisions(company_id,approval_request_id,decided_by_user_id,decision,rationale)
  values(v_req.company_id,v_req.id,v_user,p_decision,btrim(p_rationale));
  update public.ehos_approval_requests
    set status=p_decision,decided_by_user_id=v_user,decided_at=pg_catalog.clock_timestamp()
    where id=v_req.id;

  if p_decision='APPROVE' then
    update public.ehos_tasks set status='COMPLETED' where id=v_task.id;
  elsif p_decision='REVISE' then
    update public.ehos_tasks set status='IN PROGRESS' where id=v_task.id;
  elsif p_decision='REJECT' then
    update public.ehos_tasks set status='CANCELLED' where id=v_task.id;
  end if;

  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_req.company_id,v_user,'FOUNDER_APPROVAL_'||p_decision,'ehos_approval_requests',v_req.id,
    pg_catalog.jsonb_build_object('task_id',v_req.task_id,'rationale',btrim(p_rationale)));
  return pg_catalog.jsonb_build_object('ok',true,'approval_request_id',v_req.id,'decision',p_decision);
end;
$fn$;

create or replace function private.ehos_add_evidence_internal(
 p_task_id uuid,p_evidence_type text,p_description text,p_source_uri text,p_sha256_hex text
) returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
 v_user uuid:=auth.uid(); v_company uuid; v_role text; v_item public.ehos_evidence_items%rowtype;
begin
 if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
 select company_id into v_company from public.ehos_tasks where id=p_task_id and status not in ('COMPLETED','CANCELLED');
 if v_company is null then raise exception using errcode='P0002',message='OPEN_TASK_NOT_FOUND'; end if;
 select role_code into v_role from public.ehos_memberships
 where company_id=v_company and user_id=v_user and is_active
 and role_code in ('founder','company_admin','operator') limit 1;
 if v_role is null and not private.ehos_is_group_founder() then raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED'; end if;
 if p_evidence_type is null or p_evidence_type not in ('DOCUMENT','URL','DATASET','SYSTEM_LOG','HUMAN_ATTESTATION','OTHER')
 or p_description is null or length(btrim(p_description))<5 then
 raise exception using errcode='22023',message='INVALID_EVIDENCE_INPUT';
 end if;
 if p_source_uri is not null and p_source_uri !~ '^https://' then raise exception using errcode='22023',message='EVIDENCE_URI_MUST_USE_HTTPS'; end if;
 if p_sha256_hex is not null and p_sha256_hex !~ '^[0-9a-f]{64}$' then raise exception using errcode='22023',message='INVALID_SHA256'; end if;
 insert into public.ehos_evidence_items(company_id,task_id,submitted_by,evidence_type,description,source_uri,sha256_hex)
 values(v_company,p_task_id,v_user,p_evidence_type,btrim(p_description),p_source_uri,p_sha256_hex)
 returning * into v_item;
 insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
 values(v_company,v_user,'EVIDENCE_SUBMITTED','ehos_evidence_items',v_item.id,
 pg_catalog.jsonb_build_object('task_id',p_task_id,'evidence_type',p_evidence_type,'sha256_present',p_sha256_hex is not null));
 return pg_catalog.jsonb_build_object('ok',true,'evidence_id',v_item.id,'verification_status',v_item.verification_status);
end;
$fn$;

create or replace function private.ehos_resolve_compliance_review_internal(
 p_review_id uuid,p_resolution text,p_rationale text
) returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
 v_user uuid:=auth.uid(); v_review public.ehos_compliance_reviews%rowtype;
begin
 if v_user is null or not private.ehos_is_group_founder() then raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED'; end if;
 if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
 if p_resolution is null or p_resolution not in ('RESOLVED','ACCEPTED_RISK')
 or p_rationale is null or length(btrim(p_rationale))<10 then
 raise exception using errcode='22023',message='VALID_COMPLIANCE_RESOLUTION_AND_RATIONALE_REQUIRED';
 end if;
 select * into v_review from public.ehos_compliance_reviews where id=p_review_id for update;
 if not found then raise exception using errcode='P0002',message='COMPLIANCE_REVIEW_NOT_FOUND'; end if;
 if v_review.resolution_status<>'OPEN' then raise exception using errcode='55000',message='COMPLIANCE_REVIEW_ALREADY_RESOLVED'; end if;
 update public.ehos_compliance_reviews
 set resolution_status=p_resolution,resolved_by=v_user,resolved_at=pg_catalog.clock_timestamp(),
     unresolved_questions=concat_ws(E'\n',unresolved_questions,'Founder resolution: '||btrim(p_rationale))
 where id=p_review_id;
 insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
 values(v_review.company_id,v_user,'COMPLIANCE_'||p_resolution,'ehos_compliance_reviews',p_review_id,
 pg_catalog.jsonb_build_object('task_id',v_review.task_id,'rationale',btrim(p_rationale)));
 return pg_catalog.jsonb_build_object('ok',true,'review_id',p_review_id,'resolution',p_resolution);
end;
$fn$;
revoke all on function private.ehos_resolve_compliance_review_internal(uuid,text,text) from public,anon;
grant execute on function private.ehos_resolve_compliance_review_internal(uuid,text,text) to authenticated;
create or replace function public.ehos_resolve_compliance_review(p_review_id uuid,p_resolution text,p_rationale text)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_resolve_compliance_review_internal($1,$2,$3); $fn$;
revoke all on function public.ehos_resolve_compliance_review(uuid,text,text) from public,anon;
grant execute on function public.ehos_resolve_compliance_review(uuid,text,text) to authenticated;

revoke all on function private.ehos_create_task_internal(uuid,text,smallint,text,text) from public,anon;
grant execute on function private.ehos_create_task_internal(uuid,text,smallint,text,text) to authenticated;
revoke all on function private.ehos_decide_approval_internal(uuid,text,text) from public,anon;
grant execute on function private.ehos_decide_approval_internal(uuid,text,text) to authenticated;
revoke all on function private.ehos_add_evidence_internal(uuid,text,text,text,text) from public,anon;
grant execute on function private.ehos_add_evidence_internal(uuid,text,text,text,text) to authenticated;

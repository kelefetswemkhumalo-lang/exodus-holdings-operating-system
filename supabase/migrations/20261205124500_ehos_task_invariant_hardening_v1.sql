
create or replace function private.ehos_enforce_task_fsm()
returns trigger language plpgsql security definer set search_path=''
as $fn$
declare
  v_valid boolean:=false;
begin
  -- Identity and tenancy anchors never change, regardless of the status transition.
  if new.id is distinct from old.id
     or new.company_id is distinct from old.company_id
     or new.workspace_id is distinct from old.workspace_id
     or new.created_by is distinct from old.created_by
     or new.idempotency_key is distinct from old.idempotency_key
     or new.created_at is distinct from old.created_at then
    raise exception using errcode='55000',message='IMMUTABLE_TASK_IDENTITY_FIELDS';
  end if;

  if new.status=old.status then
    return new;
  end if;

  v_valid:=case old.status
    when 'RECEIVED' then new.status in ('SCOPED','CANCELLED')
    when 'SCOPED' then new.status in ('QUEUED','BLOCKED','CANCELLED')
    when 'QUEUED' then new.status in ('ASSIGNED','BLOCKED','CANCELLED')
    when 'ASSIGNED' then new.status in ('IN PROGRESS','BLOCKED','CANCELLED')
    when 'IN PROGRESS' then new.status in ('WAITING FOR DEPENDENCY','WAITING FOR REVIEW','BLOCKED','WAITING FOR FOUNDER','CANCELLED')
    when 'WAITING FOR DEPENDENCY' then new.status in ('QUEUED','BLOCKED','CANCELLED')
    when 'WAITING FOR REVIEW' then new.status in ('IN PROGRESS','WAITING FOR FOUNDER','CANCELLED')
    when 'BLOCKED' then new.status in ('SCOPED','QUEUED','CANCELLED')
    when 'WAITING FOR FOUNDER' then new.status in ('IN PROGRESS','COMPLETED','CANCELLED')
    else false
  end;
  if not v_valid then raise exception using errcode='55000',message='INVALID_TASK_STATE_TRANSITION'; end if;

  if new.status in ('QUEUED','ASSIGNED','IN PROGRESS') and exists (
    select 1 from public.ehos_task_dependencies d
    join public.ehos_tasks parent on parent.id=d.depends_on_task_id and parent.company_id=d.company_id
    where d.company_id=new.company_id and d.task_id=new.id and parent.status<>'COMPLETED'
  ) then raise exception using errcode='55000',message='TASK_DEPENDENCIES_NOT_COMPLETED'; end if;

  if new.status='COMPLETED' then
    if exists (
      select 1 from public.ehos_compliance_reviews cr
      where cr.company_id=new.company_id and cr.task_id=new.id
        and cr.recommendation in ('HOLD','REJECT') and cr.resolution_status='OPEN'
    ) then raise exception using errcode='55000',message='UNRESOLVED_COMPLIANCE_HOLD'; end if;
    if new.requires_evidence and not exists (
      select 1 from public.ehos_evidence_items e
      where e.company_id=new.company_id and e.task_id=new.id and e.verification_status='VERIFIED'
    ) then raise exception using errcode='55000',message='VERIFIED_EVIDENCE_REQUIRED'; end if;
    if not exists (
      select 1 from public.ehos_approval_requests ar
      where ar.company_id=new.company_id and ar.task_id=new.id and ar.status='APPROVED'
        and ar.decided_by_user_id is not null
        and ar.decided_by_user_id is distinct from ar.proposed_by_user_id
    ) then raise exception using errcode='55000',message='INDEPENDENT_FOUNDER_APPROVAL_REQUIRED'; end if;
    new.completed_at:=pg_catalog.clock_timestamp();
  end if;

  if old.status='BLOCKED' and new.status<>'BLOCKED' then
    new.blocked_since:=null;
  elsif old.status<>'BLOCKED' and new.status='BLOCKED' then
    new.blocked_since:=pg_catalog.clock_timestamp();
  end if;
  new.updated_at:=pg_catalog.clock_timestamp();
  return new;
end;
$fn$;

create or replace function private.ehos_transition_task_internal(
  p_task_id uuid,p_next_status text,p_reason text default null
)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid:=auth.uid();
  v_task public.ehos_tasks%rowtype;
  v_role text;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  if p_next_status is null or p_next_status in ('WAITING FOR FOUNDER','COMPLETED') then
    raise exception using errcode='42501',message='USE_DEDICATED_FOUNDER_GOVERNANCE_PATH';
  end if;
  select * into v_task from public.ehos_tasks where id=p_task_id for update;
  if not found then raise exception using errcode='P0002',message='TASK_NOT_FOUND'; end if;
  select role_code into v_role from public.ehos_memberships
    where company_id=v_task.company_id and user_id=v_user and is_active
      and role_code in ('founder','company_admin','operator') limit 1;
  if v_role is null and not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;
  if p_next_status in ('CANCELLED','BLOCKED') and not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  update public.ehos_tasks set status=p_next_status where id=p_task_id returning * into v_task;
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_task.company_id,v_user,'TASK_TRANSITION_REQUESTED','ehos_tasks',v_task.id,
    pg_catalog.jsonb_build_object('target_status',p_next_status,'reason',left(coalesce(p_reason,''),1000)));
  return pg_catalog.jsonb_build_object('ok',true,'task_id',v_task.id,'status',v_task.status);
end;
$fn$;

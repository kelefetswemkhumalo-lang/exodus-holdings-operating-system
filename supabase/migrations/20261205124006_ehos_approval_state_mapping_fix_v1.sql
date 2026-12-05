
create or replace function private.ehos_decide_approval_internal(p_request_id uuid,p_decision text,p_rationale text)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid:=auth.uid();
  v_req public.ehos_approval_requests%rowtype;
  v_task public.ehos_tasks%rowtype;
  v_request_status text;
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

  v_request_status:=case p_decision
    when 'APPROVE' then 'APPROVED'
    when 'REJECT' then 'REJECTED'
    else p_decision
  end;

  insert into public.ehos_approval_decisions(company_id,approval_request_id,decided_by_user_id,decision,rationale)
  values(v_req.company_id,v_req.id,v_user,p_decision,btrim(p_rationale));
  update public.ehos_approval_requests
    set status=v_request_status,decided_by_user_id=v_user,decided_at=pg_catalog.clock_timestamp()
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
  return pg_catalog.jsonb_build_object('ok',true,'approval_request_id',v_req.id,'decision',p_decision,'request_status',v_request_status);
end;
$fn$;
revoke all on function private.ehos_decide_approval_internal(uuid,text,text) from public,anon;
grant execute on function private.ehos_decide_approval_internal(uuid,text,text) to authenticated;

begin;

alter table public.ehos_approval_requests
  add column if not exists proposed_by_agent_number smallint
    references public.ehos_agents(agent_number) on delete restrict,
  add column if not exists source_agent_run_id uuid
    references public.ehos_agent_runs(id) on delete restrict,
  add column if not exists review_mode text not null default 'HUMAN_MAKER_CHECKER';

alter table public.ehos_approval_requests
  drop constraint if exists ehos_approval_requests_review_mode_check,
  drop constraint if exists ehos_approval_requests_provenance_check;
alter table public.ehos_approval_requests
  add constraint ehos_approval_requests_review_mode_check
    check (review_mode in ('HUMAN_MAKER_CHECKER','FOUNDER_REVIEW_OF_AGENT_OUTPUT')),
  add constraint ehos_approval_requests_provenance_check
    check (
      (review_mode='HUMAN_MAKER_CHECKER'
        and proposed_by_user_id is not null
        and proposed_by_agent_number is null
        and source_agent_run_id is null)
      or
      (review_mode='FOUNDER_REVIEW_OF_AGENT_OUTPUT'
        and proposed_by_user_id is null
        and proposed_by_agent_number is not null
        and source_agent_run_id is not null)
    );

create index if not exists ehos_approval_requests_proposed_agent_idx
  on public.ehos_approval_requests(proposed_by_agent_number);
create unique index if not exists ehos_approval_requests_source_run_unique_idx
  on public.ehos_approval_requests(source_agent_run_id)
  where source_agent_run_id is not null;

create or replace function private.ehos_founder_review_manual_result_internal(
  p_run_id uuid,
  p_decision text,
  p_rationale text
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid:=auth.uid();
  v_run public.ehos_agent_runs%rowtype;
  v_task public.ehos_tasks%rowtype;
  v_evidence public.ehos_evidence_items%rowtype;
  v_artifact public.ehos_agent_artifacts%rowtype;
  v_request public.ehos_approval_requests%rowtype;
  v_decision public.ehos_approval_decisions%rowtype;
  v_decision_result jsonb;
  v_evidence_status text;
begin
  if v_user is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_run_id is null
    or p_decision is null or p_decision not in ('APPROVE','REVISE','REJECT')
    or p_rationale is null or length(btrim(p_rationale))<5
    or length(p_rationale)>2000 then
    raise exception using errcode='22023',message='VALID_MANUAL_RUN_DECISION_AND_RATIONALE_REQUIRED';
  end if;

  select * into v_run
  from public.ehos_agent_runs
  where id=p_run_id
  for update;
  if not found
    or v_run.execution_mode<>'MANUAL_FREE_TIER'
    or v_run.status<>'SUCCEEDED'
    or v_run.claimed_by_user_id is distinct from v_user
    or v_run.zero_cost_attested is distinct from true
    or v_run.declared_cost_zar is distinct from 0
    or v_run.metering_status<>'NOT_METERED'
    or v_run.result_summary is null then
    raise exception using errcode='55000',message='FOUNDER_REVIEW_REQUIRES_OWN_COMPLETED_ZERO_COST_MANUAL_RUN';
  end if;

  -- A committed review can be safely retried after a lost mobile response.
  if v_run.last_checkpoint ? 'founder_review_request_id' then
    select * into v_request
    from public.ehos_approval_requests
    where id=(v_run.last_checkpoint->>'founder_review_request_id')::uuid
      and source_agent_run_id=v_run.id
      and review_mode='FOUNDER_REVIEW_OF_AGENT_OUTPUT';
    if not found then
      raise exception using errcode='XX000',message='FOUNDER_REVIEW_REFERENCE_INVALID';
    end if;
    select * into v_decision
    from public.ehos_approval_decisions
    where approval_request_id=v_request.id;
    if found
      and v_decision.decided_by_user_id=v_user
      and v_decision.decision=p_decision
      and v_decision.rationale=btrim(p_rationale) then
      return pg_catalog.jsonb_build_object(
        'ok',true,'idempotent_replay',true,
        'approval_request_id',v_request.id,'run_id',v_run.id,
        'decision',v_decision.decision,'request_status',v_request.status,
        'task_status',(select status from public.ehos_tasks where id=v_run.task_id),
        'review_mode','FOUNDER_REVIEW_OF_AGENT_OUTPUT',
        'independent_second_person_review',false
      );
    end if;
    raise exception using errcode='55000',message='FOUNDER_REVIEW_ALREADY_DECIDED_WITH_DIFFERENT_PAYLOAD';
  end if;

  select * into v_task
  from public.ehos_tasks
  where id=v_run.task_id and company_id=v_run.company_id
  for update;
  if not found or v_task.status<>'WAITING FOR REVIEW'
    or v_task.assigned_agent_number is distinct from v_run.agent_number then
    raise exception using errcode='55000',message='MANUAL_RUN_TASK_NOT_AWAITING_FOUNDER_REVIEW';
  end if;

  if not exists (
    select 1 from public.ehos_company_agent_assignments a
    where a.company_id=v_task.company_id
      and a.agent_number=v_task.assigned_agent_number
      and a.is_enabled
  ) then
    raise exception using errcode='55000',message='SPECIALIST_NOT_ASSIGNED_TO_ENTITY';
  end if;

  if v_run.last_checkpoint->>'completion_evidence_id' is null
    or v_run.last_checkpoint->>'completion_artifact_id' is null then
    raise exception using errcode='XX000',message='MANUAL_RUN_COMPLETION_REFERENCES_MISSING';
  end if;

  select * into v_evidence
  from public.ehos_evidence_items
  where id=(v_run.last_checkpoint->>'completion_evidence_id')::uuid
    and company_id=v_run.company_id
    and task_id=v_task.id
  for update;
  if not found or v_evidence.submitted_by is distinct from v_user
    or v_evidence.evidence_type<>'HUMAN_ATTESTATION'
    or v_evidence.verification_status<>'PENDING' then
    raise exception using errcode='55000',message='FOUNDER_REVIEW_EVIDENCE_NOT_PENDING_OR_NOT_OWNED';
  end if;

  select * into v_artifact
  from public.ehos_agent_artifacts
  where id=(v_run.last_checkpoint->>'completion_artifact_id')::uuid
    and company_id=v_run.company_id
    and task_id=v_task.id
    and agent_run_id=v_run.id
    and artifact_type='MANUAL_RESULT';
  if not found then
    raise exception using errcode='XX000',message='FOUNDER_REVIEW_AGENT_ARTIFACT_INVALID';
  end if;

  insert into public.ehos_approval_requests(
    company_id,task_id,proposed_by_user_id,proposed_by_agent_number,
    source_agent_run_id,review_mode,proposal_summary,why_required,unresolved_risks
  ) values (
    v_task.company_id,v_task.id,null,v_task.assigned_agent_number,
    v_run.id,'FOUNDER_REVIEW_OF_AGENT_OUTPUT',
    left(v_run.result_summary,2000),
    'Founder decision on the completed specialist output and its supporting evidence.',
    'Single-founder review model: the founder is the final reviewer. This is not independent second-person assurance. Confirm source provenance, limitations and risk disclosures before approval.'
  )
  returning * into v_request;

  update public.ehos_tasks
  set status='WAITING FOR FOUNDER'
  where id=v_task.id;

  v_evidence_status:=case when p_decision='REJECT' then 'REJECTED' else 'VERIFIED' end;
  update public.ehos_evidence_items
  set verification_status=v_evidence_status,
      verified_by=case when v_evidence_status='VERIFIED' then v_user else null end,
      verified_at=case when v_evidence_status='VERIFIED' then pg_catalog.clock_timestamp() else null end,
      rejection_reason=case when v_evidence_status='REJECTED' then left(btrim(p_rationale),1000) else null end
  where id=v_evidence.id;

  insert into public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  ) values (
    v_task.company_id,v_user,
    case when v_evidence_status='VERIFIED'
      then 'FOUNDER_VERIFIED_AGENT_OUTPUT_EVIDENCE'
      else 'FOUNDER_REJECTED_AGENT_OUTPUT_EVIDENCE' end,
    'ehos_evidence_items',v_evidence.id,
    pg_catalog.jsonb_build_object(
      'task_id',v_task.id,'run_id',v_run.id,
      'agent_number',v_run.agent_number,
      'review_mode','FOUNDER_REVIEW_OF_AGENT_OUTPUT',
      'independent_second_person_review',false,
      'rationale',btrim(p_rationale)
    )
  );

  v_decision_result:=private.ehos_decide_approval_internal(v_request.id,p_decision,p_rationale);

  update public.ehos_agent_runs
  set last_checkpoint=coalesce(last_checkpoint,'{}'::jsonb)||pg_catalog.jsonb_build_object(
    'founder_review_request_id',v_request.id,
    'founder_review_decision',p_decision,
    'founder_review_rationale',btrim(p_rationale),
    'founder_reviewed_at',pg_catalog.clock_timestamp(),
    'founder_review_mode','FOUNDER_REVIEW_OF_AGENT_OUTPUT'
  )
  where id=v_run.id;

  return pg_catalog.jsonb_build_object(
    'ok',true,'idempotent_replay',false,
    'approval_request_id',v_request.id,'run_id',v_run.id,
    'decision',p_decision,
    'request_status',v_decision_result->>'request_status',
    'task_status',case p_decision when 'APPROVE' then 'COMPLETED' when 'REVISE' then 'IN PROGRESS' else 'CANCELLED' end,
    'evidence_status',v_evidence_status,
    'review_mode','FOUNDER_REVIEW_OF_AGENT_OUTPUT',
    'independent_second_person_review',false
  );
end;
$function$;

create or replace function public.ehos_founder_review_manual_result(
  p_run_id uuid,
  p_decision text,
  p_rationale text
)
returns jsonb
language sql
set search_path to ''
as $function$
  select private.ehos_founder_review_manual_result_internal($1,$2,$3);
$function$;

revoke all on function private.ehos_founder_review_manual_result_internal(uuid,text,text) from public,anon,authenticated;
revoke all on function public.ehos_founder_review_manual_result(uuid,text,text) from public,anon;
grant execute on function public.ehos_founder_review_manual_result(uuid,text,text) to authenticated;

commit;
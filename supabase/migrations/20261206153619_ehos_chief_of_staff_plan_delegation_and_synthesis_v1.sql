begin;

create table if not exists public.ehos_chief_of_staff_plans (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  parent_task_id uuid not null,
  parent_run_id uuid not null unique,
  approval_request_id uuid not null references public.ehos_approval_requests(id) on delete restrict,
  synthesis_task_id uuid not null references public.ehos_tasks(id) on delete restrict,
  plan_version text not null default '1.0',
  plan_json jsonb not null,
  child_task_map jsonb not null,
  accepted_by uuid not null references auth.users(id) on delete restrict,
  acceptance_rationale text not null,
  accepted_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint ehos_chief_of_staff_plans_parent_task_fk
    foreign key(company_id,parent_task_id)
    references public.ehos_tasks(company_id,id) on delete restrict,
  constraint ehos_chief_of_staff_plans_parent_run_fk
    foreign key(company_id,parent_run_id)
    references public.ehos_agent_runs(company_id,id) on delete restrict,
  constraint ehos_chief_of_staff_plans_version_check
    check(plan_version='1.0'),
  constraint ehos_chief_of_staff_plans_json_check
    check(jsonb_typeof(plan_json)='object' and jsonb_typeof(child_task_map)='object'),
  constraint ehos_chief_of_staff_plans_rationale_check
    check(length(btrim(acceptance_rationale)) between 5 and 2000)
);

create index if not exists ehos_chief_of_staff_plans_company_created_idx
  on public.ehos_chief_of_staff_plans(company_id,created_at desc);

alter table public.ehos_chief_of_staff_plans enable row level security;
alter table public.ehos_chief_of_staff_plans force row level security;
drop policy if exists ehos_chief_of_staff_plans_read_company on public.ehos_chief_of_staff_plans;
create policy ehos_chief_of_staff_plans_read_company
  on public.ehos_chief_of_staff_plans
  for select to authenticated
  using(private.ehos_has_company_access(company_id));

revoke all on table public.ehos_chief_of_staff_plans from public,anon,authenticated;
grant select on table public.ehos_chief_of_staff_plans to authenticated;

create or replace function private.ehos_accept_chief_of_staff_plan_internal(
  p_run_id uuid,
  p_plan jsonb,
  p_rationale text
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid:=auth.uid();
  v_existing public.ehos_chief_of_staff_plans%rowtype;
  v_run public.ehos_agent_runs%rowtype;
  v_parent public.ehos_tasks%rowtype;
  v_company public.ehos_companies%rowtype;
  v_item jsonb;
  v_dependency text;
  v_refs text[]:=array[]::text[];
  v_task_map jsonb:='{}'::jsonb;
  v_child_ids uuid[]:=array[]::uuid[];
  v_root_ids jsonb:='[]'::jsonb;
  v_child_id uuid;
  v_synthesis_id uuid;
  v_task_instruction text;
  v_synthesis_instruction text;
  v_ref text;
  v_title text;
  v_objective text;
  v_priority text;
  v_agent_number smallint;
  v_criteria text;
  v_depends jsonb;
  v_out jsonb;
  v_review jsonb;
  v_plan_id uuid;
  v_approval_id uuid;
  v_count integer;
  v_flag boolean;
begin
  if v_user is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_run_id is null or p_plan is null or jsonb_typeof(p_plan)<>'object'
    or p_rationale is null or length(btrim(p_rationale)) not between 5 and 2000 then
    raise exception using errcode='22023',message='VALID_CHIEF_OF_STAFF_PLAN_AND_FOUNDER_RATIONALE_REQUIRED';
  end if;

  -- A committed plan is idempotent for the same run and byte-equivalent JSONB value.
  select * into v_existing
  from public.ehos_chief_of_staff_plans
  where parent_run_id=p_run_id
  for update;
  if found then
    if v_existing.accepted_by is distinct from v_user
      or v_existing.plan_json is distinct from p_plan then
      raise exception using errcode='55000',message='CHIEF_OF_STAFF_PLAN_ALREADY_ACCEPTED_WITH_DIFFERENT_PAYLOAD';
    end if;
    return pg_catalog.jsonb_build_object(
      'ok',true,
      'idempotent_replay',true,
      'plan_id',v_existing.id,
      'parent_task_id',v_existing.parent_task_id,
      'parent_run_id',v_existing.parent_run_id,
      'approval_request_id',v_existing.approval_request_id,
      'synthesis_task_id',v_existing.synthesis_task_id,
      'child_task_map',v_existing.child_task_map,
      'task_count',jsonb_object_length(v_existing.child_task_map->'work_items'),
      'status','ACCEPTED'
    );
  end if;

  if p_plan->>'version' is distinct from '1.0'
    or p_plan->>'objective' is null
    or length(btrim(p_plan->>'objective')) not between 10 and 5000
    or jsonb_typeof(p_plan->'work_items')<>'array'
    or jsonb_array_length(p_plan->'work_items') not between 1 and 12 then
    raise exception using errcode='22023',message='CHIEF_OF_STAFF_PLAN_SCHEMA_INVALID';
  end if;

  select * into v_run from public.ehos_agent_runs where id=p_run_id for update;
  if not found
    or v_run.agent_number<>15
    or v_run.execution_mode<>'MANUAL_FREE_TIER'
    or v_run.status<>'SUCCEEDED'
    or v_run.claimed_by_user_id is distinct from v_user
    or v_run.zero_cost_attested is distinct from true
    or v_run.declared_cost_zar is distinct from 0
    or v_run.metering_status<>'NOT_METERED'
    or v_run.result_summary is null then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_PLAN_REQUIRES_OWN_COMPLETED_ZERO_COST_RUN';
  end if;

  select * into v_parent
  from public.ehos_tasks
  where id=v_run.task_id and company_id=v_run.company_id
  for update;
  if not found or v_parent.assigned_agent_number<>15 or v_parent.status<>'WAITING FOR REVIEW' then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_PARENT_TASK_NOT_AWAITING_PLAN_REVIEW';
  end if;

  select * into v_company from public.ehos_companies
  where id=v_parent.company_id and is_active and not is_paused;
  if not found then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_PLAN_ENTITY_INACTIVE_OR_PAUSED';
  end if;

  if not exists (
    select 1 from public.ehos_company_agent_assignments a
    where a.company_id=v_parent.company_id
      and a.agent_number=15
      and a.is_enabled
  ) then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_NOT_ASSIGNED_TO_ENTITY';
  end if;

  if not exists (
    select 1 from public.ehos_evidence_items e
    where e.id=(v_run.last_checkpoint->>'completion_evidence_id')::uuid
      and e.task_id=v_parent.id and e.company_id=v_parent.company_id
      and e.verification_status='PENDING'
  ) or not exists (
    select 1 from public.ehos_agent_artifacts a
    where a.id=(v_run.last_checkpoint->>'completion_artifact_id')::uuid
      and a.agent_run_id=v_run.id and a.task_id=v_parent.id
      and a.artifact_type='MANUAL_RESULT'
  ) then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_PLAN_COMPLETION_PROVENANCE_MISSING';
  end if;

  -- Validate each work item before creating any child task.
  for v_item in select value from jsonb_array_elements(p_plan->'work_items')
  loop
    if jsonb_typeof(v_item)<>'object' then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_MUST_BE_OBJECT';
    end if;
    v_ref:=v_item->>'ref';
    v_title:=btrim(coalesce(v_item->>'title',''));
    v_objective:=btrim(coalesce(v_item->>'objective',''));
    if v_ref is null or v_ref !~ '^[a-z][a-z0-9_]{0,15}$'
      or v_ref=any(v_refs) then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_REFERENCE_INVALID_OR_DUPLICATE';
    end if;
    if length(v_title) not between 3 and 90
      or length(v_objective) not between 10 and 5000 then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_TITLE_OR_OBJECTIVE_INVALID';
    end if;
    if coalesce(v_item->>'agent_number','') !~ '^[0-9]{1,2}$' then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_AGENT_NUMBER_INVALID';
    end if;
    v_agent_number:=(v_item->>'agent_number')::smallint;
    if v_agent_number not between 1 and 14 then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_MUST_USE_SPECIALIST_ROLE';
    end if;
    v_priority:=coalesce(v_item->>'priority','MEDIUM');
    if v_priority not in ('LOW','MEDIUM','HIGH') then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_PRIORITY_INVALID';
    end if;
    if not exists (
      select 1 from public.ehos_agents ag
      join public.ehos_company_agent_assignments a
        on a.agent_number=ag.agent_number and a.company_id=v_parent.company_id
      where ag.agent_number=v_agent_number
        and ag.is_enabled and not ag.is_paused and a.is_enabled
    ) then
      raise exception using errcode='55000',message='SPECIALIST_NOT_ASSIGNED_TO_ENTITY';
    end if;
    if jsonb_typeof(v_item->'acceptance_criteria')<>'array'
      or jsonb_array_length(v_item->'acceptance_criteria') not between 1 and 8
      or exists(
        select 1 from jsonb_array_elements(v_item->'acceptance_criteria') c(value)
        where jsonb_typeof(c.value)<>'string'
          or length(btrim(c.value#>>'{}')) not between 5 and 500
      ) then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_ACCEPTANCE_CRITERIA_INVALID';
    end if;
    v_depends:=coalesce(v_item->'depends_on','[]'::jsonb);
    if jsonb_typeof(v_depends)<>'array'
      or exists(select 1 from jsonb_array_elements(v_depends) d(value) where jsonb_typeof(d.value)<>'string') then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_DEPENDENCIES_INVALID';
    end if;
    v_refs:=array_append(v_refs,v_ref);
  end loop;

  -- Validate all dependency references against the complete work-item set.
  for v_item in select value from jsonb_array_elements(p_plan->'work_items')
  loop
    v_ref:=v_item->>'ref';
    v_depends:=coalesce(v_item->'depends_on','[]'::jsonb);
    for v_dependency in select jsonb_array_elements_text(v_depends)
    loop
      if v_dependency=v_ref or not (v_dependency=any(v_refs)) then
        raise exception using errcode='22023',message='CHIEF_OF_STAFF_DEPENDENCY_REFERENCE_UNKNOWN_OR_SELF';
      end if;
    end loop;
  end loop;

  -- Create one task per specialist work item using the existing guarded task-intake RPC.
  for v_item in select value from jsonb_array_elements(p_plan->'work_items')
  loop
    v_ref:=v_item->>'ref';
    v_title:=btrim(v_item->>'title');
    v_objective:=btrim(v_item->>'objective');
    v_agent_number:=(v_item->>'agent_number')::smallint;
    v_priority:=coalesce(v_item->>'priority','MEDIUM');
    select string_agg('- '||btrim(value#>>'{}'),E'\n' order by ordinality)
      into v_criteria
    from jsonb_array_elements(v_item->'acceptance_criteria') with ordinality;
    v_task_instruction:=v_title||E'\n\n'||v_objective||E'\n\nAcceptance criteria:\n'||coalesce(v_criteria,'');
    if length(v_task_instruction)>10000 then
      raise exception using errcode='22023',message='CHIEF_OF_STAFF_WORK_ITEM_INSTRUCTION_TOO_LONG';
    end if;
    v_out:=public.ehos_create_task(
      v_parent.company_id,
      v_task_instruction,
      v_agent_number,
      v_priority,
      'cos-plan-'||replace(v_run.id::text,'-','')||'-'||v_ref
    );
    v_child_id:=(v_out->'task'->>'id')::uuid;
    v_task_map:=pg_catalog.jsonb_set(v_task_map,array[v_ref],pg_catalog.to_jsonb(v_child_id::text),true);
    v_child_ids:=array_append(v_child_ids,v_child_id);
  end loop;

  -- Create a synthesis task under the Chief of Staff role. It cannot be queued
  -- until every specialist child task has been completed and reviewed.
  v_synthesis_instruction:='Chief of Staff synthesis and founder report.'||E'\n\n'
    ||'Objective: '||btrim(p_plan->>'objective')||E'\n\n'
    ||'After all specialist work items are completed, reconcile their evidence, sources, disagreements, assumptions, unresolved risks and acceptance criteria. Produce a concise founder report with status, deliverables, citations, limitations and next decisions. Do not claim external actions or financial/customer changes.';
  v_out:=public.ehos_create_task(
    v_parent.company_id,
    v_synthesis_instruction,
    15::smallint,
    'MEDIUM',
    'cos-synthesis-'||replace(v_run.id::text,'-','')
  );
  v_synthesis_id:=(v_out->'task'->>'id')::uuid;

  -- Every child waits for the accepted Chief of Staff plan. Internal dependencies
  -- are linked only after every referenced task exists; the DB RPC rejects cycles.
  foreach v_child_id in array v_child_ids
  loop
    perform public.ehos_add_task_dependency(v_child_id,v_parent.id);
  end loop;
  perform public.ehos_add_task_dependency(v_synthesis_id,v_parent.id);

  for v_item in select value from jsonb_array_elements(p_plan->'work_items')
  loop
    v_ref:=v_item->>'ref';
    v_child_id:=(v_task_map->>v_ref)::uuid;
    v_depends:=coalesce(v_item->'depends_on','[]'::jsonb);
    for v_dependency in select jsonb_array_elements_text(v_depends)
    loop
      perform public.ehos_add_task_dependency(v_child_id,(v_task_map->>v_dependency)::uuid);
    end loop;
    perform public.ehos_transition_task(v_child_id,'SCOPED','Scoped from the founder-approved Chief of Staff plan.');
  end loop;

  foreach v_child_id in array v_child_ids
  loop
    perform public.ehos_add_task_dependency(v_synthesis_id,v_child_id);
  end loop;
  perform public.ehos_transition_task(v_synthesis_id,'SCOPED','Synthesis waits for all specialist deliverables.');

  -- Founder approval closes the Chief of Staff planning task, releasing only root work.
  v_review:=public.ehos_founder_review_manual_result(
    v_run.id,
    'APPROVE',
    btrim(p_rationale)
  );
  if coalesce((v_review->>'ok')::boolean,false) is not true
    or v_review->>'task_status'<>'COMPLETED'
    or v_review->>'independent_second_person_review'<>'false' then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_PARENT_PLAN_APPROVAL_FAILED';
  end if;
  v_approval_id:=(v_review->>'approval_request_id')::uuid;

  for v_item in select value from jsonb_array_elements(p_plan->'work_items')
  loop
    if jsonb_array_length(coalesce(v_item->'depends_on','[]'::jsonb))=0 then
      v_ref:=v_item->>'ref';
      v_child_id:=(v_task_map->>v_ref)::uuid;
      perform public.ehos_transition_task(v_child_id,'QUEUED','Root specialist task released after founder approval of the Chief of Staff plan.');
      v_root_ids:=v_root_ids||pg_catalog.jsonb_build_array(v_child_id::text);
    end if;
  end loop;

  v_task_map:=pg_catalog.jsonb_build_object(
    'work_items',v_task_map,
    'synthesis_task_id',v_synthesis_id::text
  );
  insert into public.ehos_chief_of_staff_plans(
    company_id,parent_task_id,parent_run_id,approval_request_id,synthesis_task_id,
    plan_version,plan_json,child_task_map,accepted_by,acceptance_rationale
  ) values (
    v_parent.company_id,v_parent.id,v_run.id,v_approval_id,v_synthesis_id,
    '1.0',p_plan,v_task_map,v_user,btrim(p_rationale)
  ) returning id into v_plan_id;

  update public.ehos_agent_runs
  set last_checkpoint=coalesce(last_checkpoint,'{}'::jsonb)||pg_catalog.jsonb_build_object(
    'chief_of_staff_plan_id',v_plan_id,
    'chief_of_staff_plan_accepted_at',pg_catalog.clock_timestamp(),
    'chief_of_staff_plan_child_task_map',v_task_map
  )
  where id=v_run.id;

  insert into public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  ) values (
    v_parent.company_id,v_user,'CHIEF_OF_STAFF_PLAN_ACCEPTED',
    'ehos_chief_of_staff_plans',v_plan_id,
    pg_catalog.jsonb_build_object(
      'parent_task_id',v_parent.id,
      'parent_run_id',v_run.id,
      'approval_request_id',v_approval_id,
      'work_item_count',jsonb_array_length(p_plan->'work_items'),
      'root_tasks_queued',jsonb_array_length(v_root_ids),
      'synthesis_task_id',v_synthesis_id,
      'review_mode','FOUNDER_REVIEW_OF_AGENT_OUTPUT',
      'independent_second_person_review',false
    )
  );

  return pg_catalog.jsonb_build_object(
    'ok',true,
    'idempotent_replay',false,
    'plan_id',v_plan_id,
    'parent_task_id',v_parent.id,
    'parent_run_id',v_run.id,
    'approval_request_id',v_approval_id,
    'child_task_map',v_task_map,
    'task_count',jsonb_array_length(p_plan->'work_items'),
    'root_task_ids_queued',v_root_ids,
    'synthesis_task_id',v_synthesis_id,
    'status','ACCEPTED',
    'independent_second_person_review',false
  );
end;
$function$;

create or replace function private.ehos_release_ready_chief_of_staff_tasks_internal(
  p_plan_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_user uuid:=auth.uid();
  v_plan public.ehos_chief_of_staff_plans%rowtype;
  v_task record;
  v_queued jsonb:='[]'::jsonb;
  v_count integer:=0;
  v_enabled boolean;
begin
  if v_user is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_plan_id is null then
    raise exception using errcode='22023',message='PLAN_ID_REQUIRED';
  end if;

  select enabled into v_enabled from public.ehos_system_controls where key='global_pause';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='GLOBAL_PAUSE_ACTIVE'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='manual_execution_enabled';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='MANUAL_EXECUTION_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='integration_pause';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED'; end if;

  select * into v_plan from public.ehos_chief_of_staff_plans
  where id=p_plan_id for update;
  if not found then raise exception using errcode='P0002',message='CHIEF_OF_STAFF_PLAN_NOT_FOUND'; end if;
  if not exists (
    select 1 from public.ehos_tasks t
    where t.id=v_plan.parent_task_id and t.status='COMPLETED'
  ) then
    raise exception using errcode='55000',message='CHIEF_OF_STAFF_PLAN_PARENT_NOT_COMPLETED';
  end if;

  for v_task in
    select t.id
    from public.ehos_tasks t
    where t.company_id=v_plan.company_id
      and t.status='SCOPED'
      and (
        t.id in (
          select e.value::uuid
          from jsonb_each_text(v_plan.child_task_map->'work_items') e
        )
        or t.id=v_plan.synthesis_task_id
      )
      and not exists (
        select 1
        from public.ehos_task_dependencies d
        join public.ehos_tasks dependency on dependency.id=d.depends_on_task_id
        where d.company_id=t.company_id
          and d.task_id=t.id
          and dependency.status<>'COMPLETED'
      )
    order by t.created_at,t.id
  loop
    perform public.ehos_transition_task(
      v_task.id,
      'QUEUED',
      'All Chief of Staff plan dependencies are complete; founder released the ready task.'
    );
    v_queued:=v_queued||pg_catalog.jsonb_build_array(v_task.id::text);
    v_count:=v_count+1;
  end loop;

  return pg_catalog.jsonb_build_object(
    'ok',true,
    'idempotent_replay',v_count=0,
    'plan_id',v_plan.id,
    'queued_count',v_count,
    'queued_task_ids',v_queued
  );
end;
$function$;

create or replace function public.ehos_accept_chief_of_staff_plan(
  p_run_id uuid,
  p_plan jsonb,
  p_rationale text
)
returns jsonb
language sql
set search_path to ''
as $function$
  select private.ehos_accept_chief_of_staff_plan_internal($1,$2,$3);
$function$;

create or replace function public.ehos_release_ready_chief_of_staff_tasks(
  p_plan_id uuid
)
returns jsonb
language sql
set search_path to ''
as $function$
  select private.ehos_release_ready_chief_of_staff_tasks_internal($1);
$function$;

revoke all on function private.ehos_accept_chief_of_staff_plan_internal(uuid,jsonb,text) from public,anon,authenticated;
revoke all on function private.ehos_release_ready_chief_of_staff_tasks_internal(uuid) from public,anon,authenticated;
revoke all on function public.ehos_accept_chief_of_staff_plan(uuid,jsonb,text) from public,anon;
revoke all on function public.ehos_release_ready_chief_of_staff_tasks(uuid) from public,anon;
grant execute on function public.ehos_accept_chief_of_staff_plan(uuid,jsonb,text) to authenticated;
grant execute on function public.ehos_release_ready_chief_of_staff_tasks(uuid) to authenticated;

commit;
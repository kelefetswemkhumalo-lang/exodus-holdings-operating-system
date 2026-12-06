create or replace function private.ehos_release_ready_chief_of_staff_tasks_internal(p_plan_id uuid)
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

  select enabled into v_enabled from public.ehos_system_controls where key='task_intake_enabled';
  if not coalesce(v_enabled,false) then raise exception using errcode='55000',message='TASK_INTAKE_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_system_controls where key='ai_execution_enabled';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='AI_PROVIDER_MODE_MUST_REMAIN_DISABLED_FOR_MANUAL_LANE'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='ai_provider_execution';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='AI_PROVIDER_FEATURE_FLAG_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='external_customer_messaging';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='CUSTOMER_MESSAGING_MUST_REMAIN_DISABLED'; end if;
  select enabled into v_enabled from public.ehos_feature_flags where key='finance_mutations';
  if coalesce(v_enabled,true) then raise exception using errcode='55000',message='FINANCE_MUTATIONS_MUST_REMAIN_DISABLED'; end if;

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
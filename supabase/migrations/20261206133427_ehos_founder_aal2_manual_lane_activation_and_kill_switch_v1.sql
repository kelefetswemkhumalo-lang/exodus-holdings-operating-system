
create or replace function private.ehos_activate_manual_lane_internal(
  p_confirmation text,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid:=auth.uid();
  v_exodus uuid;
  v_global boolean;
  v_task_intake boolean;
  v_manual boolean;
  v_integrations boolean;
  v_ai boolean;
  v_test boolean;
  v_mfa boolean;
  v_ai_flag boolean;
  v_customer_flag boolean;
  v_finance_flag boolean;
begin
  if v_actor is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_confirmation is distinct from 'ACTIVATE ZERO-COST MANUAL LANE'
    or p_reason is null or length(btrim(p_reason))<15 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='EXPLICIT_MANUAL_LANE_CONFIRMATION_AND_REASON_REQUIRED';
  end if;

  select id into v_exodus from public.ehos_companies
  where slug='exodus' and is_active;
  if v_exodus is null then
    raise exception using errcode='P0002',message='ACTIVE_EXODUS_ENTITY_REQUIRED';
  end if;

  select enabled into v_global from public.ehos_system_controls where key='global_pause';
  select enabled into v_task_intake from public.ehos_system_controls where key='task_intake_enabled';
  select enabled into v_manual from public.ehos_system_controls where key='manual_execution_enabled';
  select enabled into v_integrations from public.ehos_system_controls where key='integration_pause';
  select enabled into v_ai from public.ehos_system_controls where key='ai_execution_enabled';
  select enabled into v_test from public.ehos_system_controls where key='test_mode';
  select enabled into v_mfa from public.ehos_system_controls where key='require_mfa_for_governance';
  select enabled into v_ai_flag from public.ehos_feature_flags where key='ai_provider_execution';
  select enabled into v_customer_flag from public.ehos_feature_flags where key='external_customer_messaging';
  select enabled into v_finance_flag from public.ehos_feature_flags where key='finance_mutations';

  if v_global is null or v_task_intake is null or v_manual is null
    or v_integrations is null or v_ai is null or v_test is null or v_mfa is null
    or v_ai_flag is null or v_customer_flag is null or v_finance_flag is null then
    raise exception using errcode='55000',message='MANUAL_LANE_CONTROL_REGISTER_INCOMPLETE';
  end if;

  if v_test is not true or v_mfa is not true then
    raise exception using errcode='55000',message='TEST_MODE_AND_GOVERNANCE_MFA_MUST_REMAIN_ENABLED';
  end if;
  if v_integrations is not true then
    raise exception using errcode='55000',message='EXTERNAL_INTEGRATIONS_MUST_REMAIN_PAUSED';
  end if;
  if v_ai is not false or v_ai_flag is not false then
    raise exception using errcode='55000',message='AI_PROVIDER_API_EXECUTION_MUST_REMAIN_DISABLED';
  end if;
  if v_customer_flag is not false or v_finance_flag is not false then
    raise exception using errcode='55000',message='CUSTOMER_MESSAGING_AND_FINANCE_MUTATIONS_MUST_REMAIN_DISABLED';
  end if;

  if v_global is false and v_task_intake is true and v_manual is true then
    return pg_catalog.jsonb_build_object(
      'ok',true,'already_active',true,'execution_mode','MANUAL_FREE_TIER',
      'global_pause',false,'task_intake_enabled',true,'manual_execution_enabled',true,
      'integration_pause',true,'ai_execution_enabled',false,'test_mode',true,
      'external_customer_messaging',false,'finance_mutations',false
    );
  end if;

  update public.ehos_system_controls set enabled=false
  where key='global_pause';
  update public.ehos_system_controls set enabled=true
  where key in ('task_intake_enabled','manual_execution_enabled');

  insert into public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  )
  values(
    v_exodus,v_actor,'ZERO_COST_MANUAL_LANE_ACTIVATED','ehos_system_controls',null,
    pg_catalog.jsonb_build_object(
      'reason',btrim(p_reason),
      'execution_mode','MANUAL_FREE_TIER',
      'global_pause',false,
      'task_intake_enabled',true,
      'manual_execution_enabled',true,
      'integration_pause',true,
      'ai_execution_enabled',false,
      'ai_provider_execution',false,
      'test_mode',true,
      'external_customer_messaging',false,
      'finance_mutations',false,
      'external_api_called',false,
      'declared_execution_budget_zar',0
    )
  );

  return pg_catalog.jsonb_build_object(
    'ok',true,'already_active',false,'execution_mode','MANUAL_FREE_TIER',
    'global_pause',false,'task_intake_enabled',true,'manual_execution_enabled',true,
    'integration_pause',true,'ai_execution_enabled',false,'test_mode',true,
    'external_customer_messaging',false,'finance_mutations',false,
    'declared_execution_budget_zar',0
  );
end;
$function$;

create or replace function private.ehos_deactivate_manual_lane_internal(
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid:=auth.uid();
  v_exodus uuid;
  v_changed boolean;
begin
  if v_actor is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_reason is null or length(btrim(p_reason))<10 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='MANUAL_LANE_DEACTIVATION_REASON_REQUIRED';
  end if;
  select id into v_exodus from public.ehos_companies where slug='exodus' and is_active;
  if v_exodus is null then raise exception using errcode='P0002',message='ACTIVE_EXODUS_ENTITY_REQUIRED'; end if;

  select not (
    coalesce((select enabled from public.ehos_system_controls where key='global_pause'),true)
    and not coalesce((select enabled from public.ehos_system_controls where key='task_intake_enabled'),false)
    and not coalesce((select enabled from public.ehos_system_controls where key='manual_execution_enabled'),false)
  ) into v_changed;

  update public.ehos_system_controls set enabled=true where key='global_pause';
  update public.ehos_system_controls set enabled=false where key in ('task_intake_enabled','manual_execution_enabled');

  if v_changed then
    insert into public.ehos_audit_events(
      company_id,actor_user_id,event_type,entity_table,entity_id,payload
    )
    values(
      v_exodus,v_actor,'ZERO_COST_MANUAL_LANE_DEACTIVATED','ehos_system_controls',null,
      pg_catalog.jsonb_build_object(
        'reason',btrim(p_reason),
        'global_pause',true,
        'task_intake_enabled',false,
        'manual_execution_enabled',false,
        'integration_pause_preserved',true,
        'ai_execution_preserved',false
      )
    );
  end if;

  return pg_catalog.jsonb_build_object(
    'ok',true,'changed',v_changed,'global_pause',true,
    'task_intake_enabled',false,'manual_execution_enabled',false,
    'integration_pause_preserved',true,'ai_execution_preserved',false
  );
end;
$function$;

create or replace function public.ehos_activate_manual_lane(p_confirmation text,p_reason text)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_activate_manual_lane_internal($1,$2); $function$;

create or replace function public.ehos_deactivate_manual_lane(p_reason text)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_deactivate_manual_lane_internal($1); $function$;

revoke all on function public.ehos_activate_manual_lane(text,text) from public;
revoke all on function public.ehos_deactivate_manual_lane(text) from public;
grant execute on function public.ehos_activate_manual_lane(text,text) to authenticated;
grant execute on function public.ehos_deactivate_manual_lane(text) to authenticated;

revoke all on function private.ehos_activate_manual_lane_internal(text,text) from public;
revoke all on function private.ehos_deactivate_manual_lane_internal(text) from public;
grant execute on function private.ehos_activate_manual_lane_internal(text,text) to authenticated;
grant execute on function private.ehos_deactivate_manual_lane_internal(text) to authenticated;

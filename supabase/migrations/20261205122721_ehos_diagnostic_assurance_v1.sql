
create or replace function private.ehos_quickcheck_internal()
returns jsonb language plpgsql volatile security definer set search_path=''
as $fn$
declare
  v_table_count integer;
  v_rls_count integer;
  v_policy_count integer;
  v_company_count integer;
  v_agent_count integer;
  v_founder_count integer;
  v_user_count integer;
  v_global_pause boolean;
  v_integration_pause boolean;
  v_ai_enabled boolean;
  v_rpc_safe boolean;
  v_dml_denied boolean;
  v_checks jsonb;
begin
  select count(*) into v_table_count
  from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\';

  select count(*) into v_rls_count
  from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\' and c.relrowsecurity;

  select count(*) into v_policy_count
  from pg_catalog.pg_policy p
  join pg_catalog.pg_class c on c.oid=p.polrelid
  join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relname like 'ehos\_%' escape '\';

  select count(*) into v_company_count from public.ehos_companies;
  select count(*) into v_agent_count from public.ehos_agents;
  select count(*) into v_founder_count
  from public.ehos_memberships m join public.ehos_companies c on c.id=m.company_id
  where c.slug='exodus' and m.role_code='founder' and m.is_active;
  select count(*) into v_user_count from auth.users;

  select enabled into v_global_pause from public.ehos_system_controls where key='global_pause';
  select enabled into v_integration_pause from public.ehos_system_controls where key='integration_pause';
  select enabled into v_ai_enabled from public.ehos_system_controls where key='ai_execution_enabled';

  v_rpc_safe :=
    not pg_catalog.has_function_privilege('anon','public.ehos_create_task(uuid,text,smallint,text,text)','EXECUTE')
    and pg_catalog.has_function_privilege('authenticated','public.ehos_create_task(uuid,text,smallint,text,text)','EXECUTE');
  v_dml_denied :=
    not pg_catalog.has_table_privilege('anon','public.ehos_tasks','INSERT')
    and not pg_catalog.has_table_privilege('anon','public.ehos_tasks','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_tasks','INSERT')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_tasks','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','INSERT')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','DELETE');

  v_checks := pg_catalog.jsonb_build_object(
    'database','PASS',
    'schema',case when v_table_count=8 then 'PASS' else 'FAIL' end,
    'rls',case when v_rls_count=v_table_count and v_table_count=8 then 'PASS' else 'FAIL' end,
    'policy_coverage',case when v_policy_count>=8 then 'PASS' else 'FAIL' end,
    'entity_seed',case when v_company_count=4 then 'PASS' else 'FAIL' end,
    'agent_seed',case when v_agent_count=14 then 'PASS' else 'FAIL' end,
    'rpc_boundary',case when v_rpc_safe then 'PASS' else 'FAIL' end,
    'direct_dml_boundary',case when v_dml_denied then 'PASS' else 'FAIL' end,
    'founder_bootstrap',case when v_founder_count>0 then 'READY' else 'NOT_CONFIGURED' end,
    'auth_users',v_user_count,
    'global_pause',coalesce(v_global_pause,true),
    'integration_pause',coalesce(v_integration_pause,true),
    'ai_execution_enabled',coalesce(v_ai_enabled,false),
    'execution_gate',case
      when coalesce(v_global_pause,true) then 'GLOBAL_PAUSE_ACTIVE'
      when coalesce(v_integration_pause,true) then 'INTEGRATION_PAUSE_ACTIVE'
      when not coalesce(v_ai_enabled,false) then 'AI_EXECUTION_DISABLED'
      else 'REQUIRES_AUTH_AND_AAL2'
    end
  );

  return pg_catalog.jsonb_build_object(
    'ok',(v_table_count=8 and v_rls_count=8 and v_policy_count>=8 and v_company_count=4 and v_agent_count=14 and v_rpc_safe and v_dml_denied),
    'component','postgres',
    'checked_at_utc',pg_catalog.to_char(pg_catalog.clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    'public_ehos_tables',v_table_count,
    'rls_enabled_tables',v_rls_count,
    'rls_policies',v_policy_count,
    'companies_seeded',v_company_count,
    'agents_seeded',v_agent_count,
    'founder_memberships',v_founder_count,
    'checks',v_checks
  );
end;
$fn$;

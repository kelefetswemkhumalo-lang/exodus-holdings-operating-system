
do $$
declare t record;
begin
  for t in
    select c.oid::regclass as relname
    from pg_catalog.pg_class c
    join pg_catalog.pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\'
  loop
    execute format('alter table %s force row level security',t.relname);
  end loop;
end $$;

create or replace function private.ehos_quickcheck_internal()
returns jsonb language plpgsql volatile security definer set search_path=''
as $fn$
declare
  v_table_count integer;
  v_rls_count integer;
  v_force_count integer;
  v_policy_missing integer;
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
  v_workflow_rpc_count integer;
  v_unindexed_fk_count integer;
  v_audit jsonb;
  v_checks jsonb;
  v_expected integer:=31;
begin
  select count(*) into v_table_count
  from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\';

  select count(*) filter(where c.relrowsecurity),
         count(*) filter(where c.relforcerowsecurity)
    into v_rls_count,v_force_count
  from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\';

  select count(*) into v_policy_count
  from pg_catalog.pg_policy p
  join pg_catalog.pg_class c on c.oid=p.polrelid
  join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relname like 'ehos\_%' escape '\';

  select count(*) into v_policy_missing
  from pg_catalog.pg_class c
  join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\'
    and not exists(select 1 from pg_catalog.pg_policy p where p.polrelid=c.oid);

  select count(*) into v_company_count from public.ehos_companies;
  select count(*) into v_agent_count from public.ehos_agents;
  select count(*) into v_founder_count
  from public.ehos_memberships m join public.ehos_companies c on c.id=m.company_id
  where c.slug='exodus' and m.role_code='founder' and m.is_active;
  select count(*) into v_user_count from auth.users;
  select enabled into v_global_pause from public.ehos_system_controls where key='global_pause';
  select enabled into v_integration_pause from public.ehos_system_controls where key='integration_pause';
  select enabled into v_ai_enabled from public.ehos_system_controls where key='ai_execution_enabled';

  select count(*) into v_workflow_rpc_count
  from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid=p.pronamespace
  where n.nspname='public' and not p.prosecdef and p.proname=any(array[
    'ehos_create_task','ehos_add_task_dependency','ehos_add_evidence','ehos_verify_evidence',
    'ehos_transition_task','ehos_submit_for_founder','ehos_decide_approval',
    'ehos_resolve_compliance_review','ehos_verify_audit_chain','ehos_run_acceptance_tests'
  ]);

  select count(*) into v_unindexed_fk_count
  from pg_catalog.pg_constraint c
  where c.contype='f' and c.connamespace='public'::regnamespace
    and not exists (
      select 1 from pg_catalog.pg_index i
      where i.indrelid=c.conrelid and i.indisvalid and i.indisready
        and (select array_agg(k.attnum order by k.ord)
             from unnest(c.conkey) with ordinality as k(attnum,ord))
         = (select array_agg(ix.attnum order by ix.ord)
            from unnest(i.indkey::smallint[]) with ordinality as ix(attnum,ord)
            where ix.ord<=cardinality(c.conkey))
    );

  v_rpc_safe :=
    not pg_catalog.has_function_privilege('anon','public.ehos_create_task(uuid,text,smallint,text,text)','EXECUTE')
    and pg_catalog.has_function_privilege('authenticated','public.ehos_create_task(uuid,text,smallint,text,text)','EXECUTE')
    and not pg_catalog.has_function_privilege('anon','public.ehos_decide_approval(uuid,text,text)','EXECUTE')
    and not pg_catalog.has_function_privilege('anon','public.ehos_run_acceptance_tests()','EXECUTE');

  select not exists (
    select 1
    from pg_catalog.pg_class c
    join pg_catalog.pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\'
      and (
        pg_catalog.has_table_privilege('anon',c.oid,'INSERT')
        or pg_catalog.has_table_privilege('anon',c.oid,'UPDATE')
        or pg_catalog.has_table_privilege('anon',c.oid,'DELETE')
        or pg_catalog.has_table_privilege('anon',c.oid,'TRUNCATE')
        or pg_catalog.has_table_privilege('authenticated',c.oid,'INSERT')
        or pg_catalog.has_table_privilege('authenticated',c.oid,'UPDATE')
        or pg_catalog.has_table_privilege('authenticated',c.oid,'DELETE')
        or pg_catalog.has_table_privilege('authenticated',c.oid,'TRUNCATE')
      )
  ) into v_dml_denied;

  v_audit:=private.ehos_verify_audit_chain_internal();

  v_checks:=pg_catalog.jsonb_build_object(
    'database','PASS',
    'schema',case when v_table_count=v_expected then 'PASS' else 'FAIL' end,
    'rls',case when v_rls_count=v_table_count and v_table_count=v_expected then 'PASS' else 'FAIL' end,
    'force_rls',case when v_force_count=v_table_count then 'PASS' else 'FAIL' end,
    'policy_coverage',case when v_policy_missing=0 then 'PASS' else 'FAIL' end,
    'entity_seed',case when v_company_count=4 then 'PASS' else 'FAIL' end,
    'agent_seed',case when v_agent_count=14 then 'PASS' else 'FAIL' end,
    'workflow_rpc_catalogue',case when v_workflow_rpc_count=10 then 'PASS' else 'FAIL' end,
    'foreign_key_indexes',case when v_unindexed_fk_count=0 then 'PASS' else 'FAIL' end,
    'rpc_boundary',case when v_rpc_safe then 'PASS' else 'FAIL' end,
    'direct_dml_boundary',case when v_dml_denied then 'PASS' else 'FAIL' end,
    'audit_chain',case when coalesce((v_audit->>'valid')::boolean,false) then 'PASS' else 'FAIL' end,
    'founder_bootstrap',case when v_founder_count>0 then 'READY' else 'NOT_CONFIGURED' end,
    'auth_users',v_user_count,
    'global_pause',coalesce(v_global_pause,true),
    'integration_pause',coalesce(v_integration_pause,true),
    'ai_execution_enabled',coalesce(v_ai_enabled,false),
    'execution_gate',case when coalesce(v_global_pause,true) then 'GLOBAL_PAUSE_ACTIVE'
      when coalesce(v_integration_pause,true) then 'INTEGRATION_PAUSE_ACTIVE'
      when not coalesce(v_ai_enabled,false) then 'AI_EXECUTION_DISABLED'
      else 'REQUIRES_AUTH_AND_AAL2' end
  );

  return pg_catalog.jsonb_build_object(
    'ok',(v_table_count=v_expected and v_rls_count=v_table_count and v_force_count=v_table_count
      and v_policy_missing=0 and v_company_count=4 and v_agent_count=14
      and v_workflow_rpc_count=10 and v_unindexed_fk_count=0 and v_rpc_safe
      and v_dml_denied and coalesce((v_audit->>'valid')::boolean,false)),
    'component','postgres',
    'checked_at_utc',pg_catalog.to_char(pg_catalog.clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    'public_ehos_tables',v_table_count,
    'rls_enabled_tables',v_rls_count,
    'force_rls_tables',v_force_count,
    'rls_policies',v_policy_count,
    'tables_without_policies',v_policy_missing,
    'workflow_rpc_count',v_workflow_rpc_count,
    'unindexed_foreign_keys',v_unindexed_fk_count,
    'companies_seeded',v_company_count,
    'agents_seeded',v_agent_count,
    'founder_memberships',v_founder_count,
    'audit_chain',v_audit,
    'checks',v_checks
  );
end;
$fn$;

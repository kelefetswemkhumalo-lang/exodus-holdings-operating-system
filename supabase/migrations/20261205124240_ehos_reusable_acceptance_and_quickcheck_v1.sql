
create or replace function private.ehos_acceptance_test_internal()
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_original_sub text:=current_setting('request.jwt.claim.sub',true);
  v_original_claims text:=current_setting('request.jwt.claims',true);
  v_original_claim text:=current_setting('request.jwt.claim',true);
  v_operator uuid:=gen_random_uuid();
  v_founder uuid:=gen_random_uuid();
  v_aion_operator uuid:=gen_random_uuid();
  v_exodus uuid;
  v_aion uuid;
  v_parent uuid;
  v_child uuid;
  v_self_task uuid;
  v_evidence uuid;
  v_request uuid;
  v_out jsonb;
  v_chain jsonb;
  v_tests jsonb;
  v_suffix text:=replace(gen_random_uuid()::text,'-','');
  v_global boolean:=false;
  v_integration boolean:=false;
  v_ai boolean:=false;
  v_idem boolean:=false;
  v_tenant boolean:=false;
  v_cycle boolean:=false;
  v_dependency boolean:=false;
  v_released boolean:=false;
  v_flow boolean:=false;
  v_no_self boolean:=false;
begin
  if auth.uid() is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;

  begin
    select id into v_exodus from public.ehos_companies where slug='exodus';
    select id into v_aion from public.ehos_companies where slug='aion';

    insert into auth.users(id,aud,role,email,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
    values
      (v_operator,'authenticated','authenticated','ehos-acceptance-operator-'||v_suffix||'@example.invalid',now(),'{"provider":"email"}'::jsonb,'{"temporary":true}'::jsonb,now(),now()),
      (v_founder,'authenticated','authenticated','ehos-acceptance-founder-'||v_suffix||'@example.invalid',now(),'{"provider":"email"}'::jsonb,'{"temporary":true}'::jsonb,now(),now()),
      (v_aion_operator,'authenticated','authenticated','ehos-acceptance-aion-'||v_suffix||'@example.invalid',now(),'{"provider":"email"}'::jsonb,'{"temporary":true}'::jsonb,now(),now());
    insert into public.ehos_memberships(company_id,user_id,role_code)
    values(v_exodus,v_operator,'operator'),(v_exodus,v_founder,'founder'),(v_aion,v_aion_operator,'operator');

    perform pg_catalog.set_config('request.jwt.claim.sub',v_operator::text,true);
    perform pg_catalog.set_config('request.jwt.claims',
      pg_catalog.jsonb_build_object('sub',v_operator::text,'role','authenticated','aal','aal2')::text,true);
    v_tenant:=private.ehos_has_company_access(v_exodus) and not private.ehos_has_company_access(v_aion);

    update public.ehos_system_controls set enabled=true where key='global_pause';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic global pause test',1::smallint,'LOW','accept-global-'||v_suffix);
      raise exception using errcode='P0001',message='GLOBAL_PAUSE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='GLOBAL_PAUSE_ACTIVE' then v_global:=true; else raise; end if;
    end;

    update public.ehos_system_controls set enabled=false where key='global_pause';
    update public.ehos_system_controls set enabled=true where key='integration_pause';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic integration pause test',1::smallint,'LOW','accept-integration-'||v_suffix);
      raise exception using errcode='P0001',message='INTEGRATION_PAUSE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='INTEGRATION_PAUSE_ACTIVE' then v_integration:=true; else raise; end if;
    end;

    update public.ehos_system_controls set enabled=false where key='integration_pause';
    update public.ehos_system_controls set enabled=true where key='ai_execution_enabled';
    begin
      perform public.ehos_create_task(v_exodus,'Synthetic disabled AI test',1::smallint,'LOW','accept-ai-disabled-'||v_suffix);
      raise exception using errcode='P0001',message='AI_DISABLED_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='AI_EXECUTION_NOT_YET_APPROVED' then v_ai:=true; else raise; end if;
    end;
    update public.ehos_system_controls set enabled=false where key='ai_execution_enabled';

    v_out:=public.ehos_create_task(v_exodus,'Acceptance parent task',1::smallint,'MEDIUM','accept-parent-'||v_suffix);
    v_parent:=(v_out->'task'->>'id')::uuid;
    v_out:=public.ehos_create_task(v_exodus,'Acceptance dependent task',1::smallint,'MEDIUM','accept-child-'||v_suffix);
    v_child:=(v_out->'task'->>'id')::uuid;

    perform public.ehos_add_task_dependency(v_child,v_parent);
    begin
      perform public.ehos_add_task_dependency(v_parent,v_child);
      raise exception using errcode='P0001',message='DEPENDENCY_CYCLE_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='DEPENDENCY_CYCLE_DETECTED' then v_cycle:=true; else raise; end if;
    end;

    perform public.ehos_transition_task(v_child,'SCOPED','acceptance scope');
    begin
      perform public.ehos_transition_task(v_child,'QUEUED','parent still open');
      raise exception using errcode='P0001',message='DEPENDENCY_COMPLETION_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='TASK_DEPENDENCIES_NOT_COMPLETED' then v_dependency:=true; else raise; end if;
    end;

    v_out:=public.ehos_create_task(v_exodus,'Acceptance idempotency task',1::smallint,'LOW','accept-idem-'||v_suffix);
    v_out:=public.ehos_create_task(v_exodus,'Acceptance idempotency task',1::smallint,'LOW','accept-idem-'||v_suffix);
    v_idem:=coalesce((v_out->>'idempotent_replay')::boolean,false);

    perform public.ehos_transition_task(v_parent,'SCOPED','scope');
    perform public.ehos_transition_task(v_parent,'QUEUED','queue');
    perform public.ehos_transition_task(v_parent,'ASSIGNED','assign');
    perform public.ehos_transition_task(v_parent,'IN PROGRESS','start');
    perform public.ehos_transition_task(v_parent,'WAITING FOR REVIEW','review');

    v_out:=public.ehos_add_evidence(v_parent,'HUMAN_ATTESTATION','Synthetic evidence generated only in rollback-only acceptance test',null,null);
    v_evidence:=(v_out->>'evidence_id')::uuid;
    v_out:=public.ehos_submit_for_founder(v_parent,'Synthetic acceptance deliverable','Validate evidence and independent founder approval',null);
    v_request:=(v_out->>'approval_request_id')::uuid;

    perform pg_catalog.set_config('request.jwt.claim.sub',v_founder::text,true);
    perform pg_catalog.set_config('request.jwt.claims',
      pg_catalog.jsonb_build_object('sub',v_founder::text,'role','authenticated','aal','aal2')::text,true);
    perform public.ehos_verify_evidence(v_evidence,'VERIFIED',null);
    perform public.ehos_decide_approval(v_request,'APPROVE','Synthetic independent acceptance approval');
    if not exists(select 1 from public.ehos_tasks where id=v_parent and status='COMPLETED') then
      raise exception using errcode='P0001',message='TASK_COMPLETION_GATE_FAILED';
    end if;
    v_flow:=true;
    perform public.ehos_transition_task(v_child,'QUEUED','parent completed');
    v_released:=true;

    v_out:=public.ehos_create_task(v_exodus,'Acceptance self approval restriction test',1::smallint,'LOW','accept-self-'||v_suffix);
    v_self_task:=(v_out->'task'->>'id')::uuid;
    perform public.ehos_transition_task(v_self_task,'SCOPED','scope');
    perform public.ehos_transition_task(v_self_task,'QUEUED','queue');
    perform public.ehos_transition_task(v_self_task,'ASSIGNED','assign');
    perform public.ehos_transition_task(v_self_task,'IN PROGRESS','start');
    perform public.ehos_transition_task(v_self_task,'WAITING FOR REVIEW','review');
    v_out:=public.ehos_submit_for_founder(v_self_task,'Founder-proposed test deliverable','A proposer must never approve their own work',null);
    v_request:=(v_out->>'approval_request_id')::uuid;
    begin
      perform public.ehos_decide_approval(v_request,'APPROVE','This self approval should fail');
      raise exception using errcode='P0001',message='SELF_APPROVAL_BARRIER_NOT_ENFORCED';
    exception when others then
      if sqlerrm='NO_SELF_APPROVAL' then v_no_self:=true; else raise; end if;
    end;

    v_chain:=private.ehos_verify_audit_chain_internal();
    v_tests:=pg_catalog.jsonb_build_object(
      'global_pause_blocks_task_creation',v_global,
      'integration_pause_blocks_task_creation',v_integration,
      'ai_execution_flag_blocks_task_creation',v_ai,
      'company_access_predicate_isolation',v_tenant,
      'idempotency_replay',v_idem,
      'dependency_cycle_rejected',v_cycle,
      'unfinished_dependency_blocks_queue',v_dependency,
      'verified_evidence_and_independent_approval_complete_task',v_flow,
      'completed_parent_releases_child',v_released,
      'founder_self_approval_rejected',v_no_self,
      'audit_chain_valid',coalesce((v_chain->>'valid')::boolean,false)
    );
    if exists(select 1 from pg_catalog.jsonb_each(v_tests) e where e.value<>'true'::jsonb) then
      raise exception using errcode='P0001',message='ACCEPTANCE_ASSERTION_FAILED:'||v_tests::text;
    end if;
    raise exception using errcode='P0001',message='EHOS_TEST_ROLLBACK:'||
      pg_catalog.jsonb_build_object('ok',true,'tests',v_tests,'audit_chain',v_chain)::text;

  exception when sqlstate 'P0001' then
    perform pg_catalog.set_config('request.jwt.claim.sub',coalesce(v_original_sub,''),true);
    perform pg_catalog.set_config('request.jwt.claims',coalesce(v_original_claims,''),true);
    perform pg_catalog.set_config('request.jwt.claim',coalesce(v_original_claim,''),true);
    if sqlerrm like 'EHOS_TEST_ROLLBACK:%' then
      return substring(sqlerrm from length('EHOS_TEST_ROLLBACK:')+1)::jsonb;
    end if;
    return pg_catalog.jsonb_build_object('ok',false,'error',sqlerrm,'test_scope_rolled_back',true);

  when others then
    perform pg_catalog.set_config('request.jwt.claim.sub',coalesce(v_original_sub,''),true);
    perform pg_catalog.set_config('request.jwt.claims',coalesce(v_original_claims,''),true);
    perform pg_catalog.set_config('request.jwt.claim',coalesce(v_original_claim,''),true);
    return pg_catalog.jsonb_build_object('ok',false,'sqlstate',sqlstate,'error',sqlerrm,'test_scope_rolled_back',true);
  end;
end;
$fn$;
revoke all on function private.ehos_acceptance_test_internal() from public,anon;
grant execute on function private.ehos_acceptance_test_internal() to authenticated;

create or replace function public.ehos_run_acceptance_tests()
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_acceptance_test_internal(); $fn$;
revoke all on function public.ehos_run_acceptance_tests() from public,anon;
grant execute on function public.ehos_run_acceptance_tests() to authenticated;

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
  v_workflow_rpc_count integer;
  v_unindexed_fk_count integer;
  v_audit jsonb;
  v_checks jsonb;
  v_expected integer:=31;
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

  v_dml_denied :=
    not pg_catalog.has_table_privilege('anon','public.ehos_tasks','INSERT')
    and not pg_catalog.has_table_privilege('anon','public.ehos_tasks','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_tasks','INSERT')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_tasks','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','INSERT')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','DELETE');

  v_audit:=private.ehos_verify_audit_chain_internal();

  v_checks:=pg_catalog.jsonb_build_object(
    'database','PASS',
    'schema',case when v_table_count=v_expected then 'PASS' else 'FAIL' end,
    'rls',case when v_rls_count=v_table_count and v_table_count=v_expected then 'PASS' else 'FAIL' end,
    'policy_coverage',case when v_policy_count>=v_table_count then 'PASS' else 'FAIL' end,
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
    'ok',(v_table_count=v_expected and v_rls_count=v_table_count and v_policy_count>=v_table_count
      and v_company_count=4 and v_agent_count=14 and v_workflow_rpc_count=10
      and v_unindexed_fk_count=0 and v_rpc_safe and v_dml_denied
      and coalesce((v_audit->>'valid')::boolean,false)),
    'component','postgres',
    'checked_at_utc',pg_catalog.to_char(pg_catalog.clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    'public_ehos_tables',v_table_count,
    'rls_enabled_tables',v_rls_count,
    'rls_policies',v_policy_count,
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

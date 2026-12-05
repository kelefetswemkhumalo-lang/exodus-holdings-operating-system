
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated, anon;

create or replace function private.ehos_is_group_founder()
returns boolean language sql stable security definer set search_path=''
as $fn$
  select exists (
    select 1
    from public.ehos_memberships m
    join public.ehos_companies c on c.id=m.company_id
    where m.user_id=(select auth.uid())
      and m.is_active
      and m.role_code='founder'
      and c.slug='exodus'
      and c.is_active
  );
$fn$;

create or replace function private.ehos_has_company_access(p_company_id uuid)
returns boolean language sql stable security definer set search_path=''
as $fn$
  select private.ehos_is_group_founder()
    or exists (
      select 1 from public.ehos_memberships m
      where m.company_id=p_company_id
        and m.user_id=(select auth.uid())
        and m.is_active
    );
$fn$;

create or replace function private.ehos_mfa_satisfied()
returns boolean language sql stable security invoker set search_path=''
as $fn$
  select coalesce((select auth.jwt() ->> 'aal')='aal2',false);
$fn$;

grant execute on function private.ehos_is_group_founder() to authenticated;
grant execute on function private.ehos_has_company_access(uuid) to authenticated;
grant execute on function private.ehos_mfa_satisfied() to authenticated;

drop policy if exists ehos_companies_read_member on public.ehos_companies;
create policy ehos_companies_read_member on public.ehos_companies
  for select to authenticated using (private.ehos_has_company_access(id));
drop policy if exists ehos_memberships_read_self_or_group_founder on public.ehos_memberships;
create policy ehos_memberships_read_self_or_group_founder on public.ehos_memberships
  for select to authenticated
  using (user_id=(select auth.uid()) or private.ehos_is_group_founder());
drop policy if exists ehos_tasks_read_company on public.ehos_tasks;
create policy ehos_tasks_read_company on public.ehos_tasks
  for select to authenticated using (private.ehos_has_company_access(company_id));
drop policy if exists ehos_task_events_read_company on public.ehos_task_events;
create policy ehos_task_events_read_company on public.ehos_task_events
  for select to authenticated using (private.ehos_has_company_access(company_id));
drop policy if exists ehos_audit_events_read_company on public.ehos_audit_events;
create policy ehos_audit_events_read_company on public.ehos_audit_events
  for select to authenticated
  using (
    (company_id is not null and private.ehos_has_company_access(company_id))
    or (company_id is null and private.ehos_is_group_founder())
  );

drop function if exists public.ehos_is_group_founder();
drop function if exists public.ehos_has_company_access(uuid);
drop function if exists public.ehos_mfa_satisfied();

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
  v_existing public.ehos_tasks%rowtype;
  v_task public.ehos_tasks%rowtype;
  v_control boolean;
begin
  if v_user is null then
    raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED';
  end if;
  if p_company_id is null or p_instruction is null
    or length(btrim(p_instruction)) < 5 or length(p_instruction) > 10000
    or p_priority is null or p_priority not in ('LOW','MEDIUM','HIGH','CRITICAL')
    or p_agent_number is null
    or p_idempotency_key is null or length(p_idempotency_key) < 12 or length(p_idempotency_key) > 128 then
    raise exception using errcode='22023',message='INVALID_TASK_INPUT';
  end if;

  select m.role_code into v_role
  from public.ehos_memberships m
  where m.company_id=p_company_id and m.user_id=v_user and m.is_active
    and m.role_code in ('founder','company_admin','operator')
  order by case m.role_code when 'founder' then 1 when 'company_admin' then 2 else 3 end
  limit 1;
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
  if v_company.is_paused then raise exception using errcode='55000',message='COMPANY_PAUSED'; end if;

  select * into v_agent from public.ehos_agents where agent_number=p_agent_number;
  if not found or not v_agent.is_enabled or v_agent.is_paused then
    raise exception using errcode='55000',message='AGENT_DISABLED_OR_PAUSED';
  end if;

  insert into public.ehos_tasks(company_id,assigned_agent_number,created_by,title,objective,priority,idempotency_key)
  values (p_company_id,p_agent_number,v_user,left(btrim(p_instruction),90),btrim(p_instruction),p_priority,p_idempotency_key)
  on conflict (company_id,idempotency_key) do nothing
  returning * into v_task;

  if v_task.id is null then
    select * into v_task from public.ehos_tasks where company_id=p_company_id and idempotency_key=p_idempotency_key;
    return pg_catalog.jsonb_build_object('created',false,'idempotent_replay',true,'task',pg_catalog.to_jsonb(v_task));
  end if;

  insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
  values(p_company_id,v_task.id,v_user,'TASK_RECEIVED',
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority));
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(p_company_id,v_user,'TASK_CREATED','ehos_tasks',v_task.id,
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority,'idempotency_key',p_idempotency_key));

  return pg_catalog.jsonb_build_object('created',true,'idempotent_replay',false,'task',pg_catalog.to_jsonb(v_task));
end;
$fn$;

revoke all on function private.ehos_create_task_internal(uuid,text,smallint,text,text) from public,anon;
grant execute on function private.ehos_create_task_internal(uuid,text,smallint,text,text) to authenticated;

create or replace function public.ehos_create_task(
  p_company_id uuid,p_instruction text,p_agent_number smallint,p_priority text,p_idempotency_key text
)
returns jsonb language sql security invoker set search_path=''
as $fn$
  select private.ehos_create_task_internal($1,$2,$3,$4,$5);
$fn$;
revoke all on function public.ehos_create_task(uuid,text,smallint,text,text) from public,anon;
grant execute on function public.ehos_create_task(uuid,text,smallint,text,text) to authenticated;

create or replace function private.ehos_quickcheck_internal()
returns jsonb language plpgsql volatile security definer set search_path=''
as $fn$
declare
  v_table_count integer;
  v_rls_count integer;
  v_company_count integer;
  v_agent_count integer;
  v_founder_count integer;
  v_user_count integer;
  v_global_pause boolean;
  v_integration_pause boolean;
  v_ai_enabled boolean;
  v_checks jsonb;
begin
  select count(*) into v_table_count
  from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\';
  select count(*) into v_rls_count
  from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind in ('r','p') and c.relname like 'ehos\_%' escape '\' and c.relrowsecurity;
  select count(*) into v_company_count from public.ehos_companies;
  select count(*) into v_agent_count from public.ehos_agents;
  select count(*) into v_founder_count
  from public.ehos_memberships m join public.ehos_companies c on c.id=m.company_id
  where c.slug='exodus' and m.role_code='founder' and m.is_active;
  select count(*) into v_user_count from auth.users;
  select enabled into v_global_pause from public.ehos_system_controls where key='global_pause';
  select enabled into v_integration_pause from public.ehos_system_controls where key='integration_pause';
  select enabled into v_ai_enabled from public.ehos_system_controls where key='ai_execution_enabled';

  v_checks := pg_catalog.jsonb_build_object(
    'database','PASS',
    'schema',case when v_table_count >= 8 then 'PASS' else 'FAIL' end,
    'rls',case when v_rls_count=v_table_count and v_table_count >= 8 then 'PASS' else 'FAIL' end,
    'entity_seed',case when v_company_count=4 then 'PASS' else 'FAIL' end,
    'agent_seed',case when v_agent_count=14 then 'PASS' else 'FAIL' end,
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
    'ok',(v_table_count>=8 and v_rls_count=v_table_count and v_company_count=4 and v_agent_count=14),
    'component','postgres',
    'checked_at_utc',pg_catalog.to_char(pg_catalog.clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    'public_ehos_tables',v_table_count,
    'rls_enabled_tables',v_rls_count,
    'companies_seeded',v_company_count,
    'agents_seeded',v_agent_count,
    'founder_memberships',v_founder_count,
    'checks',v_checks
  );
end;
$fn$;
revoke all on function private.ehos_quickcheck_internal() from public;
grant execute on function private.ehos_quickcheck_internal() to anon,authenticated;

create or replace function public.ehos_quickcheck()
returns jsonb language sql volatile security invoker set search_path=''
as $fn$
  select private.ehos_quickcheck_internal();
$fn$;
revoke all on function public.ehos_quickcheck() from public;
grant execute on function public.ehos_quickcheck() to anon,authenticated;

create index if not exists ehos_memberships_role_idx on public.ehos_memberships(role_code);
create index if not exists ehos_tasks_agent_idx on public.ehos_tasks(assigned_agent_number);
create index if not exists ehos_tasks_creator_idx on public.ehos_tasks(created_by);
create index if not exists ehos_task_events_actor_idx on public.ehos_task_events(actor_user_id);
create index if not exists ehos_audit_events_actor_idx on public.ehos_audit_events(actor_user_id);

create or replace function private.ehos_reject_event_mutation()
returns trigger language plpgsql security invoker set search_path=''
as $fn$
begin
  raise exception using errcode='55000', message='EHOS_EVENT_RECORDS_ARE_APPEND_ONLY';
end;
$fn$;
revoke all on function private.ehos_reject_event_mutation() from public,anon,authenticated;
drop trigger if exists ehos_task_events_immutable on public.ehos_task_events;
create trigger ehos_task_events_immutable before update or delete on public.ehos_task_events
for each row execute function private.ehos_reject_event_mutation();
drop trigger if exists ehos_audit_events_immutable on public.ehos_audit_events;
create trigger ehos_audit_events_immutable before update or delete on public.ehos_audit_events
for each row execute function private.ehos_reject_event_mutation();

comment on schema private is 'Non-exposed EHOS internal security functions. Do not add to Supabase Data API exposed schemas.';
comment on function private.ehos_create_task_internal(uuid,text,smallint,text,text) is 'Internal SECURITY DEFINER task creation engine. Requires auth.uid, company execution role, AAL2 and fail-closed controls.';
comment on function private.ehos_quickcheck_internal() is 'Internal sanitized read-only diagnostic; no tenant-level rows or PII are returned.';

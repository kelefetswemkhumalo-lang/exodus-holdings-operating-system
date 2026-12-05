
-- EHOS Foundation v1: fail-closed, multi-entity, test-first baseline.
create table public.ehos_companies (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug = lower(slug) and slug ~ '^[a-z0-9][a-z0-9-]{1,62}$'),
  name text not null check (length(btrim(name)) between 2 and 120),
  entity_type text not null check (entity_type in ('GROUP_PARENT','OPERATING_VENTURE','TEMPLATE')),
  is_active boolean not null default true,
  is_paused boolean not null default false,
  created_at timestamptz not null default now(),
  unique (id, slug)
);

create table public.ehos_roles (
  code text primary key check (code in ('founder','company_admin','operator','auditor','finance_readonly','viewer')),
  description text not null
);

create table public.ehos_memberships (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id),
  user_id uuid not null references auth.users(id) on delete restrict,
  role_code text not null references public.ehos_roles(code),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (company_id, user_id, role_code)
);
create index ehos_memberships_user_company_active_idx
  on public.ehos_memberships(user_id, company_id) where is_active;

create table public.ehos_system_controls (
  key text primary key,
  enabled boolean not null,
  description text not null,
  updated_at timestamptz not null default now()
);

create table public.ehos_agents (
  agent_number smallint primary key check (agent_number between 1 and 14),
  code text not null unique,
  name text not null,
  purpose text not null,
  is_enabled boolean not null default true,
  is_paused boolean not null default false
);

create table public.ehos_tasks (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id),
  assigned_agent_number smallint not null references public.ehos_agents(agent_number),
  created_by uuid not null references auth.users(id),
  title text not null check (length(btrim(title)) between 3 and 160),
  objective text not null check (length(btrim(objective)) between 5 and 10000),
  priority text not null default 'MEDIUM' check (priority in ('LOW','MEDIUM','HIGH','CRITICAL')),
  status text not null default 'RECEIVED'
    check (status in ('RECEIVED','SCOPED','QUEUED','ASSIGNED','IN PROGRESS','WAITING FOR DEPENDENCY','WAITING FOR REVIEW','BLOCKED','WAITING FOR FOUNDER','COMPLETED','CANCELLED')),
  idempotency_key text not null check (length(idempotency_key) between 12 and 128),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, id),
  unique (company_id, idempotency_key)
);
create index ehos_tasks_company_created_idx on public.ehos_tasks(company_id, created_at desc);

create table public.ehos_task_events (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  actor_user_id uuid references auth.users(id),
  event_type text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  foreign key (company_id, task_id) references public.ehos_tasks(company_id, id) on delete restrict
);
create index ehos_task_events_task_idx on public.ehos_task_events(company_id, task_id, created_at);

create table public.ehos_audit_events (
  id bigint generated always as identity primary key,
  company_id uuid references public.ehos_companies(id),
  actor_user_id uuid references auth.users(id),
  event_type text not null,
  entity_table text,
  entity_id uuid,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index ehos_audit_events_company_created_idx on public.ehos_audit_events(company_id, created_at desc);

-- Seed the legal-entity boundary and 14 workforce roles. No users or memberships are invented.
insert into public.ehos_companies(slug,name,entity_type) values
 ('exodus','Exodus Holdings','GROUP_PARENT'),
 ('aion','AION','OPERATING_VENTURE'),
 ('phunga','PHUNGA','OPERATING_VENTURE'),
 ('future-ventures','Future Ventures','TEMPLATE')
on conflict (slug) do nothing;

insert into public.ehos_roles(code,description) values
 ('founder','Group-level founder; subject to MFA and explicit governance controls'),
 ('company_admin','Company administration within an assigned entity'),
 ('operator','Approved operational task initiation'),
 ('auditor','Read-only audit and assurance access'),
 ('finance_readonly','Read-only finance and reconciliation access'),
 ('viewer','Read-only dashboard access')
on conflict (code) do nothing;

insert into public.ehos_system_controls(key,enabled,description) values
 ('global_pause',true,'Emergency global execution stop. Closed by default during initial commissioning.'),
 ('integration_pause',true,'Stops external integrations and AI-provider calls. Closed by default during initial commissioning.'),
 ('require_mfa_for_governance',true,'Requires aal2 for governed task initiation and control changes.'),
 ('ai_execution_enabled',false,'AI provider execution remains disabled until cost and security gates pass.'),
 ('test_mode',true,'Marks this installation as commissioning/test mode.')
on conflict (key) do nothing;

insert into public.ehos_agents(agent_number,code,name,purpose) values
 (1,'operations','Operations & Workflow','Coordinates operational workflows and task decomposition.'),
 (2,'application-admin','Application Administration','Manages approved application configuration and access requests.'),
 (3,'document-integrity','Document & Data Integrity','Checks document completeness, provenance and data quality.'),
 (4,'compliance-red-team','Compliance Red-Team','Challenges legal, regulatory, privacy and governance assumptions.'),
 (5,'risk-controls','Risk & Internal Controls','Identifies operational, financial and technology risks and control gaps.'),
 (6,'finance-records','Finance Records','Performs read-only financial analysis and reconciliation support.'),
 (7,'customer-support','Customer Support','Prepares customer-support drafts; does not autonomously contact customers.'),
 (8,'collections-admin','Collections Administration','Supports collections administration; no autonomous customer contact.'),
 (9,'security-qa','Technology & Security QA','Tests security, permissions, reliability and kill switches.'),
 (10,'product-process','Product & Process Design','Designs product and process improvements.'),
 (11,'regulatory-monitor','Regulatory Monitoring','Tracks regulatory publications for human verification.'),
 (12,'independent-audit','Independent Audit','Independently reviews evidence, controls and outputs.'),
 (13,'reporting-intelligence','Reporting & Intelligence','Prepares management reports and decision support.'),
 (14,'knowledge-procedures','Knowledge & Procedures Manager','Maintains approved procedures and knowledge records.')
on conflict (agent_number) do nothing;

-- Security-definer membership predicates are narrowly scoped, fixed-search-path and callable only by authenticated sessions.
create or replace function public.ehos_is_group_founder()
returns boolean
language sql
stable
security definer
set search_path = ''
as $fn$
  select exists (
    select 1
    from public.ehos_memberships m
    join public.ehos_companies c on c.id = m.company_id
    where m.user_id = (select auth.uid())
      and m.is_active
      and m.role_code = 'founder'
      and c.slug = 'exodus'
      and c.is_active
  );
$fn$;

create or replace function public.ehos_has_company_access(p_company_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $fn$
  select
    public.ehos_is_group_founder()
    or exists (
      select 1 from public.ehos_memberships m
      where m.company_id = p_company_id
        and m.user_id = (select auth.uid())
        and m.is_active
    );
$fn$;

create or replace function public.ehos_mfa_satisfied()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $fn$
  select coalesce((select auth.jwt() ->> 'aal') = 'aal2', false);
$fn$;

-- Data API tables are read-only to authenticated users; all mutation paths go through governed RPCs.
alter table public.ehos_companies enable row level security;
alter table public.ehos_roles enable row level security;
alter table public.ehos_memberships enable row level security;
alter table public.ehos_system_controls enable row level security;
alter table public.ehos_agents enable row level security;
alter table public.ehos_tasks enable row level security;
alter table public.ehos_task_events enable row level security;
alter table public.ehos_audit_events enable row level security;

revoke all on public.ehos_companies, public.ehos_roles, public.ehos_memberships,
  public.ehos_system_controls, public.ehos_agents, public.ehos_tasks,
  public.ehos_task_events, public.ehos_audit_events from anon, authenticated;

grant select on public.ehos_companies, public.ehos_roles, public.ehos_memberships,
  public.ehos_system_controls, public.ehos_agents, public.ehos_tasks,
  public.ehos_task_events, public.ehos_audit_events to authenticated;

create policy ehos_companies_read_member on public.ehos_companies
  for select to authenticated
  using (public.ehos_has_company_access(id));
create policy ehos_roles_read_authenticated on public.ehos_roles
  for select to authenticated using (true);
create policy ehos_memberships_read_self_or_group_founder on public.ehos_memberships
  for select to authenticated
  using (user_id = (select auth.uid()) or public.ehos_is_group_founder());
create policy ehos_controls_read_authenticated on public.ehos_system_controls
  for select to authenticated using (true);
create policy ehos_agents_read_authenticated on public.ehos_agents
  for select to authenticated using (true);
create policy ehos_tasks_read_company on public.ehos_tasks
  for select to authenticated
  using (public.ehos_has_company_access(company_id));
create policy ehos_task_events_read_company on public.ehos_task_events
  for select to authenticated
  using (public.ehos_has_company_access(company_id));
create policy ehos_audit_events_read_company on public.ehos_audit_events
  for select to authenticated
  using (
    (company_id is not null and public.ehos_has_company_access(company_id))
    or (company_id is null and public.ehos_is_group_founder())
  );

revoke all on function public.ehos_is_group_founder() from public, anon;
revoke all on function public.ehos_has_company_access(uuid) from public, anon;
revoke all on function public.ehos_mfa_satisfied() from public, anon;
grant execute on function public.ehos_is_group_founder() to authenticated;
grant execute on function public.ehos_has_company_access(uuid) to authenticated;
grant execute on function public.ehos_mfa_satisfied() to authenticated;

create or replace function public.ehos_create_task(
  p_company_id uuid,
  p_instruction text,
  p_agent_number smallint,
  p_priority text,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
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
    raise exception using errcode = '28000', message = 'AUTHENTICATION_REQUIRED';
  end if;

  if p_company_id is null
     or p_instruction is null
     or length(btrim(p_instruction)) < 5
     or length(p_instruction) > 10000
     or p_priority not in ('LOW','MEDIUM','HIGH','CRITICAL')
     or p_idempotency_key is null
     or length(p_idempotency_key) < 12
     or length(p_idempotency_key) > 128 then
    raise exception using errcode = '22023', message = 'INVALID_TASK_INPUT';
  end if;

  select m.role_code into v_role
  from public.ehos_memberships m
  where m.company_id = p_company_id
    and m.user_id = v_user
    and m.is_active
    and m.role_code in ('founder','company_admin','operator')
  order by case m.role_code when 'founder' then 1 when 'company_admin' then 2 else 3 end
  limit 1;

  if v_role is null and not public.ehos_is_group_founder() then
    raise exception using errcode = '42501', message = 'COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;

  select * into v_existing
  from public.ehos_tasks
  where company_id = p_company_id and idempotency_key = p_idempotency_key;
  if found then
    return pg_catalog.jsonb_build_object('created', false, 'idempotent_replay', true, 'task', pg_catalog.to_jsonb(v_existing));
  end if;

  select * into v_company from public.ehos_companies where id = p_company_id and is_active;
  if not found then
    raise exception using errcode = 'P0002', message = 'COMPANY_NOT_FOUND_OR_INACTIVE';
  end if;

  select enabled into v_control from public.ehos_system_controls where key = 'global_pause';
  if coalesce(v_control, true) then
    raise exception using errcode = '55000', message = 'GLOBAL_PAUSE_ACTIVE';
  end if;
  select enabled into v_control from public.ehos_system_controls where key = 'integration_pause';
  if coalesce(v_control, true) then
    raise exception using errcode = '55000', message = 'INTEGRATION_PAUSE_ACTIVE';
  end if;
  select enabled into v_control from public.ehos_system_controls where key = 'require_mfa_for_governance';
  if coalesce(v_control, true) and not public.ehos_mfa_satisfied() then
    raise exception using errcode = '42501', message = 'MFA_AAL2_REQUIRED';
  end if;
  select enabled into v_control from public.ehos_system_controls where key = 'ai_execution_enabled';
  if coalesce(v_control, false) then
    raise exception using errcode = '55000', message = 'AI_EXECUTION_NOT_YET_APPROVED';
  end if;

  select * into v_agent from public.ehos_agents where agent_number = p_agent_number;
  if not found or not v_agent.is_enabled or v_agent.is_paused then
    raise exception using errcode = '55000', message = 'AGENT_DISABLED_OR_PAUSED';
  end if;

  insert into public.ehos_tasks(company_id,assigned_agent_number,created_by,title,objective,priority,idempotency_key)
  values (
    p_company_id,p_agent_number,v_user,
    left(btrim(p_instruction),90),btrim(p_instruction),p_priority,p_idempotency_key
  )
  on conflict (company_id,idempotency_key) do nothing
  returning * into v_task;

  if v_task.id is null then
    select * into v_task from public.ehos_tasks
    where company_id = p_company_id and idempotency_key = p_idempotency_key;
    return pg_catalog.jsonb_build_object('created', false, 'idempotent_replay', true, 'task', pg_catalog.to_jsonb(v_task));
  end if;

  insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
  values (p_company_id,v_task.id,v_user,'TASK_RECEIVED',
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority));

  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values (p_company_id,v_user,'TASK_CREATED','ehos_tasks',v_task.id,
    pg_catalog.jsonb_build_object('agent_number',p_agent_number,'priority',p_priority,'idempotency_key',p_idempotency_key));

  return pg_catalog.jsonb_build_object('created', true, 'idempotent_replay', false, 'task', pg_catalog.to_jsonb(v_task));
end;
$fn$;

revoke all on function public.ehos_create_task(uuid,text,smallint,text,text) from public, anon;
grant execute on function public.ehos_create_task(uuid,text,smallint,text,text) to authenticated;

-- Replace the public quickcheck with a sanitized, read-only SECURITY DEFINER diagnostic.
create or replace function public.ehos_quickcheck()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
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
  v_expected_tables integer := 8;
  v_checks jsonb;
begin
  select count(*) into v_table_count
  from pg_catalog.pg_class c
  join pg_catalog.pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r','p')
    and c.relname like 'ehos\_%' escape '\';

  select count(*) into v_rls_count
  from pg_catalog.pg_class c
  join pg_catalog.pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r','p')
    and c.relname like 'ehos\_%' escape '\' and c.relrowsecurity;

  select count(*) into v_company_count from public.ehos_companies;
  select count(*) into v_agent_count from public.ehos_agents;
  select count(*) into v_founder_count
  from public.ehos_memberships m
  join public.ehos_companies c on c.id = m.company_id
  where c.slug = 'exodus' and m.role_code = 'founder' and m.is_active;
  select count(*) into v_user_count from auth.users;
  select enabled into v_global_pause from public.ehos_system_controls where key='global_pause';
  select enabled into v_integration_pause from public.ehos_system_controls where key='integration_pause';
  select enabled into v_ai_enabled from public.ehos_system_controls where key='ai_execution_enabled';

  v_checks := pg_catalog.jsonb_build_object(
    'database', 'PASS',
    'schema', case when v_table_count >= v_expected_tables then 'PASS' else 'FAIL' end,
    'rls', case when v_rls_count = v_table_count and v_table_count >= v_expected_tables then 'PASS' else 'FAIL' end,
    'entity_seed', case when v_company_count = 4 then 'PASS' else 'FAIL' end,
    'agent_seed', case when v_agent_count = 14 then 'PASS' else 'FAIL' end,
    'founder_bootstrap', case when v_founder_count > 0 then 'READY' else 'NOT_CONFIGURED' end,
    'auth_users', v_user_count,
    'global_pause', coalesce(v_global_pause,true),
    'integration_pause', coalesce(v_integration_pause,true),
    'ai_execution_enabled', coalesce(v_ai_enabled,false),
    'execution_gate', case when coalesce(v_global_pause,true) or coalesce(v_integration_pause,true) or coalesce(v_ai_enabled,false) = false
      then 'LOCKED_BY_DESIGN' else 'REQUIRES_AUTH_AND_AAL2' end
  );

  return pg_catalog.jsonb_build_object(
    'ok', (v_table_count >= v_expected_tables and v_rls_count = v_table_count and v_company_count = 4 and v_agent_count = 14),
    'component', 'postgres',
    'checked_at_utc', pg_catalog.to_char(pg_catalog.clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    'public_ehos_tables', v_table_count,
    'rls_enabled_tables', v_rls_count,
    'companies_seeded', v_company_count,
    'agents_seeded', v_agent_count,
    'founder_memberships', v_founder_count,
    'checks', v_checks
  );
end;
$fn$;

revoke all on function public.ehos_quickcheck() from public;
grant execute on function public.ehos_quickcheck() to anon, authenticated;

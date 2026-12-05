
-- EHOS Workforce Governance v1
-- Expand the commissioning core into a tenant-isolated, auditable operating substrate.
-- AI execution and external integrations remain disabled.

create table public.ehos_workspaces (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  slug text not null,
  name text not null,
  status text not null default 'ACTIVE' check (status in ('ACTIVE','PAUSED','ARCHIVED')),
  created_at timestamptz not null default now(),
  unique (company_id,id),
  unique (company_id,slug)
);
insert into public.ehos_workspaces(company_id,slug,name)
select id,'default',name || ' Workspace' from public.ehos_companies
on conflict (company_id,slug) do nothing;

alter table public.ehos_tasks
  add column workspace_id uuid,
  add column requires_evidence boolean not null default true,
  add column blocked_since timestamptz,
  add column completed_at timestamptz,
  add column rework_count integer not null default 0 check (rework_count >= 0);
update public.ehos_tasks t set workspace_id=w.id
from public.ehos_workspaces w
where w.company_id=t.company_id and w.slug='default' and t.workspace_id is null;
alter table public.ehos_tasks alter column workspace_id set not null;
do $$
begin
  if not exists (select 1 from pg_constraint where conname='ehos_tasks_company_workspace_fkey' and conrelid='public.ehos_tasks'::regclass) then
    alter table public.ehos_tasks add constraint ehos_tasks_company_workspace_fkey
      foreign key (company_id,workspace_id) references public.ehos_workspaces(company_id,id) on delete restrict;
  end if;
end $$;
create index ehos_tasks_workspace_status_idx on public.ehos_tasks(company_id,workspace_id,status,created_at desc);

create table public.ehos_task_dependencies (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  depends_on_task_id uuid not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  check (task_id <> depends_on_task_id),
  unique (company_id,task_id,depends_on_task_id),
  foreign key (company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict,
  foreign key (company_id,depends_on_task_id) references public.ehos_tasks(company_id,id) on delete restrict
);
create index ehos_task_dependencies_parent_idx on public.ehos_task_dependencies(company_id,task_id);
create index ehos_task_dependencies_child_idx on public.ehos_task_dependencies(company_id,depends_on_task_id);

create table public.ehos_evidence_items (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  submitted_by uuid not null references auth.users(id),
  evidence_type text not null check (evidence_type in ('DOCUMENT','URL','DATASET','SYSTEM_LOG','HUMAN_ATTESTATION','OTHER')),
  source_uri text,
  sha256_hex text check (sha256_hex is null or sha256_hex ~ '^[0-9a-f]{64}$'),
  description text not null check (length(btrim(description)) between 5 and 2000),
  verification_status text not null default 'PENDING' check (verification_status in ('PENDING','VERIFIED','REJECTED')),
  verified_by uuid references auth.users(id),
  verified_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now(),
  unique (company_id,id),
  foreign key (company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict,
  check ((verification_status='VERIFIED' and verified_by is not null and verified_at is not null)
      or (verification_status<>'VERIFIED' and verified_by is null and verified_at is null))
);
create index ehos_evidence_task_status_idx on public.ehos_evidence_items(company_id,task_id,verification_status);

create table public.ehos_agent_runs (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  agent_number smallint not null references public.ehos_agents(agent_number),
  provider text not null,
  model_name text not null,
  run_role text not null default 'SPECIALIST' check (run_role in ('SPECIALIST','CHALLENGER','SUPERVISOR')),
  status text not null default 'QUEUED' check (status in ('QUEUED','RUNNING','SUCCEEDED','FAILED','CANCELLED','TIMED_OUT')),
  verification_status text not null default 'NOT_REVIEWED' check (verification_status in ('NOT_REVIEWED','CHALLENGE_PASSED','CHALLENGE_FLAGGED','HUMAN_REVIEW_REQUIRED')),
  prompt_tokens integer not null default 0 check (prompt_tokens >= 0),
  completion_tokens integer not null default 0 check (completion_tokens >= 0),
  latency_ms integer check (latency_ms is null or latency_ms >= 0),
  error_code text,
  error_message text,
  started_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz not null default now(),
  unique (company_id,id),
  foreign key (company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict,
  check ((status in ('SUCCEEDED','FAILED','CANCELLED','TIMED_OUT') and ended_at is not null)
      or status in ('QUEUED','RUNNING'))
);
create index ehos_agent_runs_task_idx on public.ehos_agent_runs(company_id,task_id,created_at desc);
create index ehos_agent_runs_status_idx on public.ehos_agent_runs(status,created_at) where status in ('QUEUED','RUNNING');

create table public.ehos_agent_artifacts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  agent_run_id uuid not null,
  artifact_type text not null,
  content jsonb not null,
  content_sha256 text,
  created_at timestamptz not null default now(),
  unique (company_id,id),
  foreign key (company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict,
  foreign key (company_id,agent_run_id) references public.ehos_agent_runs(company_id,id) on delete restrict,
  check (content_sha256 is null or content_sha256 ~ '^[0-9a-f]{64}$')
);
create index ehos_agent_artifacts_task_idx on public.ehos_agent_artifacts(company_id,task_id,created_at desc);

create table public.ehos_approval_requests (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  proposed_by_user_id uuid references auth.users(id),
  proposal_summary text not null,
  why_required text not null,
  unresolved_risks text,
  status text not null default 'PENDING' check (status in ('PENDING','APPROVED','REVISE','REJECTED','HOLD','CANCELLED')),
  decided_by_user_id uuid references auth.users(id),
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  unique (company_id,id),
  foreign key (company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict,
  check ((status in ('APPROVED','REVISE','REJECTED','HOLD') and decided_by_user_id is not null and decided_at is not null)
      or (status in ('PENDING','CANCELLED') and decided_by_user_id is null and decided_at is null))
);
create index ehos_approval_requests_task_idx on public.ehos_approval_requests(company_id,task_id,status);

create table public.ehos_approval_decisions (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  approval_request_id uuid not null,
  decided_by_user_id uuid not null references auth.users(id),
  decision text not null check (decision in ('APPROVE','REVISE','REJECT','HOLD')),
  rationale text not null check (length(btrim(rationale)) between 5 and 4000),
  created_at timestamptz not null default now(),
  unique (company_id,approval_request_id),
  foreign key (company_id,approval_request_id) references public.ehos_approval_requests(company_id,id) on delete restrict
);
create index ehos_approval_decisions_actor_idx on public.ehos_approval_decisions(decided_by_user_id);

create table public.ehos_compliance_reviews (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  task_id uuid not null,
  reviewer_agent_number smallint references public.ehos_agents(agent_number),
  classification text not null check (classification in ('LAW','REGULATION','GUIDANCE','INTERPRETATION','ASSUMPTION','INTERNAL_POLICY')),
  severity text not null check (severity in ('LOW','MEDIUM','HIGH','CRITICAL')),
  recommendation text not null check (recommendation in ('PASS','REVISE','HOLD','REJECT')),
  source_citation text,
  source_date date,
  unresolved_questions text,
  resolution_status text not null default 'OPEN' check (resolution_status in ('OPEN','RESOLVED','ACCEPTED_RISK')),
  resolved_by uuid references auth.users(id),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  unique(company_id,id),
  foreign key (company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict,
  check ((resolution_status='OPEN' and resolved_by is null and resolved_at is null)
      or (resolution_status<>'OPEN' and resolved_by is not null and resolved_at is not null))
);
create index ehos_compliance_task_open_idx on public.ehos_compliance_reviews(company_id,task_id,resolution_status,recommendation);

create table public.ehos_exceptions (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  task_id uuid,
  category text not null,
  severity text not null check (severity in ('LOW','MEDIUM','HIGH','CRITICAL')),
  status text not null default 'OPEN' check (status in ('OPEN','ACKNOWLEDGED','RESOLVED','SUPPRESSED')),
  description text not null,
  detected_by text not null,
  resolved_by uuid references auth.users(id),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  unique(company_id,id),
  foreign key(company_id,task_id) references public.ehos_tasks(company_id,id) on delete restrict
);
create index ehos_exceptions_open_idx on public.ehos_exceptions(company_id,severity,created_at desc) where status='OPEN';

create table public.ehos_provider_circuits (
  provider text primary key,
  state text not null default 'CLOSED' check (state in ('CLOSED','OPEN','HALF_OPEN')),
  consecutive_failures integer not null default 0 check (consecutive_failures>=0),
  cooldown_until timestamptz,
  last_failure_reason text,
  opened_at timestamptz,
  updated_at timestamptz not null default now()
);

create table public.ehos_model_usage_logs (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  agent_run_id uuid not null,
  provider text not null,
  model_name text not null,
  prompt_tokens integer not null default 0 check (prompt_tokens>=0),
  completion_tokens integer not null default 0 check (completion_tokens>=0),
  billed_amount numeric(14,4) not null default 0 check (billed_amount>=0),
  currency char(3) not null default 'ZAR' check (currency='ZAR'),
  created_at timestamptz not null default now(),
  foreign key(company_id,agent_run_id) references public.ehos_agent_runs(company_id,id) on delete restrict
);
create index ehos_model_usage_run_idx on public.ehos_model_usage_logs(company_id,agent_run_id);

create table public.ehos_documents (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  document_type text not null,
  title text not null,
  version_label text not null,
  content_uri text,
  sha256_hex text check (sha256_hex is null or sha256_hex ~ '^[0-9a-f]{64}$'),
  approval_status text not null default 'DRAFT' check (approval_status in ('DRAFT','PENDING','APPROVED','REJECTED','SUPERSEDED')),
  created_by uuid references auth.users(id),
  approved_by uuid references auth.users(id),
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  unique(company_id,id),
  unique(company_id,document_type,title,version_label),
  check ((approval_status='APPROVED' and approved_by is not null and approved_at is not null)
      or (approval_status<>'APPROVED' and approved_by is null and approved_at is null))
);

create table public.ehos_knowledge_articles (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  document_id uuid not null,
  title text not null,
  is_current boolean not null default false,
  created_at timestamptz not null default now(),
  unique(company_id,id),
  foreign key(company_id,document_id) references public.ehos_documents(company_id,id) on delete restrict
);
create index ehos_knowledge_documents_idx on public.ehos_knowledge_articles(company_id,document_id);

create table public.ehos_knowledge_versions (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  article_id uuid not null,
  version_label text not null,
  content_sha256 text not null check (content_sha256 ~ '^[0-9a-f]{64}$'),
  approved_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique(company_id,article_id,version_label),
  foreign key(company_id,article_id) references public.ehos_knowledge_articles(company_id,id) on delete restrict
);

create table public.ehos_finance_records (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  source_system text not null,
  external_reference text not null,
  record_date date not null,
  transaction_type text not null,
  description text,
  amount numeric(16,2) not null,
  currency char(3) not null default 'ZAR' check(currency='ZAR'),
  source_hash text,
  imported_at timestamptz not null default now(),
  unique(company_id,id),
  unique(company_id,source_system,external_reference)
);
create index ehos_finance_records_date_idx on public.ehos_finance_records(company_id,record_date desc);

create table public.ehos_reconciliation_batches (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  batch_reference text not null,
  period_start date not null,
  period_end date not null,
  status text not null default 'OPEN' check(status in ('OPEN','MATCHING','REVIEW','RECONCILED','CLOSED')),
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique(company_id,id),
  unique(company_id,batch_reference),
  check(period_end>=period_start)
);

create table public.ehos_reconciliation_matches (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null,
  batch_id uuid not null,
  finance_record_id uuid not null,
  match_status text not null default 'UNMATCHED' check(match_status in ('UNMATCHED','MATCHED','EXCEPTION','REVIEWED')),
  confidence numeric(5,4) check(confidence between 0 and 1),
  notes text,
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  foreign key(company_id,batch_id) references public.ehos_reconciliation_batches(company_id,id) on delete restrict,
  foreign key(company_id,finance_record_id) references public.ehos_finance_records(company_id,id) on delete restrict,
  unique(company_id,batch_id,finance_record_id)
);
create index ehos_reconciliation_matches_batch_idx on public.ehos_reconciliation_matches(company_id,batch_id,match_status);

create table public.ehos_report_snapshots (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  report_type text not null check(report_type in ('DAILY','WEEKLY','MONTHLY','QUARTERLY','GROUP_AGGREGATE')),
  period_start date not null,
  period_end date not null,
  payload jsonb not null,
  generated_by uuid references auth.users(id),
  approved_by uuid references auth.users(id),
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  unique(company_id,id),
  check(period_end>=period_start),
  check((approved_by is null and approved_at is null) or (approved_by is not null and approved_at is not null))
);
create index ehos_report_snapshots_period_idx on public.ehos_report_snapshots(company_id,report_type,period_end desc);

create table public.ehos_control_tests (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.ehos_companies(id) on delete restrict,
  control_code text not null,
  result text not null check(result in ('PASS','FAIL','NOT_TESTED','NOT_APPLICABLE')),
  evidence_reference text,
  tester_user_id uuid references auth.users(id),
  tested_at timestamptz not null default now(),
  notes text
);
create index ehos_control_tests_company_control_idx on public.ehos_control_tests(company_id,control_code,tested_at desc);

create table public.ehos_workflow_templates (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  is_active boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.ehos_workflow_steps (
  id uuid primary key default gen_random_uuid(),
  template_id uuid not null references public.ehos_workflow_templates(id) on delete restrict,
  step_number smallint not null check(step_number>0),
  name text not null,
  agent_number smallint references public.ehos_agents(agent_number),
  requires_human_review boolean not null default true,
  configuration jsonb not null default '{}'::jsonb,
  unique(template_id,step_number)
);

create table public.ehos_feature_flags (
  key text primary key,
  enabled boolean not null default false,
  description text not null,
  updated_at timestamptz not null default now()
);
insert into public.ehos_feature_flags(key,enabled,description) values
 ('dual_pass_review',false,'Disabled until independent challenger and evidence provenance are verified.'),
 ('external_customer_messaging',false,'Always disabled in initial releases; no autonomous customer contact.'),
 ('finance_mutations',false,'Finance records and reconciliation sources remain read-only.'),
 ('ai_provider_execution',false,'Disabled until zero-cost quota controls and security gates are proven.')
on conflict(key) do nothing;

create table public.ehos_release_gates (
  gate_code text primary key,
  title text not null,
  status text not null default 'PENDING' check(status in ('PENDING','PASS','FAIL','WAIVED')),
  evidence_reference text,
  verified_by uuid references auth.users(id),
  verified_at timestamptz,
  notes text,
  check((status in ('PASS','WAIVED') and verified_by is not null and verified_at is not null)
     or (status in ('PENDING','FAIL') and verified_by is null and verified_at is null))
);
insert into public.ehos_release_gates(gate_code,title) values
 ('G01','Source control, reproducible build and dependency lock'),
 ('G02','Database migrations and schema integrity'),
 ('G03','RLS and cross-company isolation'),
 ('G04','Founder bootstrap and TOTP MFA'),
 ('G05','Task state machine and evidence gates'),
 ('G06','Approval independence and no-self-approval'),
 ('G07','Audit chain and append-only integrity'),
 ('G08','Provider cost ceiling and kill-switch enforcement'),
 ('G09','Watchdog recovery and operational monitoring'),
 ('G10','Backup, restore, POPIA/NCA review and founder release approval')
on conflict(gate_code) do nothing;

-- Explicit company-scoped data access; no direct client DML is granted.
do $policies$
declare
  t text;
  company_tables text[] := array[
    'ehos_workspaces','ehos_task_dependencies','ehos_evidence_items','ehos_agent_runs',
    'ehos_agent_artifacts','ehos_approval_requests','ehos_approval_decisions',
    'ehos_compliance_reviews','ehos_exceptions','ehos_model_usage_logs','ehos_documents',
    'ehos_knowledge_articles','ehos_knowledge_versions','ehos_finance_records',
    'ehos_reconciliation_batches','ehos_reconciliation_matches','ehos_report_snapshots',
    'ehos_control_tests'
  ];
  global_tables text[] := array['ehos_provider_circuits','ehos_workflow_templates','ehos_workflow_steps','ehos_feature_flags'];
begin
  foreach t in array company_tables loop
    execute format('alter table public.%I enable row level security',t);
    execute format('revoke all on public.%I from anon, authenticated',t);
    execute format('grant select on public.%I to authenticated',t);
    execute format('create policy %I on public.%I for select to authenticated using ((select private.ehos_has_company_access(company_id)))',t||'_read_company',t);
  end loop;
  foreach t in array global_tables loop
    execute format('alter table public.%I enable row level security',t);
    execute format('revoke all on public.%I from anon, authenticated',t);
    execute format('grant select on public.%I to authenticated',t);
    execute format('create policy %I on public.%I for select to authenticated using (true)',t||'_read_authenticated',t);
  end loop;
end
$policies$;

alter table public.ehos_release_gates enable row level security;
revoke all on public.ehos_release_gates from anon,authenticated;
grant select on public.ehos_release_gates to authenticated;
create policy ehos_release_gates_founder_read on public.ehos_release_gates
  for select to authenticated using ((select private.ehos_is_group_founder()));

-- Keep direct mutation unavailable even for authenticated operators.
revoke insert,update,delete,truncate,references,trigger on all tables in schema public from anon,authenticated;
grant select on all tables in schema public to authenticated;

-- Add append-only, ordered audit hash chain. Chain sequence is assigned while holding the
-- singleton head-row lock, not from an identity sequence (avoids concurrent sequence/order inversion).
create table private.ehos_audit_chain_head (
  singleton boolean primary key default true check(singleton),
  last_seq bigint not null default 0,
  last_hash text not null default 'GENESIS',
  updated_at timestamptz not null default now()
);
insert into private.ehos_audit_chain_head(singleton,last_seq,last_hash)
values(true,0,'GENESIS') on conflict(singleton) do nothing;

alter table public.ehos_audit_events
  add column chain_seq bigint,
  add column prev_hash text,
  add column record_hash text;
create unique index ehos_audit_events_chain_seq_uidx on public.ehos_audit_events(chain_seq);

create or replace function private.ehos_compute_audit_hash(
  p_chain_seq bigint,p_prev_hash text,p_company_id uuid,p_actor_user_id uuid,
  p_event_type text,p_entity_table text,p_entity_id uuid,p_payload jsonb,p_created_at timestamptz
) returns text
language sql immutable security invoker set search_path=''
as $fn$
  select pg_catalog.encode(
    extensions.digest(
      pg_catalog.convert_to(
        pg_catalog.concat_ws(E'\x1f',
          p_chain_seq::text,coalesce(p_prev_hash,''),coalesce(p_company_id::text,''),
          coalesce(p_actor_user_id::text,''),coalesce(p_event_type,''),
          coalesce(p_entity_table,''),coalesce(p_entity_id::text,''),
          coalesce(p_payload,'{}'::jsonb)::text,
          pg_catalog.to_char(p_created_at at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
        ),
        'UTF8'
      ),
      'sha256'
    ),
    'hex'
  );
$fn$;

create or replace function private.ehos_audit_chain_before_insert()
returns trigger language plpgsql security definer set search_path=''
as $fn$
declare
  h private.ehos_audit_chain_head%rowtype;
begin
  select * into h from private.ehos_audit_chain_head where singleton=true for update;
  if not found then
    insert into private.ehos_audit_chain_head(singleton,last_seq,last_hash)
    values(true,0,'GENESIS') returning * into h;
  end if;
  new.chain_seq := h.last_seq + 1;
  new.prev_hash := h.last_hash;
  new.created_at := coalesce(new.created_at,pg_catalog.clock_timestamp());
  new.record_hash := private.ehos_compute_audit_hash(
    new.chain_seq,new.prev_hash,new.company_id,new.actor_user_id,new.event_type,
    new.entity_table,new.entity_id,new.payload,new.created_at
  );
  update private.ehos_audit_chain_head
  set last_seq=new.chain_seq,last_hash=new.record_hash,updated_at=pg_catalog.clock_timestamp()
  where singleton=true;
  return new;
end;
$fn$;
revoke all on function private.ehos_audit_chain_before_insert() from public,anon,authenticated;
drop trigger if exists ehos_audit_chain_before_insert on public.ehos_audit_events;
create trigger ehos_audit_chain_before_insert before insert on public.ehos_audit_events
for each row execute function private.ehos_audit_chain_before_insert();

create or replace function private.ehos_verify_audit_chain_internal()
returns jsonb language plpgsql stable security definer set search_path=''
as $fn$
declare
  r record;
  v_seq bigint := 0;
  v_prev text := 'GENESIS';
  v_expected text;
  v_total bigint := 0;
  v_broken bigint := null;
  h private.ehos_audit_chain_head%rowtype;
begin
  for r in select * from public.ehos_audit_events order by chain_seq loop
    v_expected := private.ehos_compute_audit_hash(
      r.chain_seq,r.prev_hash,r.company_id,r.actor_user_id,r.event_type,
      r.entity_table,r.entity_id,r.payload,r.created_at
    );
    v_total := v_total + 1;
    if r.chain_seq <> v_seq + 1 or r.prev_hash is distinct from v_prev or r.record_hash is distinct from v_expected then
      v_broken := r.chain_seq;
      exit;
    end if;
    v_seq := r.chain_seq;
    v_prev := r.record_hash;
  end loop;
  select * into h from private.ehos_audit_chain_head where singleton=true;
  if v_broken is null and (h.last_seq <> v_seq or h.last_hash is distinct from v_prev) then
    v_broken := v_seq + 1;
  end if;
  return pg_catalog.jsonb_build_object(
    'valid',v_broken is null,'records_checked',v_total,'last_verified_seq',v_seq,
    'head_matches',v_broken is null,'broken_seq_num',v_broken
  );
end;
$fn$;
revoke all on function private.ehos_verify_audit_chain_internal() from public,anon;
grant execute on function private.ehos_verify_audit_chain_internal() to authenticated;

create or replace function public.ehos_verify_audit_chain()
returns jsonb language sql stable security invoker set search_path=''
as $fn$ select private.ehos_verify_audit_chain_internal(); $fn$;
revoke all on function public.ehos_verify_audit_chain() from public,anon;
grant execute on function public.ehos_verify_audit_chain() to authenticated;

-- Enforced task lifecycle, dependency, evidence, compliance and independent approval gates.
create or replace function private.ehos_enforce_task_fsm()
returns trigger language plpgsql security definer set search_path=''
as $fn$
declare
  v_valid boolean := false;
begin
  if new.status = old.status then
    if new.company_id is distinct from old.company_id or new.created_by is distinct from old.created_by
       or new.idempotency_key is distinct from old.idempotency_key then
      raise exception using errcode='55000',message='IMMUTABLE_TASK_IDENTITY_FIELDS';
    end if;
    return new;
  end if;

  v_valid := case old.status
    when 'RECEIVED' then new.status in ('SCOPED','CANCELLED')
    when 'SCOPED' then new.status in ('QUEUED','BLOCKED','CANCELLED')
    when 'QUEUED' then new.status in ('ASSIGNED','BLOCKED','CANCELLED')
    when 'ASSIGNED' then new.status in ('IN PROGRESS','BLOCKED','CANCELLED')
    when 'IN PROGRESS' then new.status in ('WAITING FOR DEPENDENCY','WAITING FOR REVIEW','BLOCKED','WAITING FOR FOUNDER','CANCELLED')
    when 'WAITING FOR DEPENDENCY' then new.status in ('QUEUED','BLOCKED','CANCELLED')
    when 'WAITING FOR REVIEW' then new.status in ('IN PROGRESS','WAITING FOR FOUNDER','CANCELLED')
    when 'BLOCKED' then new.status in ('SCOPED','QUEUED','CANCELLED')
    when 'WAITING FOR FOUNDER' then new.status in ('IN PROGRESS','COMPLETED','CANCELLED')
    else false
  end;
  if not v_valid then
    raise exception using errcode='55000',message='INVALID_TASK_STATE_TRANSITION';
  end if;

  if new.status in ('QUEUED','ASSIGNED','IN PROGRESS') and exists (
    select 1 from public.ehos_task_dependencies d
    join public.ehos_tasks parent on parent.id=d.depends_on_task_id and parent.company_id=d.company_id
    where d.company_id=new.company_id and d.task_id=new.id and parent.status<>'COMPLETED'
  ) then
    raise exception using errcode='55000',message='TASK_DEPENDENCIES_NOT_COMPLETED';
  end if;

  if new.status='COMPLETED' then
    if exists (
      select 1 from public.ehos_compliance_reviews cr
      where cr.company_id=new.company_id and cr.task_id=new.id
        and cr.recommendation in ('HOLD','REJECT') and cr.resolution_status='OPEN'
    ) then
      raise exception using errcode='55000',message='UNRESOLVED_COMPLIANCE_HOLD';
    end if;
    if new.requires_evidence and not exists (
      select 1 from public.ehos_evidence_items e
      where e.company_id=new.company_id and e.task_id=new.id and e.verification_status='VERIFIED'
    ) then
      raise exception using errcode='55000',message='VERIFIED_EVIDENCE_REQUIRED';
    end if;
    if not exists (
      select 1 from public.ehos_approval_requests ar
      where ar.company_id=new.company_id and ar.task_id=new.id and ar.status='APPROVED'
    ) then
      raise exception using errcode='55000',message='INDEPENDENT_FOUNDER_APPROVAL_REQUIRED';
    end if;
    if exists (
      select 1 from public.ehos_task_dependencies d
      join public.ehos_tasks parent on parent.id=d.depends_on_task_id and parent.company_id=d.company_id
      where d.company_id=new.company_id and d.task_id=new.id and parent.status<>'COMPLETED'
    ) then
      raise exception using errcode='55000',message='TASK_DEPENDENCIES_NOT_COMPLETED';
    end if;
    new.completed_at := pg_catalog.clock_timestamp();
  end if;

  if old.status='BLOCKED' and new.status<>'BLOCKED' then
    new.blocked_since := null;
  elsif old.status<>'BLOCKED' and new.status='BLOCKED' then
    new.blocked_since := pg_catalog.clock_timestamp();
  end if;
  new.updated_at := pg_catalog.clock_timestamp();
  return new;
end;
$fn$;
revoke all on function private.ehos_enforce_task_fsm() from public,anon,authenticated;
drop trigger if exists ehos_task_fsm_before_update on public.ehos_tasks;
create trigger ehos_task_fsm_before_update before update on public.ehos_tasks
for each row execute function private.ehos_enforce_task_fsm();

create or replace function private.ehos_task_after_update()
returns trigger language plpgsql security definer set search_path=''
as $fn$
begin
  if new.status is distinct from old.status then
    insert into public.ehos_task_events(company_id,task_id,actor_user_id,event_type,details)
    values(new.company_id,new.id,auth.uid(),'TASK_STATUS_CHANGED',
      pg_catalog.jsonb_build_object('previous_status',old.status,'new_status',new.status));
    insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
    values(new.company_id,auth.uid(),'TASK_STATUS_CHANGED','ehos_tasks',new.id,
      pg_catalog.jsonb_build_object('previous_status',old.status,'new_status',new.status));
  end if;
  return new;
end;
$fn$;
revoke all on function private.ehos_task_after_update() from public,anon,authenticated;
drop trigger if exists ehos_task_status_audit_after_update on public.ehos_tasks;
create trigger ehos_task_status_audit_after_update after update on public.ehos_tasks
for each row execute function private.ehos_task_after_update();

-- Dependency insertion serializes graph changes per company and checks reachability before insert.
create or replace function private.ehos_add_task_dependency_internal(p_task_id uuid,p_depends_on_task_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_company uuid;
  v_role text;
  v_cycle boolean;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  select company_id into v_company from public.ehos_tasks where id=p_task_id;
  if v_company is null then raise exception using errcode='P0002',message='TASK_NOT_FOUND'; end if;
  select role_code into v_role from public.ehos_memberships
    where company_id=v_company and user_id=v_user and is_active
      and role_code in ('founder','company_admin','operator') limit 1;
  if v_role is null and not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED';
  end if;
  if p_task_id=p_depends_on_task_id then raise exception using errcode='22023',message='SELF_DEPENDENCY_NOT_ALLOWED'; end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_company::text,0));

  with recursive reach(task_id) as (
    select p_depends_on_task_id
    union
    select d.depends_on_task_id
    from public.ehos_task_dependencies d
    join reach r on r.task_id=d.task_id
    where d.company_id=v_company
  )
  select exists(select 1 from reach where task_id=p_task_id) into v_cycle;
  if v_cycle then raise exception using errcode='23514',message='DEPENDENCY_CYCLE_DETECTED'; end if;

  insert into public.ehos_task_dependencies(company_id,task_id,depends_on_task_id,created_by)
  values(v_company,p_task_id,p_depends_on_task_id,v_user)
  on conflict(company_id,task_id,depends_on_task_id) do nothing;

  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_company,v_user,'TASK_DEPENDENCY_ADDED','ehos_tasks',p_task_id,
    pg_catalog.jsonb_build_object('depends_on_task_id',p_depends_on_task_id));
  return pg_catalog.jsonb_build_object('ok',true,'company_id',v_company,'task_id',p_task_id,'depends_on_task_id',p_depends_on_task_id);
end;
$fn$;
revoke all on function private.ehos_add_task_dependency_internal(uuid,uuid) from public,anon;
grant execute on function private.ehos_add_task_dependency_internal(uuid,uuid) to authenticated;
create or replace function public.ehos_add_task_dependency(p_task_id uuid,p_depends_on_task_id uuid)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_add_task_dependency_internal($1,$2); $fn$;
revoke all on function public.ehos_add_task_dependency(uuid,uuid) from public,anon;
grant execute on function public.ehos_add_task_dependency(uuid,uuid) to authenticated;

-- Evidence submitter and verifier must be different humans; verification is an AAL2 founder action.
create or replace function private.ehos_add_evidence_internal(
  p_task_id uuid,p_evidence_type text,p_description text,p_source_uri text,p_sha256_hex text
) returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_company uuid;
  v_role text;
  v_item public.ehos_evidence_items%rowtype;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  select company_id into v_company from public.ehos_tasks where id=p_task_id and status not in ('COMPLETED','CANCELLED');
  if v_company is null then raise exception using errcode='P0002',message='OPEN_TASK_NOT_FOUND'; end if;
  select role_code into v_role from public.ehos_memberships
    where company_id=v_company and user_id=v_user and is_active
      and role_code in ('founder','company_admin','operator') limit 1;
  if v_role is null and not private.ehos_is_group_founder() then raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED'; end if;
  if p_evidence_type not in ('DOCUMENT','URL','DATASET','SYSTEM_LOG','HUMAN_ATTESTATION','OTHER')
     or p_description is null or length(btrim(p_description))<5 then
    raise exception using errcode='22023',message='INVALID_EVIDENCE_INPUT';
  end if;
  if p_source_uri is not null and p_source_uri !~ '^https://' then
    raise exception using errcode='22023',message='EVIDENCE_URI_MUST_USE_HTTPS';
  end if;
  if p_sha256_hex is not null and p_sha256_hex !~ '^[0-9a-f]{64}$' then
    raise exception using errcode='22023',message='INVALID_SHA256';
  end if;
  insert into public.ehos_evidence_items(company_id,task_id,submitted_by,evidence_type,description,source_uri,sha256_hex)
  values(v_company,p_task_id,v_user,p_evidence_type,btrim(p_description),p_source_uri,p_sha256_hex)
  returning * into v_item;
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_company,v_user,'EVIDENCE_SUBMITTED','ehos_evidence_items',v_item.id,
    pg_catalog.jsonb_build_object('task_id',p_task_id,'evidence_type',p_evidence_type,'sha256_present',p_sha256_hex is not null));
  return pg_catalog.jsonb_build_object('ok',true,'evidence_id',v_item.id,'verification_status',v_item.verification_status);
end;
$fn$;
revoke all on function private.ehos_add_evidence_internal(uuid,text,text,text,text) from public,anon;
grant execute on function private.ehos_add_evidence_internal(uuid,text,text,text,text) to authenticated;
create or replace function public.ehos_add_evidence(p_task_id uuid,p_evidence_type text,p_description text,p_source_uri text default null,p_sha256_hex text default null)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_add_evidence_internal($1,$2,$3,$4,$5); $fn$;
revoke all on function public.ehos_add_evidence(uuid,text,text,text,text) from public,anon;
grant execute on function public.ehos_add_evidence(uuid,text,text,text,text) to authenticated;

create or replace function private.ehos_verify_evidence_internal(p_evidence_id uuid,p_decision text,p_rejection_reason text default null)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_item public.ehos_evidence_items%rowtype;
begin
  if v_user is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_decision not in ('VERIFIED','REJECTED') then raise exception using errcode='22023',message='INVALID_EVIDENCE_DECISION'; end if;
  select * into v_item from public.ehos_evidence_items where id=p_evidence_id for update;
  if not found then raise exception using errcode='P0002',message='EVIDENCE_NOT_FOUND'; end if;
  if v_item.submitted_by=v_user then raise exception using errcode='42501',message='EVIDENCE_SELF_VERIFICATION_FORBIDDEN'; end if;
  if v_item.verification_status<>'PENDING' then raise exception using errcode='55000',message='EVIDENCE_ALREADY_DECIDED'; end if;
  update public.ehos_evidence_items
  set verification_status=p_decision,
      verified_by=case when p_decision='VERIFIED' then v_user else null end,
      verified_at=case when p_decision='VERIFIED' then pg_catalog.clock_timestamp() else null end,
      rejection_reason=case when p_decision='REJECTED' then left(coalesce(p_rejection_reason,'Rejected by independent reviewer'),1000) else null end
  where id=p_evidence_id;
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_item.company_id,v_user,'EVIDENCE_'||p_decision,'ehos_evidence_items',p_evidence_id,
    pg_catalog.jsonb_build_object('task_id',v_item.task_id,'submitted_by',v_item.submitted_by));
  return pg_catalog.jsonb_build_object('ok',true,'evidence_id',p_evidence_id,'verification_status',p_decision);
end;
$fn$;
revoke all on function private.ehos_verify_evidence_internal(uuid,text,text) from public,anon;
grant execute on function private.ehos_verify_evidence_internal(uuid,text,text) to authenticated;
create or replace function public.ehos_verify_evidence(p_evidence_id uuid,p_decision text,p_rejection_reason text default null)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_verify_evidence_internal($1,$2,$3); $fn$;
revoke all on function public.ehos_verify_evidence(uuid,text,text) from public,anon;
grant execute on function public.ehos_verify_evidence(uuid,text,text) to authenticated;

-- Task lifecycle transitions and founder approval are separate transactions with explicit identity/MFA checks.
create or replace function private.ehos_transition_task_internal(p_task_id uuid,p_next_status text,p_reason text default null)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_task public.ehos_tasks%rowtype;
  v_role text;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  select * into v_task from public.ehos_tasks where id=p_task_id for update;
  if not found then raise exception using errcode='P0002',message='TASK_NOT_FOUND'; end if;
  select role_code into v_role from public.ehos_memberships
    where company_id=v_task.company_id and user_id=v_user and is_active
      and role_code in ('founder','company_admin','operator') limit 1;
  if v_role is null and not private.ehos_is_group_founder() then raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED'; end if;
  if p_next_status in ('WAITING FOR FOUNDER','COMPLETED') and not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  update public.ehos_tasks set status=p_next_status where id=p_task_id returning * into v_task;
  return pg_catalog.jsonb_build_object('ok',true,'task_id',v_task.id,'status',v_task.status);
end;
$fn$;
revoke all on function private.ehos_transition_task_internal(uuid,text,text) from public,anon;
grant execute on function private.ehos_transition_task_internal(uuid,text,text) to authenticated;
create or replace function public.ehos_transition_task(p_task_id uuid,p_next_status text,p_reason text default null)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_transition_task_internal($1,$2,$3); $fn$;
revoke all on function public.ehos_transition_task(uuid,text,text) from public,anon;
grant execute on function public.ehos_transition_task(uuid,text,text) to authenticated;

create or replace function private.ehos_submit_for_founder_internal(p_task_id uuid,p_summary text,p_why text,p_risks text default null)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_task public.ehos_tasks%rowtype;
  v_request public.ehos_approval_requests%rowtype;
  v_role text;
begin
  if v_user is null then raise exception using errcode='28000',message='AUTHENTICATION_REQUIRED'; end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  select * into v_task from public.ehos_tasks where id=p_task_id for update;
  if not found then raise exception using errcode='P0002',message='TASK_NOT_FOUND'; end if;
  select role_code into v_role from public.ehos_memberships
    where company_id=v_task.company_id and user_id=v_user and is_active
      and role_code in ('founder','company_admin','operator') limit 1;
  if v_role is null and not private.ehos_is_group_founder() then raise exception using errcode='42501',message='COMPANY_EXECUTION_ROLE_REQUIRED'; end if;
  if v_task.status not in ('IN PROGRESS','WAITING FOR REVIEW') then
    raise exception using errcode='55000',message='TASK_NOT_READY_FOR_FOUNDER_REVIEW';
  end if;
  if p_summary is null or length(btrim(p_summary))<5 or p_why is null or length(btrim(p_why))<5 then
    raise exception using errcode='22023',message='APPROVAL_SUMMARY_AND_REASON_REQUIRED';
  end if;
  insert into public.ehos_approval_requests(company_id,task_id,proposed_by_user_id,proposal_summary,why_required,unresolved_risks)
  values(v_task.company_id,v_task.id,v_user,btrim(p_summary),btrim(p_why),p_risks)
  returning * into v_request;
  update public.ehos_tasks set status='WAITING FOR FOUNDER' where id=p_task_id;
  return pg_catalog.jsonb_build_object('ok',true,'approval_request_id',v_request.id,'task_id',p_task_id,'status','WAITING FOR FOUNDER');
end;
$fn$;
revoke all on function private.ehos_submit_for_founder_internal(uuid,text,text,text) from public,anon;
grant execute on function private.ehos_submit_for_founder_internal(uuid,text,text,text) to authenticated;
create or replace function public.ehos_submit_for_founder(p_task_id uuid,p_summary text,p_why text,p_risks text default null)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_submit_for_founder_internal($1,$2,$3,$4); $fn$;
revoke all on function public.ehos_submit_for_founder(uuid,text,text,text) from public,anon;
grant execute on function public.ehos_submit_for_founder(uuid,text,text,text) to authenticated;

create or replace function private.ehos_decide_approval_internal(p_request_id uuid,p_decision text,p_rationale text)
returns jsonb language plpgsql security definer set search_path=''
as $fn$
declare
  v_user uuid := auth.uid();
  v_req public.ehos_approval_requests%rowtype;
  v_task public.ehos_tasks%rowtype;
begin
  if v_user is null or not private.ehos_is_group_founder() then raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED'; end if;
  if not private.ehos_mfa_satisfied() then raise exception using errcode='42501',message='MFA_AAL2_REQUIRED'; end if;
  if p_decision not in ('APPROVE','REVISE','REJECT','HOLD') or p_rationale is null or length(btrim(p_rationale))<5 then
    raise exception using errcode='22023',message='VALID_DECISION_AND_RATIONALE_REQUIRED';
  end if;
  select * into v_req from public.ehos_approval_requests where id=p_request_id for update;
  if not found then raise exception using errcode='P0002',message='APPROVAL_REQUEST_NOT_FOUND'; end if;
  if v_req.status<>'PENDING' then raise exception using errcode='55000',message='APPROVAL_REQUEST_ALREADY_DECIDED'; end if;
  if v_req.proposed_by_user_id=v_user then raise exception using errcode='42501',message='NO_SELF_APPROVAL'; end if;
  select * into v_task from public.ehos_tasks where id=v_req.task_id for update;
  if v_task.status<>'WAITING FOR FOUNDER' then raise exception using errcode='55000',message='TASK_NOT_AWAITING_FOUNDER'; end if;

  insert into public.ehos_approval_decisions(company_id,approval_request_id,decided_by_user_id,decision,rationale)
  values(v_req.company_id,v_req.id,v_user,p_decision,btrim(p_rationale));
  update public.ehos_approval_requests
    set status=p_decision,decided_by_user_id=v_user,decided_at=pg_catalog.clock_timestamp()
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
  return pg_catalog.jsonb_build_object('ok',true,'approval_request_id',v_req.id,'decision',p_decision);
end;
$fn$;
revoke all on function private.ehos_decide_approval_internal(uuid,text,text) from public,anon;
grant execute on function private.ehos_decide_approval_internal(uuid,text,text) to authenticated;
create or replace function public.ehos_decide_approval(p_request_id uuid,p_decision text,p_rationale text)
returns jsonb language sql security invoker set search_path=''
as $fn$ select private.ehos_decide_approval_internal($1,$2,$3); $fn$;
revoke all on function public.ehos_decide_approval(uuid,text,text) from public,anon;
grant execute on function public.ehos_decide_approval(uuid,text,text) to authenticated;

-- Extend the fast health probe with deeper schema, policy, privilege and audit-chain checks.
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
  v_audit jsonb;
  v_checks jsonb;
  v_expected integer := 31;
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
    and pg_catalog.has_function_privilege('authenticated','public.ehos_create_task(uuid,text,smallint,text,text)','EXECUTE')
    and not pg_catalog.has_function_privilege('anon','public.ehos_decide_approval(uuid,text,text)','EXECUTE');
  v_dml_denied :=
    not pg_catalog.has_table_privilege('anon','public.ehos_tasks','INSERT')
    and not pg_catalog.has_table_privilege('anon','public.ehos_tasks','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_tasks','INSERT')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_tasks','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','INSERT')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','UPDATE')
    and not pg_catalog.has_table_privilege('authenticated','public.ehos_audit_events','DELETE');
  v_audit := private.ehos_verify_audit_chain_internal();

  v_checks := pg_catalog.jsonb_build_object(
    'database','PASS',
    'schema',case when v_table_count=v_expected then 'PASS' else 'FAIL' end,
    'rls',case when v_rls_count=v_table_count and v_table_count=v_expected then 'PASS' else 'FAIL' end,
    'policy_coverage',case when v_policy_count>=v_table_count then 'PASS' else 'FAIL' end,
    'entity_seed',case when v_company_count=4 then 'PASS' else 'FAIL' end,
    'agent_seed',case when v_agent_count=14 then 'PASS' else 'FAIL' end,
    'rpc_boundary',case when v_rpc_safe then 'PASS' else 'FAIL' end,
    'direct_dml_boundary',case when v_dml_denied then 'PASS' else 'FAIL' end,
    'audit_chain',case when coalesce((v_audit->>'valid')::boolean,false) then 'PASS' else 'FAIL' end,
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
    'ok',(v_table_count=v_expected and v_rls_count=v_table_count and v_policy_count>=v_table_count
      and v_company_count=4 and v_agent_count=14 and v_rpc_safe and v_dml_denied
      and coalesce((v_audit->>'valid')::boolean,false)),
    'component','postgres',
    'checked_at_utc',pg_catalog.to_char(pg_catalog.clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    'public_ehos_tables',v_table_count,
    'rls_enabled_tables',v_rls_count,
    'rls_policies',v_policy_count,
    'companies_seeded',v_company_count,
    'agents_seeded',v_agent_count,
    'founder_memberships',v_founder_count,
    'audit_chain',v_audit,
    'checks',v_checks
  );
end;
$fn$;

comment on table public.ehos_finance_records is 'Read-only operational finance mirror. No bank links, payment initiation, transfers or credit decisions.';
comment on table public.ehos_provider_circuits is 'Provider circuit-breaker state. AI provider execution remains globally disabled until release gate G08 passes.';
comment on table public.ehos_release_gates is 'Founder-controlled release gate register. Every PASS requires a named verifier and evidence reference.';
comment on function private.ehos_enforce_task_fsm() is 'Database-enforced state machine, evidence gate, unresolved compliance gate and independent founder approval gate.';

begin;
alter table public.ehos_company_agent_assignments
  drop constraint if exists ehos_company_agent_assignments_scope_check;
alter table public.ehos_company_agent_assignments
  add constraint ehos_company_agent_assignments_scope_check
  check (assignment_scope in ('GROUP_EXECUTIVE','GROUP_COORDINATION','DEDICATED_SPECIALIST'));

insert into public.ehos_company_agent_assignments(company_id,agent_number,assignment_scope,is_enabled)
select c.id,15,'GROUP_COORDINATION',true
from public.ehos_companies c
where c.slug in ('aion','aura','phunga')
on conflict (company_id,agent_number) do update
set assignment_scope=excluded.assignment_scope,is_enabled=excluded.is_enabled;

create index if not exists ehos_company_agent_assignments_agent_idx
  on public.ehos_company_agent_assignments(agent_number);

commit;
begin;
alter table public.ehos_company_agent_assignments
  drop constraint if exists ehos_company_agent_assignments_scope_check;
alter table public.ehos_company_agent_assignments
  add constraint ehos_company_agent_assignments_scope_check
  check (assignment_scope in ('GROUP_EXECUTIVE','GROUP_COORDINATION','GROUP_SHARED_SPECIALIST','DEDICATED_SPECIALIST'));

insert into public.ehos_company_agent_assignments(company_id,agent_number,assignment_scope,is_enabled)
select c.id,a.agent_number,'GROUP_SHARED_SPECIALIST',true
from public.ehos_companies c
cross join public.ehos_agents a
where c.slug='exodus' and a.agent_number between 1 and 14
on conflict (company_id,agent_number) do update
set assignment_scope=excluded.assignment_scope,is_enabled=excluded.is_enabled;

commit;
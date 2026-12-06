-- Retire temporary tenant-isolation commissioning infrastructure after
-- the genuine founder-AAL2, two-token Data API probe passed and cleanup was verified.

revoke select on table
  public.ehos_companies,
  public.ehos_audit_events,
  public.ehos_agents,
  public.ehos_release_gates
from service_role;

revoke select, insert, delete on table
  public.ehos_memberships,
  public.ehos_exceptions
from service_role;

drop function if exists public.ehos_try_acquire_tenant_probe_lock(uuid, integer);
drop function if exists public.ehos_release_tenant_probe_lock(uuid);

drop table if exists public.commissioning_probe_locks;

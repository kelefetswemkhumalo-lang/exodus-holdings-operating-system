-- Minimal server-side privileges for the temporary, founder-gated tenant-isolation probe.
-- service_role retains BYPASSRLS, but BYPASSRLS does not imply SQL table privileges.
-- No client role receives additional privileges; no UPDATE/UPSERT is granted.

grant select on table
  public.ehos_companies,
  public.ehos_audit_events,
  public.ehos_agents,
  public.ehos_release_gates
to service_role;

grant select, insert, delete on table
  public.ehos_memberships,
  public.ehos_exceptions
to service_role;

comment on table public.commissioning_probe_locks is
  'Internal single-flight leases for the temporary founder-authorised tenant-isolation probe; no client access.';


-- Single-flight lock for the temporary authenticated tenant-isolation probe.
-- The lock is internal test coordination, not business workflow data.
-- It is inaccessible to anon/authenticated clients and expires automatically.

create table public.commissioning_probe_locks (
  lock_key text primary key check (lock_key = 'tenant-isolation'),
  run_id uuid not null,
  lease_expires_at timestamptz not null,
  created_at timestamptz not null default pg_catalog.now()
);

alter table public.commissioning_probe_locks enable row level security;
alter table public.commissioning_probe_locks force row level security;

revoke all on table public.commissioning_probe_locks from public, anon, authenticated;
grant select, insert, update, delete on table public.commissioning_probe_locks to service_role;

create or replace function public.ehos_try_acquire_tenant_probe_lock(
  p_run_id uuid,
  p_lease_seconds integer default 600
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_acquired boolean := false;
begin
  if auth.role() <> 'service_role' then
    raise exception using errcode = '42501', message = 'SERVICE_ROLE_REQUIRED';
  end if;

  insert into public.commissioning_probe_locks(lock_key, run_id, lease_expires_at)
  values (
    'tenant-isolation',
    p_run_id,
    pg_catalog.clock_timestamp()
      + pg_catalog.make_interval(secs => least(greatest(p_lease_seconds, 60), 900))
  )
  on conflict (lock_key) do update
    set run_id = excluded.run_id,
        lease_expires_at = excluded.lease_expires_at,
        created_at = pg_catalog.clock_timestamp()
    where public.commissioning_probe_locks.lease_expires_at < pg_catalog.clock_timestamp()
  returning true into v_acquired;

  return coalesce(v_acquired, false);
end;
$function$;

create or replace function public.ehos_release_tenant_probe_lock(p_run_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_deleted integer := 0;
begin
  if auth.role() <> 'service_role' then
    raise exception using errcode = '42501', message = 'SERVICE_ROLE_REQUIRED';
  end if;

  delete from public.commissioning_probe_locks
  where lock_key = 'tenant-isolation'
    and run_id = p_run_id;

  get diagnostics v_deleted = row_count;
  return v_deleted = 1;
end;
$function$;

revoke all on function public.ehos_try_acquire_tenant_probe_lock(uuid, integer) from public, anon, authenticated;
revoke all on function public.ehos_release_tenant_probe_lock(uuid) from public, anon, authenticated;
grant execute on function public.ehos_try_acquire_tenant_probe_lock(uuid, integer) to service_role;
grant execute on function public.ehos_release_tenant_probe_lock(uuid) to service_role;

comment on table public.commissioning_probe_locks is
  'Internal single-flight leases for temporary commissioning tests; no client access.';

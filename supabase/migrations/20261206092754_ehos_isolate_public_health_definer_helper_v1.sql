
create or replace function private.ehos_public_health_internal()
returns jsonb
language sql
security definer
set search_path = ''
as $function$
  select pg_catalog.jsonb_build_object(
    'ok', coalesce(q.is_ok, false),
    'status', case when coalesce(q.is_ok, false) then 'FOUNDATION_HEALTHY' else 'DEGRADED' end
  )
  from (
    select coalesce(
      (private.ehos_quickcheck_internal()->>'ok')::boolean,
      false
    ) as is_ok
  ) as q;
$function$;

revoke all on function private.ehos_public_health_internal() from public;
grant execute on function private.ehos_public_health_internal() to anon, authenticated;

create or replace function public.ehos_public_health()
returns jsonb
language sql
security invoker
set search_path = ''
as $function$
  select private.ehos_public_health_internal();
$function$;

revoke all on function public.ehos_public_health() from public;
grant execute on function public.ehos_public_health() to anon, authenticated;

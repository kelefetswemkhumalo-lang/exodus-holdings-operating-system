
create or replace function public.ehos_quickcheck()
returns jsonb
language sql
volatile
security invoker
set search_path = ''
as $ehos$
  select pg_catalog.jsonb_build_object(
    'ok', true,
    'component', 'postgres',
    'checked_at_utc', pg_catalog.to_char(
      pg_catalog.clock_timestamp() at time zone 'UTC',
      'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
    ),
    'public_table_count', (
      select pg_catalog.count(*)
      from pg_catalog.pg_class as c
      join pg_catalog.pg_namespace as n on n.oid = c.relnamespace
      where n.nspname = 'public'
        and c.relkind in ('r', 'p')
        and c.relname not like 'pg_%'
    )
  );
$ehos$;

revoke all on function public.ehos_quickcheck() from public;
grant execute on function public.ehos_quickcheck() to anon, authenticated;

comment on function public.ehos_quickcheck() is
  'Public, read-only infrastructure smoke test. Returns no tenant or user data.';

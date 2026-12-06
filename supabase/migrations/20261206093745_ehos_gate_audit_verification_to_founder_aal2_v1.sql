
create or replace function private.ehos_verify_audit_chain_for_founder()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
begin
  if auth.uid() is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  return private.ehos_verify_audit_chain_internal();
end;
$function$;

revoke all on function private.ehos_verify_audit_chain_for_founder() from public;
grant execute on function private.ehos_verify_audit_chain_for_founder() to authenticated;

revoke execute on function private.ehos_verify_audit_chain_internal() from anon, authenticated;

create or replace function public.ehos_verify_audit_chain()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $function$
  select private.ehos_verify_audit_chain_for_founder();
$function$;

revoke all on function public.ehos_verify_audit_chain() from public;
grant execute on function public.ehos_verify_audit_chain() to authenticated;


create or replace function private.ehos_grant_company_membership_internal(
  p_company_id uuid,
  p_email text,
  p_role_code text,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid:=auth.uid();
  v_user uuid;
  v_membership public.ehos_memberships%rowtype;
  v_company public.ehos_companies%rowtype;
  v_email text:=lower(btrim(coalesce(p_email,'')));
begin
  if v_actor is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_company_id is null or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'
    or p_role_code is null
    or p_role_code not in ('operator','company_admin','finance_readonly','auditor','viewer')
    or p_reason is null or length(btrim(p_reason))<10 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='VALID_COMPANY_EMAIL_ROLE_AND_REASON_REQUIRED';
  end if;

  select * into v_company from public.ehos_companies where id=p_company_id and is_active for share;
  if not found then raise exception using errcode='P0002',message='ACTIVE_COMPANY_NOT_FOUND'; end if;

  select u.id into v_user from auth.users u where lower(u.email)=v_email limit 1;
  if v_user is null then raise exception using errcode='P0002',message='AUTH_USER_NOT_PROVISIONED'; end if;
  if v_user=v_actor then raise exception using errcode='42501',message='FOUNDER_CANNOT_GRANT_ROLE_TO_SELF'; end if;

  insert into public.ehos_memberships(company_id,user_id,role_code,is_active)
  values(p_company_id,v_user,p_role_code,true)
  on conflict(company_id,user_id,role_code)
  do update set is_active=true
  returning * into v_membership;

  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(p_company_id,v_actor,'COMPANY_MEMBERSHIP_GRANTED','ehos_memberships',v_membership.id,
    pg_catalog.jsonb_build_object(
      'target_user_id',v_user,
      'target_email',v_email,
      'role_code',p_role_code,
      'reason',btrim(p_reason)
    ));

  return pg_catalog.jsonb_build_object(
    'ok',true,
    'membership_id',v_membership.id,
    'company_id',p_company_id,
    'user_id',v_user,
    'email',v_email,
    'role_code',p_role_code,
    'is_active',true
  );
end;
$function$;

create or replace function private.ehos_revoke_company_membership_internal(
  p_membership_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid:=auth.uid();
  v_membership public.ehos_memberships%rowtype;
begin
  if v_actor is null or not private.ehos_is_group_founder() then
    raise exception using errcode='42501',message='GROUP_FOUNDER_REQUIRED';
  end if;
  if not private.ehos_mfa_satisfied() then
    raise exception using errcode='42501',message='MFA_AAL2_REQUIRED';
  end if;
  if p_membership_id is null or p_reason is null
    or length(btrim(p_reason))<10 or length(p_reason)>1000 then
    raise exception using errcode='22023',message='MEMBERSHIP_AND_REASON_REQUIRED';
  end if;

  select * into v_membership from public.ehos_memberships where id=p_membership_id for update;
  if not found then raise exception using errcode='P0002',message='MEMBERSHIP_NOT_FOUND'; end if;
  if v_membership.role_code='founder' then
    raise exception using errcode='42501',message='FOUNDER_MEMBERSHIP_CANNOT_BE_REVOKED_HERE';
  end if;
  if not v_membership.is_active then
    return pg_catalog.jsonb_build_object('ok',true,'changed',false,'membership_id',v_membership.id,'is_active',false);
  end if;

  update public.ehos_memberships set is_active=false where id=v_membership.id;
  insert into public.ehos_audit_events(company_id,actor_user_id,event_type,entity_table,entity_id,payload)
  values(v_membership.company_id,v_actor,'COMPANY_MEMBERSHIP_REVOKED','ehos_memberships',v_membership.id,
    pg_catalog.jsonb_build_object(
      'target_user_id',v_membership.user_id,
      'role_code',v_membership.role_code,
      'reason',btrim(p_reason)
    ));

  return pg_catalog.jsonb_build_object('ok',true,'changed',true,'membership_id',v_membership.id,'is_active',false);
end;
$function$;

create or replace function public.ehos_grant_company_membership(
 p_company_id uuid,p_email text,p_role_code text,p_reason text
)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_grant_company_membership_internal($1,$2,$3,$4); $function$;

create or replace function public.ehos_revoke_company_membership(
 p_membership_id uuid,p_reason text
)
returns jsonb language sql security invoker set search_path=''
as $function$ select private.ehos_revoke_company_membership_internal($1,$2); $function$;

revoke all on function public.ehos_grant_company_membership(uuid,text,text,text) from public;
revoke all on function public.ehos_revoke_company_membership(uuid,text) from public;
grant execute on function public.ehos_grant_company_membership(uuid,text,text,text) to authenticated;
grant execute on function public.ehos_revoke_company_membership(uuid,text) to authenticated;

revoke all on function private.ehos_grant_company_membership_internal(uuid,text,text,text) from public;
revoke all on function private.ehos_revoke_company_membership_internal(uuid,text) from public;
grant execute on function private.ehos_grant_company_membership_internal(uuid,text,text,text) to authenticated;
grant execute on function private.ehos_revoke_company_membership_internal(uuid,text) to authenticated;

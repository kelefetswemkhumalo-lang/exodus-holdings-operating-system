-- Restrict private EHOS helper RPC execution to authenticated sessions.
-- The read-only quickcheck helper remains available to anon because the
-- public diagnostics endpoint intentionally invokes it.
revoke execute on function private.ehos_compute_audit_hash(bigint,text,uuid,uuid,text,text,uuid,jsonb,timestamptz) from public, anon;
grant execute on function private.ehos_compute_audit_hash(bigint,text,uuid,uuid,text,text,uuid,jsonb,timestamptz) to authenticated;

revoke execute on function private.ehos_has_company_access(uuid) from public, anon;
grant execute on function private.ehos_has_company_access(uuid) to authenticated;

revoke execute on function private.ehos_is_group_founder() from public, anon;
grant execute on function private.ehos_is_group_founder() to authenticated;

revoke execute on function private.ehos_mfa_satisfied() from public, anon;
grant execute on function private.ehos_mfa_satisfied() to authenticated;

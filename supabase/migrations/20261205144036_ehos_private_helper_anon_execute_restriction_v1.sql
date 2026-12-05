-- Restrict private EHOS helper RPC execution to authenticated sessions.
-- Keep the read-only quickcheck helper callable by anon because the public
-- diagnostic endpoint intentionally uses it; all other private helpers below
-- are not required by anonymous clients.
revoke execute on function private.ehos_compute_audit_hash(bigint,text,uuid,uuid,text,text,uuid,jsonb,timestamptz) from public, anon;
grant execute on function private.ehos_compute_audit_hash(bigint,text,uuid,uuid,text,text,uuid,jsonb,timestamptz) to authenticated;

revoke execute on function private.ehos_has_company_access(uuid) from public, anon;
grant execute on function private.ehos_has_company_access(uuid) to authenticated;

revoke execute on function private.ehos_is_group_founder() from public, anon;
grant execute on function private.ehos_is_group_founder() to authenticated;

revoke execute on function private.ehos_mfa_satisfied() from public, anon;
grant execute on function private.ehos_mfa_satisfied() to authenticated;

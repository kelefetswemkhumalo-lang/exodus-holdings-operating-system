-- Post-regression rollback state verification for Chief of Staff wrapper probe.
DO $ehos_cos_wrapper_rollback$
DECLARE
  v_mfa boolean;
  v_audit jsonb;
  v_users integer;
BEGIN
  SELECT enabled INTO v_mfa
  FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';
  IF v_mfa IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'COS_WRAPPER_ROLLBACK_FAILED: governance MFA is not true';
  END IF;

  SELECT count(*) INTO v_users
  FROM auth.users
  WHERE email LIKE 'ehos-cos-wrapper-%@example.invalid';
  IF v_users<>0 THEN
    RAISE EXCEPTION 'COS_WRAPPER_ROLLBACK_FAILED: % synthetic Auth users persisted',v_users;
  END IF;

  SELECT private.ehos_verify_audit_chain_internal() INTO v_audit;
  IF coalesce((v_audit->>'valid')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'COS_WRAPPER_ROLLBACK_FAILED: audit chain invalid: %',v_audit::text;
  END IF;
END
$ehos_cos_wrapper_rollback$;

SELECT 'PASS' AS result,
       (SELECT enabled FROM public.ehos_system_controls WHERE key='require_mfa_for_governance') AS governance_mfa_enabled,
       (SELECT count(*) FROM auth.users WHERE email LIKE 'ehos-cos-wrapper-%@example.invalid') AS synthetic_cos_users_remaining,
       private.ehos_verify_audit_chain_internal() AS audit_chain;

-- Post-regression state verification. The PR #5 test file must have completed with ROLLBACK.
DO $ehos_pr5_rollback_assertions$
DECLARE
  v_audit jsonb;
  v_mfa boolean;
BEGIN
  IF EXISTS (SELECT 1 FROM public.ehos_tasks WHERE title IN (
    'AAL2 evidence probe','AAL2 dependency A','AAL2 dependency B',
    'AAL2 override dependency A','AAL2 override dependency B'
  )) THEN
    RAISE EXCEPTION 'FAIL: PR #5 test tasks persisted after ROLLBACK';
  END IF;

  SELECT enabled INTO v_mfa
  FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';
  IF v_mfa IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'FAIL: governance MFA control did not return to true';
  END IF;

  SELECT private.ehos_verify_audit_chain_internal() INTO v_audit;
  IF coalesce((v_audit->>'valid')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'FAIL: audit chain invalid after PR #5 test rollback: %',v_audit::text;
  END IF;
END;
$ehos_pr5_rollback_assertions$;

SELECT
  'PASS' AS result,
  (SELECT count(*) FROM public.ehos_tasks WHERE title IN (
    'AAL2 evidence probe','AAL2 dependency A','AAL2 dependency B',
    'AAL2 override dependency A','AAL2 override dependency B'
  )) AS pr5_fixture_tasks_remaining,
  (SELECT enabled FROM public.ehos_system_controls WHERE key='require_mfa_for_governance') AS governance_mfa_enabled,
  private.ehos_verify_audit_chain_internal() AS audit_chain;

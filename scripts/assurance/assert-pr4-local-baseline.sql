-- Verify that the temporary PR #5 and Chief of Staff migrations has been removed from the local replay.
DO $ehos_pr4_baseline_assertions$
DECLARE
  v_major integer;
  v_migrations integer;
  v_mfa boolean;
BEGIN
  v_major := current_setting('server_version_num')::integer / 10000;
  IF v_major <> 17 THEN
    RAISE EXCEPTION 'FAIL: expected PostgreSQL 17, got %', v_major;
  END IF;

  SELECT count(*) INTO v_migrations
  FROM supabase_migrations.schema_migrations
  WHERE version ~ '^[0-9]{14}$';
  IF v_migrations <> 58 THEN
    RAISE EXCEPTION 'FAIL: expected the exact 58-migration PR #4 baseline, got %',v_migrations;
  END IF;

  SELECT enabled INTO v_mfa
  FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';
  IF v_mfa IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'FAIL: governance MFA control not enabled in 58-migration baseline';
  END IF;
END;
$ehos_pr4_baseline_assertions$;

SELECT 'PASS' AS result,
       current_setting('server_version') AS postgres_version,
       (SELECT count(*) FROM supabase_migrations.schema_migrations WHERE version ~ '^[0-9]{14}$') AS applied_migrations,
       (SELECT enabled FROM public.ehos_system_controls WHERE key='require_mfa_for_governance') AS governance_mfa_enabled;

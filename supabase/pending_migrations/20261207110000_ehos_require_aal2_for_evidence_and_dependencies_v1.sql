-- PROPOSED SECURITY HARDENING — NOT PART OF THE APPLIED MIGRATION ARCHIVE.
-- Review and validate in an isolated database before promotion to supabase/migrations.
-- Enforces the existing require_mfa_for_governance control on authenticated
-- evidence-submission and task-dependency writes. A missing control row fails closed.

CREATE OR REPLACE FUNCTION private.ehos_add_evidence_internal(
  p_task_id uuid,
  p_evidence_type text,
  p_description text,
  p_source_uri text,
  p_sha256_hex text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_company uuid;
  v_role text;
  v_item public.ehos_evidence_items%rowtype;
  v_mfa_required boolean;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION USING errcode='28000', message='AUTHENTICATION_REQUIRED';
  END IF;

  SELECT enabled
    INTO v_mfa_required
  FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';

  IF v_mfa_required IS DISTINCT FROM false
     AND NOT private.ehos_mfa_satisfied() THEN
    RAISE EXCEPTION USING errcode='42501', message='MFA_AAL2_REQUIRED';
  END IF;

  SELECT company_id
    INTO v_company
  FROM public.ehos_tasks
  WHERE id=p_task_id
    AND status NOT IN ('COMPLETED','CANCELLED');

  IF v_company IS NULL THEN
    RAISE EXCEPTION USING errcode='P0002', message='OPEN_TASK_NOT_FOUND';
  END IF;

  SELECT role_code
    INTO v_role
  FROM public.ehos_memberships
  WHERE company_id=v_company
    AND user_id=v_user
    AND is_active
    AND role_code IN ('founder','company_admin','operator')
  LIMIT 1;

  IF v_role IS NULL AND NOT private.ehos_is_group_founder() THEN
    RAISE EXCEPTION USING errcode='42501', message='COMPANY_EXECUTION_ROLE_REQUIRED';
  END IF;

  IF p_evidence_type IS NULL
     OR p_evidence_type NOT IN ('DOCUMENT','URL','DATASET','SYSTEM_LOG','HUMAN_ATTESTATION','OTHER')
     OR p_description IS NULL
     OR length(btrim(p_description))<5 THEN
    RAISE EXCEPTION USING errcode='22023', message='INVALID_EVIDENCE_INPUT';
  END IF;

  IF p_source_uri IS NOT NULL AND p_source_uri !~ '^https://' THEN
    RAISE EXCEPTION USING errcode='22023', message='EVIDENCE_URI_MUST_USE_HTTPS';
  END IF;

  IF p_sha256_hex IS NOT NULL AND p_sha256_hex !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION USING errcode='22023', message='INVALID_SHA256';
  END IF;

  INSERT INTO public.ehos_evidence_items(
    company_id,task_id,submitted_by,evidence_type,description,source_uri,sha256_hex
  )
  VALUES(
    v_company,p_task_id,v_user,p_evidence_type,btrim(p_description),p_source_uri,p_sha256_hex
  )
  RETURNING * INTO v_item;

  INSERT INTO public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  )
  VALUES(
    v_company,v_user,'EVIDENCE_SUBMITTED','ehos_evidence_items',v_item.id,
    pg_catalog.jsonb_build_object(
      'task_id',p_task_id,
      'evidence_type',p_evidence_type,
      'sha256_present',p_sha256_hex IS NOT NULL
    )
  );

  RETURN pg_catalog.jsonb_build_object(
    'ok',true,
    'evidence_id',v_item.id,
    'verification_status',v_item.verification_status
  );
END;
$function$;

CREATE OR REPLACE FUNCTION private.ehos_add_task_dependency_internal(
  p_task_id uuid,
  p_depends_on_task_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_company uuid;
  v_role text;
  v_cycle boolean;
  v_dependency_id uuid;
  v_mfa_required boolean;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION USING errcode='28000', message='AUTHENTICATION_REQUIRED';
  END IF;

  SELECT enabled
    INTO v_mfa_required
  FROM public.ehos_system_controls
  WHERE key='require_mfa_for_governance';

  IF v_mfa_required IS DISTINCT FROM false
     AND NOT private.ehos_mfa_satisfied() THEN
    RAISE EXCEPTION USING errcode='42501', message='MFA_AAL2_REQUIRED';
  END IF;

  SELECT company_id
    INTO v_company
  FROM public.ehos_tasks
  WHERE id=p_task_id;

  IF v_company IS NULL THEN
    RAISE EXCEPTION USING errcode='P0002', message='TASK_NOT_FOUND';
  END IF;

  SELECT role_code
    INTO v_role
  FROM public.ehos_memberships
  WHERE company_id=v_company
    AND user_id=v_user
    AND is_active
    AND role_code IN ('founder','company_admin','operator')
  LIMIT 1;

  IF v_role IS NULL AND NOT private.ehos_is_group_founder() THEN
    RAISE EXCEPTION USING errcode='42501', message='COMPANY_EXECUTION_ROLE_REQUIRED';
  END IF;

  IF p_depends_on_task_id IS NULL OR p_task_id=p_depends_on_task_id THEN
    RAISE EXCEPTION USING errcode='22023', message='SELF_DEPENDENCY_NOT_ALLOWED';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_company::text,0)
  );

  WITH RECURSIVE reach(task_id) AS (
    SELECT p_depends_on_task_id
    UNION
    SELECT d.depends_on_task_id
    FROM public.ehos_task_dependencies d
    JOIN reach r ON r.task_id=d.task_id
    WHERE d.company_id=v_company
  )
  SELECT EXISTS(
    SELECT 1 FROM reach WHERE task_id=p_task_id
  )
  INTO v_cycle;

  IF v_cycle THEN
    RAISE EXCEPTION USING errcode='23514', message='DEPENDENCY_CYCLE_DETECTED';
  END IF;

  INSERT INTO public.ehos_task_dependencies(
    company_id,task_id,depends_on_task_id,created_by
  )
  VALUES(v_company,p_task_id,p_depends_on_task_id,v_user)
  ON CONFLICT(company_id,task_id,depends_on_task_id) DO NOTHING
  RETURNING id INTO v_dependency_id;

  IF v_dependency_id IS NULL THEN
    RETURN pg_catalog.jsonb_build_object(
      'ok',true,
      'created',false,
      'idempotent_replay',true,
      'company_id',v_company,
      'task_id',p_task_id,
      'depends_on_task_id',p_depends_on_task_id
    );
  END IF;

  INSERT INTO public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  )
  VALUES(
    v_company,v_user,'TASK_DEPENDENCY_ADDED','ehos_tasks',p_task_id,
    pg_catalog.jsonb_build_object('depends_on_task_id',p_depends_on_task_id)
  );

  RETURN pg_catalog.jsonb_build_object(
    'ok',true,
    'created',true,
    'idempotent_replay',false,
    'dependency_id',v_dependency_id,
    'company_id',v_company,
    'task_id',p_task_id,
    'depends_on_task_id',p_depends_on_task_id
  );
END;
$function$;

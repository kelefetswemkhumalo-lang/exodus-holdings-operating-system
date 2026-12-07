
CREATE OR REPLACE FUNCTION private.ehos_transition_task_internal(
  p_task_id uuid,
  p_next_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_task public.ehos_tasks%rowtype;
  v_role text;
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

  IF p_task_id IS NULL
     OR p_next_status IS NULL
     OR p_next_status IN ('WAITING FOR FOUNDER','COMPLETED') THEN
    RAISE EXCEPTION USING errcode='42501', message='USE_DEDICATED_FOUNDER_GOVERNANCE_PATH';
  END IF;

  IF p_reason IS NULL
     OR length(btrim(p_reason))<5
     OR length(p_reason)>1000 THEN
    RAISE EXCEPTION USING errcode='22023', message='VALID_TRANSITION_REASON_REQUIRED';
  END IF;

  SELECT *
    INTO v_task
  FROM public.ehos_tasks
  WHERE id=p_task_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION USING errcode='P0002', message='TASK_NOT_FOUND';
  END IF;

  SELECT role_code
    INTO v_role
  FROM public.ehos_memberships
  WHERE company_id=v_task.company_id
    AND user_id=v_user
    AND is_active
    AND role_code IN ('founder','company_admin','operator')
  LIMIT 1;

  IF v_role IS NULL AND NOT private.ehos_is_group_founder() THEN
    RAISE EXCEPTION USING errcode='42501', message='COMPANY_EXECUTION_ROLE_REQUIRED';
  END IF;

  UPDATE public.ehos_tasks
  SET status=p_next_status
  WHERE id=p_task_id;

  INSERT INTO public.ehos_audit_events(
    company_id,actor_user_id,event_type,entity_table,entity_id,payload
  )
  VALUES(
    v_task.company_id,v_user,'TASK_TRANSITION_REQUESTED','ehos_tasks',v_task.id,
    pg_catalog.jsonb_build_object(
      'target_status',p_next_status,
      'reason',btrim(p_reason),
      'mfa_required',coalesce(v_mfa_required,true),
      'aal2_verified',private.ehos_mfa_satisfied()
    )
  );

  RETURN pg_catalog.jsonb_build_object(
    'ok',true,
    'task_id',v_task.id,
    'status',p_next_status
  );
END;
$function$;

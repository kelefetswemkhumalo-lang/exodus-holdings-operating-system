
    ALTER TABLE private.ehos_audit_chain_head
      ENABLE ROW LEVEL SECURITY;

    ALTER TABLE private.ehos_audit_chain_head
      FORCE ROW LEVEL SECURITY;

    CREATE INDEX IF NOT EXISTS ehos_chief_of_staff_plans_accepted_by_idx
      ON public.ehos_chief_of_staff_plans (accepted_by);

    CREATE INDEX IF NOT EXISTS ehos_chief_of_staff_plans_approval_request_id_idx
      ON public.ehos_chief_of_staff_plans (approval_request_id);

    CREATE INDEX IF NOT EXISTS ehos_chief_of_staff_plans_company_parent_run_idx
      ON public.ehos_chief_of_staff_plans (company_id, parent_run_id);

    CREATE INDEX IF NOT EXISTS ehos_chief_of_staff_plans_company_parent_task_idx
      ON public.ehos_chief_of_staff_plans (company_id, parent_task_id);

    CREATE INDEX IF NOT EXISTS ehos_chief_of_staff_plans_synthesis_task_id_idx
      ON public.ehos_chief_of_staff_plans (synthesis_task_id);
  
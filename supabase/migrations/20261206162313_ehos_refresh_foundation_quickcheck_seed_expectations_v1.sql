
    CREATE OR REPLACE FUNCTION private.ehos_quickcheck_internal()
    RETURNS jsonb
    LANGUAGE plpgsql
    SECURITY DEFINER
    SET search_path TO ''
    AS $function$
    DECLARE
      v_table_count integer;
      v_rls_count integer;
      v_force_count integer;
      v_policy_missing integer;
      v_policy_count integer;
      v_company_count integer;
      v_agent_count integer;
      v_founder_count integer;
      v_user_count integer;
      v_global_pause boolean;
      v_integration_pause boolean;
      v_ai_enabled boolean;
      v_rpc_safe boolean;
      v_dml_denied boolean;
      v_workflow_rpc_count integer;
      v_unindexed_fk_count integer;
      v_audit jsonb;
      v_checks jsonb;
      v_expected integer := 33;
      v_entity_seed_ok boolean;
      v_agent_seed_ok boolean;
      v_audit_head_rls boolean;
    BEGIN
      -- Exact schema baseline. Update this value whenever a governed public EHOS
      -- table is intentionally added or retired.
      SELECT count(*) INTO v_table_count
      FROM pg_catalog.pg_class c
      JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public'
        AND c.relkind IN ('r','p')
        AND c.relname LIKE 'ehos\_%' ESCAPE '\';

      SELECT
        count(*) FILTER (WHERE c.relrowsecurity),
        count(*) FILTER (WHERE c.relforcerowsecurity)
      INTO v_rls_count, v_force_count
      FROM pg_catalog.pg_class c
      JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public'
        AND c.relkind IN ('r','p')
        AND c.relname LIKE 'ehos\_%' ESCAPE '\';

      SELECT count(*) INTO v_policy_count
      FROM pg_catalog.pg_policy p
      JOIN pg_catalog.pg_class c ON c.oid = p.polrelid
      JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public' AND c.relname LIKE 'ehos\_%' ESCAPE '\';

      SELECT count(*) INTO v_policy_missing
      FROM pg_catalog.pg_class c
      JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public'
        AND c.relkind IN ('r','p')
        AND c.relname LIKE 'ehos\_%' ESCAPE '\'
        AND NOT EXISTS (
          SELECT 1 FROM pg_catalog.pg_policy p WHERE p.polrelid = c.oid
        );

      SELECT count(*) INTO v_company_count FROM public.ehos_companies;
      SELECT count(*) INTO v_agent_count FROM public.ehos_agents;

      -- Check the five required group entities by stable slug and type. Additional
      -- future entities are allowed and do not invalidate the foundation.
      SELECT NOT EXISTS (
        SELECT 1
        FROM (VALUES
          ('aion','OPERATING_VENTURE'),
          ('aura','OPERATING_VENTURE'),
          ('exodus','GROUP_PARENT'),
          ('future-ventures','TEMPLATE'),
          ('phunga','OPERATING_VENTURE')
        ) AS expected(slug,entity_type)
        LEFT JOIN public.ehos_companies c ON c.slug = expected.slug
        WHERE c.id IS NULL
          OR c.entity_type IS DISTINCT FROM expected.entity_type
          OR NOT c.is_active
          OR c.is_paused
      ) INTO v_entity_seed_ok;

      -- Verify the complete initial specialist/leadership roster by stable role
      -- code and number. Future additional roles remain permitted.
      SELECT NOT EXISTS (
        SELECT 1
        FROM (VALUES
          (1,'operations'),
          (2,'application-admin'),
          (3,'document-integrity'),
          (4,'compliance-red-team'),
          (5,'risk-controls'),
          (6,'finance-records'),
          (7,'customer-support'),
          (8,'collections-admin'),
          (9,'security-qa'),
          (10,'product-process'),
          (11,'regulatory-monitor'),
          (12,'independent-audit'),
          (13,'reporting-intelligence'),
          (14,'knowledge-procedures'),
          (15,'chief-of-staff')
        ) AS expected(agent_number,code)
        LEFT JOIN public.ehos_agents a ON a.agent_number = expected.agent_number
        WHERE a.agent_number IS NULL
          OR a.code IS DISTINCT FROM expected.code
          OR NOT a.is_enabled
          OR a.is_paused
      ) INTO v_agent_seed_ok;

      SELECT coalesce((
        SELECT c.relrowsecurity AND c.relforcerowsecurity
        FROM pg_catalog.pg_class c
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'private'
          AND c.relname = 'ehos_audit_chain_head'
          AND c.relkind IN ('r','p')
      ), false) INTO v_audit_head_rls;

      SELECT count(*) INTO v_founder_count
      FROM public.ehos_memberships m
      JOIN public.ehos_companies c ON c.id = m.company_id
      WHERE c.slug = 'exodus'
        AND m.role_code = 'founder'
        AND m.is_active;

      SELECT count(*) INTO v_user_count FROM auth.users;

      SELECT enabled INTO v_global_pause
      FROM public.ehos_system_controls WHERE key = 'global_pause';

      SELECT enabled INTO v_integration_pause
      FROM public.ehos_system_controls WHERE key = 'integration_pause';

      SELECT enabled INTO v_ai_enabled
      FROM public.ehos_system_controls WHERE key = 'ai_execution_enabled';

      SELECT count(*) INTO v_workflow_rpc_count
      FROM pg_catalog.pg_proc p
      JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public'
        AND NOT p.prosecdef
        AND p.proname = ANY(ARRAY[
          'ehos_create_task',
          'ehos_add_task_dependency',
          'ehos_add_evidence',
          'ehos_verify_evidence',
          'ehos_transition_task',
          'ehos_submit_for_founder',
          'ehos_decide_approval',
          'ehos_resolve_compliance_review',
          'ehos_verify_audit_chain',
          'ehos_run_acceptance_tests'
        ]);

      SELECT count(*) INTO v_unindexed_fk_count
      FROM pg_catalog.pg_constraint c
      WHERE c.contype = 'f'
        AND c.connamespace = 'public'::regnamespace
        AND NOT EXISTS (
          SELECT 1
          FROM pg_catalog.pg_index i
          WHERE i.indrelid = c.conrelid
            AND i.indisvalid
            AND i.indisready
            AND (
              SELECT array_agg(k.attnum ORDER BY k.ord)
              FROM unnest(c.conkey) WITH ORDINALITY AS k(attnum,ord)
            ) = (
              SELECT array_agg(ix.attnum ORDER BY ix.ord)
              FROM unnest(i.indkey::smallint[]) WITH ORDINALITY AS ix(attnum,ord)
              WHERE ix.ord <= cardinality(c.conkey)
            )
        );

      v_rpc_safe :=
        NOT pg_catalog.has_function_privilege(
          'anon',
          'public.ehos_create_task(uuid,text,smallint,text,text)',
          'EXECUTE'
        )
        AND pg_catalog.has_function_privilege(
          'authenticated',
          'public.ehos_create_task(uuid,text,smallint,text,text)',
          'EXECUTE'
        )
        AND NOT pg_catalog.has_function_privilege(
          'anon',
          'public.ehos_decide_approval(uuid,text,text)',
          'EXECUTE'
        )
        AND NOT pg_catalog.has_function_privilege(
          'anon',
          'public.ehos_run_acceptance_tests()',
          'EXECUTE'
        );

      SELECT NOT EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class c
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relkind IN ('r','p')
          AND c.relname LIKE 'ehos\_%' ESCAPE '\'
          AND (
            pg_catalog.has_table_privilege('anon',c.oid,'INSERT')
            OR pg_catalog.has_table_privilege('anon',c.oid,'UPDATE')
            OR pg_catalog.has_table_privilege('anon',c.oid,'DELETE')
            OR pg_catalog.has_table_privilege('anon',c.oid,'TRUNCATE')
            OR pg_catalog.has_table_privilege('authenticated',c.oid,'INSERT')
            OR pg_catalog.has_table_privilege('authenticated',c.oid,'UPDATE')
            OR pg_catalog.has_table_privilege('authenticated',c.oid,'DELETE')
            OR pg_catalog.has_table_privilege('authenticated',c.oid,'TRUNCATE')
          )
      ) INTO v_dml_denied;

      v_audit := private.ehos_verify_audit_chain_internal();

      v_checks := pg_catalog.jsonb_build_object(
        'database','PASS',
        'schema',CASE WHEN v_table_count = v_expected THEN 'PASS' ELSE 'FAIL' END,
        'rls',CASE WHEN v_rls_count = v_table_count AND v_table_count = v_expected THEN 'PASS' ELSE 'FAIL' END,
        'force_rls',CASE WHEN v_force_count = v_table_count THEN 'PASS' ELSE 'FAIL' END,
        'audit_head_rls',CASE WHEN v_audit_head_rls THEN 'PASS' ELSE 'FAIL' END,
        'policy_coverage',CASE WHEN v_policy_missing = 0 THEN 'PASS' ELSE 'FAIL' END,
        'entity_seed',CASE WHEN v_entity_seed_ok THEN 'PASS' ELSE 'FAIL' END,
        'agent_seed',CASE WHEN v_agent_seed_ok THEN 'PASS' ELSE 'FAIL' END,
        'workflow_rpc_catalogue',CASE WHEN v_workflow_rpc_count = 10 THEN 'PASS' ELSE 'FAIL' END,
        'foreign_key_indexes',CASE WHEN v_unindexed_fk_count = 0 THEN 'PASS' ELSE 'FAIL' END,
        'rpc_boundary',CASE WHEN v_rpc_safe THEN 'PASS' ELSE 'FAIL' END,
        'direct_dml_boundary',CASE WHEN v_dml_denied THEN 'PASS' ELSE 'FAIL' END,
        'audit_chain',CASE WHEN coalesce((v_audit->>'valid')::boolean,false) THEN 'PASS' ELSE 'FAIL' END,
        'founder_bootstrap',CASE WHEN v_founder_count > 0 THEN 'READY' ELSE 'NOT_CONFIGURED' END,
        'auth_users',v_user_count,
        'global_pause',coalesce(v_global_pause,true),
        'integration_pause',coalesce(v_integration_pause,true),
        'ai_execution_enabled',coalesce(v_ai_enabled,false),
        'execution_gate',CASE
          WHEN coalesce(v_global_pause,true) THEN 'GLOBAL_PAUSE_ACTIVE'
          WHEN coalesce(v_integration_pause,true) THEN 'INTEGRATION_PAUSE_ACTIVE'
          WHEN NOT coalesce(v_ai_enabled,false) THEN 'AI_EXECUTION_DISABLED'
          ELSE 'REQUIRES_AUTH_AND_AAL2'
        END
      );

      RETURN pg_catalog.jsonb_build_object(
        'ok',(
          v_table_count = v_expected
          AND v_rls_count = v_table_count
          AND v_force_count = v_table_count
          AND v_audit_head_rls
          AND v_policy_missing = 0
          AND v_entity_seed_ok
          AND v_agent_seed_ok
          AND v_workflow_rpc_count = 10
          AND v_unindexed_fk_count = 0
          AND v_rpc_safe
          AND v_dml_denied
          AND coalesce((v_audit->>'valid')::boolean,false)
        ),
        'component','postgres',
        'checked_at_utc',pg_catalog.to_char(
          pg_catalog.clock_timestamp() AT TIME ZONE 'UTC',
          'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
        ),
        'public_ehos_tables',v_table_count,
        'rls_enabled_tables',v_rls_count,
        'force_rls_tables',v_force_count,
        'rls_policies',v_policy_count,
        'tables_without_policies',v_policy_missing,
        'workflow_rpc_count',v_workflow_rpc_count,
        'unindexed_foreign_keys',v_unindexed_fk_count,
        'companies_seeded',v_company_count,
        'agents_seeded',v_agent_count,
        'founder_memberships',v_founder_count,
        'private_audit_head_rls',v_audit_head_rls,
        'audit_chain',v_audit,
        'checks',v_checks
      );
    END;
    $function$;
  
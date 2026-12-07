# Production migration ledger SHA-256 manifest

**Snapshot date:** 7 December 2026.
**Source:** `supabase_migrations.schema_migrations.statements[1]` in the live EHOS Supabase project.
**Digest:** SHA-256 over the UTF-8 bytes of each recorded SQL payload, using `extensions.digest(convert_to(statements[1], 'UTF8'), 'sha256')`.
**Scope:** the 58 migrations applied in production at the snapshot. The proposed specialist-RPC revocation migration is intentionally excluded.
**Purpose:** offline source-integrity verification. The static verifier recalculates each applied migration's SHA-256 digest and fails on missing, renamed, reordered, or modified migration payloads.
**Naming note:** migration version identifiers are unique. One descriptive migration name is reused under two different versions; the full versioned filename is the identity.

| # | Version | Migration | Characters | UTF-8 bytes | SHA-256 |
|---:|---|---|---:|---:|---|
| 1 | 20261205122111 | `ehos_quickcheck_foundation` | 921 | 921 | `0dbafd58a85971392e77b0a8748ce979d729d581ad18f0a8da784a6fda6f1cf2` |
| 2 | 20261205122453 | `ehos_foundation_v1_fail_closed` | 18,848 | 18,848 | `eb5efe0a7eb871328e694931fbd2d09abdd88d1bb5794e2a7a525d4a6e356411` |
| 3 | 20261205122609 | `ehos_security_hardening_v1` | 13,259 | 13,259 | `3360c49c60cdabb966489acb5d1702b369f74fe22184986d5be6ad02dd774083` |
| 4 | 20261205122721 | `ehos_diagnostic_assurance_v1` | 4,548 | 4,548 | `917f45c7f0451ac189f7d0625dffe948c7c2da846a0bc22463c61c88f664b127` |
| 5 | 20261205123455 | `ehos_workforce_governance_v1` | 53,081 | 53,081 | `62b1fab1fc2c2b50e7205bb4e3243dd7e58f08a908f7d6db3a949291b44b04d8` |
| 6 | 20261205123538 | `ehos_foreign_key_index_hardening_v1` | 2,469 | 2,469 | `e26be820b58fd823dd0b7c26e22d7188865bb0fcf8e3c615b1c61dc5d8aef87c` |
| 7 | 20261205123703 | `ehos_workflow_safety_corrections_v1` | 12,740 | 12,740 | `128d537888fafda0b4560867edb21d669d6075826758a1b5043c7cf50467379b` |
| 8 | 20261205124006 | `ehos_approval_state_mapping_fix_v1` | 2,950 | 2,950 | `5d076dba647e4a7967e69c56b5c8022987aa7c2d3388be36bdacd20ed3313e78` |
| 9 | 20261205124240 | `ehos_reusable_acceptance_and_quickcheck_v1` | 17,306 | 17,306 | `287c1f1dd338b0c9bed9af5f5504e31a09e3a776ea0210ed1810c058b6f7542c` |
| 10 | 20261205124500 | `ehos_task_invariant_hardening_v1` | 5,237 | 5,237 | `95d5c7f1fdebbd27b3753bc89cd26b0b394fdaff70ae116d1ce467f6e8ca52e1` |
| 11 | 20261205124546 | `ehos_rls_privilege_assurance_v1` | 7,723 | 7,723 | `7ec9738f9f5ddd6394936f6d327bd1e45c4b7de42b00857d030feca8b997ca3e` |
| 12 | 20261205133936 | `ehos_web_one_time_publication_gate` | 185 | 185 | `dfb6854623337312e71cdee46badf5710d794c7dae4e6550c62589553810b400` |
| 13 | 20261205134141 | `ehos_web_publication_permission_cleanup` | 196 | 196 | `270d802c1fcded2a9feced0ed7f625e989436ee64975d3fe1747a8dbc0212a43` |
| 14 | 20261205144036 | `ehos_private_helper_anon_execute_restriction_v1` | 1,006 | 1,006 | `738d9133a4518ef090bdc51317ded3266634eaa7c3b30aaa80187f5798250811` |
| 15 | 20261205195332 | `ehos_default_privilege_hardening_v1` | 630 | 630 | `03c845b3f0f880e81e7f67aa90862c17ec1339b9a425e24da57a844c481aa9c1` |
| 16 | 20261205195656 | `ehos_tenant_probe_single_flight_lock_v1` | 2,872 | 2,872 | `95aaeea14fa5fb67434c00b84d016a7864fe634a107e37b6f2d46225d93489e8` |
| 17 | 20261205204732 | `ehos_tenant_probe_service_role_minimum_grants_v1` | 676 | 676 | `e30d782fee84fb1cc86e457b9688567ed287eb2b506e0ae428a6962c2fac7314` |
| 18 | 20261206070335 | `ehos_retire_tenant_probe_revoke_service_role_grants_v1` | 624 | 624 | `525e5cb3b5e0bcee5a659d8aad629d84e6821cf55992c27f3320653623816ef5` |
| 19 | 20261206084030 | `ehos_idempotent_founder_review_submission_v1` | 15,404 | 15,404 | `aa79928c813fdd5aa2ea75aca9ee0cd7ff2d580033770f0bff4c23131d290ae0` |
| 20 | 20261206085245 | `ehos_idempotent_task_dependency_audit_v1` | 13,736 | 13,736 | `47a04b9fb7e39c6ac70546895736aef768a0cdf18c4236a46140ade55cdeab8b` |
| 21 | 20261206092524 | `ehos_add_minimal_public_health_status_v1` | 592 | 592 | `4309710d0898e2d21177e778250143bedfaf1560837a95080c1400f6c2362490` |
| 22 | 20261206092630 | `ehos_restrict_anonymous_diagnostic_execution_v1` | 137 | 137 | `22c20b583073b8f1a7e9cda84d54f9ab37cfd2f07d231b6cdf8f71633b2052a6` |
| 23 | 20261206092754 | `ehos_isolate_public_health_definer_helper_v1` | 960 | 960 | `6b514b997d5c6a7366866abff3a8923f6b0c9114820ec02faccb56b4b4481955` |
| 24 | 20261206093327 | `ehos_revoke_authenticated_detailed_diagnostics_v1` | 155 | 155 | `fbbf5137ffdbd6f089b12be351ac7ecfcc90f956ddc28780852ffcd675c93be8` |
| 25 | 20261206093745 | `ehos_gate_audit_verification_to_founder_aal2_v1` | 1,150 | 1,150 | `c64c248ec2f433c6454953b24f4837a159d677bb8a397e4ab28061682061d75b` |
| 26 | 20261206130915 | `ehos_zero_cost_manual_execution_lane_v1` | 29,627 | 29,627 | `e2342da5f51d325c6a73b0c5c1eb2d6ea9d2e3d2388e9cbf3e622083829552ce` |
| 27 | 20261206131037 | `ehos_manual_execution_acceptance_suite_v1` | 16,186 | 16,186 | `ad21b4e1cdcf4736dd60f1b31322643fb9321d9e968b3ff08de79871b5ec19ee` |
| 28 | 20261206131205 | `ehos_manual_run_claim_existing_in_progress_tasks_v1` | 7,346 | 7,346 | `ecd5b96d34d295be251e901093433dd96d89aed10efe4fe4533817c1b46704c4` |
| 29 | 20261206131356 | `ehos_founder_controlled_company_access_management_v1` | 5,668 | 5,668 | `51d9295dd4a9e7c07a1eb41e63073f7278eaaefcdf7d4128ce9676ec58b75d9a` |
| 30 | 20261206131636 | `ehos_harden_manual_lane_intake_and_membership_validation_v1` | 7,949 | 7,949 | `7aa4ba94ade10cec5e3c15c861692386e41550384bf4322995f8de5509d63176` |
| 31 | 20261206132701 | `ehos_harden_manual_execution_retries_and_membership_v1` | 26,834 | 26,834 | `9abcc71cc16114b7c15e49576fcdcaac415892de4e1bf9e7c2a1bb3cc8900f07` |
| 32 | 20261206132821 | `ehos_manual_execution_idempotency_acceptance_v1` | 18,107 | 18,107 | `1d025d40ab9d948829d606720eb29f3fa41c805da4cfc2f2f9ceb6dd2c2222c3` |
| 33 | 20261206133427 | `ehos_founder_aal2_manual_lane_activation_and_kill_switch_v1` | 8,398 | 8,398 | `4e8651fdcfcb72c4ed3d442dc85c7daf1ec38762026f9649b8b5e7d88183729d` |
| 34 | 20261206133544 | `ehos_manual_lane_activation_acceptance_v1` | 19,327 | 19,327 | `a364ad3aeb4fdb569dcfc707486c7c43334d175a5b81ae2e8d2a7a9fb25a6bd1` |
| 35 | 20261206133905 | `ehos_index_manual_run_claimed_by_user_id_v1` | 151 | 151 | `a93d49563bc3de385837c4c64252a6706bf57912d3e1c0e87741035f3aeed37e` |
| 36 | 20261206134627 | `ehos_require_independent_operator_for_manual_lane_v1` | 8,809 | 8,809 | `bc4391ac1c91f3eaf89070b1f37a273d3842dea49f935b0a45e550599619e8ac` |
| 37 | 20261206134658 | `ehos_acceptance_independent_operator_and_auto_pause_v1` | 21,060 | 21,060 | `208a0201e6ec71e05885a20343e8e4335dab18036cd8fc03b79538c887f4a5b4` |
| 38 | 20261206134831 | `ehos_require_independent_operator_for_manual_lane_v1` | 8,705 | 8,705 | `c0287187f5ff419e05116c5a3ca790c97c562636c52b919ece5057a4c437b597` |
| 39 | 20261206135044 | `ehos_correct_last_operator_auto_pause_acceptance_v1` | 21,893 | 21,893 | `4235f7406f4b26dc4390353bc2e52f218f7647a02eb7065e6bf6393c00072047` |
| 40 | 20261206135556 | `ehos_enforce_manual_lane_safety_on_every_write_v1` | 27,052 | 27,052 | `cfd0df277b49efe31796422909ec6aa3b985f99d84a9e9c5d0cd6406c119e6ba` |
| 41 | 20261206135654 | `ehos_acceptance_manual_lane_continuous_safety_guards_v1` | 24,764 | 24,764 | `2847a7777a604794c751b87a94dc675f6da4c2550bae59b909478368413a5792` |
| 42 | 20261206143949 | `ehos_founder_hierarchy_aura_chief_of_staff_and_venture_workforces_v1` | 18,128 | 18,128 | `ae187127034534484e208536fbc887714018ccac512701ccae4cd5220896a97f` |
| 43 | 20261206144050 | `ehos_assign_group_chief_of_staff_to_operating_ventures_v1` | 811 | 811 | `13c8ba63c60fd7b518a7fe781d9c4552ca08a7da7cf022e111fefa06112e2d1d` |
| 44 | 20261206144402 | `ehos_founder_only_manual_lane_activation_and_acceptance_v1` | 30,088 | 30,088 | `1ddf31bfa701d74f6919095ab08b495d6950cd80467662093cebe6036ff4880b` |
| 45 | 20261206144626 | `ehos_founder_review_of_manual_specialist_outputs_v1` | 9,798 | 9,798 | `71c17cd1a68b7ad1bd9b77e4cc91e68cce0e60e48267c145453ad00f9da427e4` |
| 46 | 20261206144854 | `ehos_assign_group_shared_specialists_to_exodus_parent_v1` | 776 | 776 | `f1ae1ffd97e008cee3645d07928d7a20b53657183a6ec6044478a6ddd7bdf959` |
| 47 | 20261206145042 | `ehos_acceptance_founder_only_chief_of_staff_execution_and_review_v1` | 30,111 | 30,111 | `70e1669d013b4aa197e5b438304304839ff014e959f87f88da48af89bc4b832d` |
| 48 | 20261206145119 | `ehos_return_founder_review_evidence_and_artifact_references_v1` | 7,979 | 7,979 | `6668b7f12155f95b61468fd6116b8ebf59733c9edd0806eb50e89a8e77683e35` |
| 49 | 20261206153619 | `ehos_chief_of_staff_plan_delegation_and_synthesis_v1` | 20,692 | 20,692 | `b71a2a866d04a25ae523de894792ec63eb657a1b7fadb6fe1a8bab090129fdfc` |
| 50 | 20261206153901 | `ehos_guard_chief_of_staff_release_with_all_manual_lane_switches_v1` | 4,129 | 4,129 | `d5ba52c1cdfddab71dd2717b714c884c97f927df521e9e1dc91b624c8596b22f` |
| 51 | 20261206153959 | `ehos_acceptance_chief_of_staff_plan_dependency_release_v1` | 36,923 | 36,923 | `3435558ae97f747cab1df7baf4bc6bc3cd80528cc1c525b09e049d22c5d430fb` |
| 52 | 20261206154032 | `ehos_fix_chief_of_staff_plan_replay_jsonb_count_v1` | 14,387 | 14,387 | `4ac7a18e5b2c9eac61bc1add17c82523d49a6df84f7d082ef4636dafbf725a55` |
| 53 | 20261206154227 | `ehos_consistent_chief_of_staff_plan_replay_assurance_marker_v1` | 14,437 | 14,437 | `9cdfdb16d81fcdafc1cf9e56d824b3e8d553d9e439957bbd54d353594b255437` |
| 54 | 20261206162236 | `ehos_harden_audit_chain_head_rls_and_index_plan_foreign_keys_v1` | 888 | 888 | `03eb136439baed38f928ca77d9bc73553d5cd5c278dd9f0d76913102c799914d` |
| 55 | 20261206162313 | `ehos_refresh_foundation_quickcheck_seed_expectations_v1` | 11,117 | 11,117 | `c098de3f1b1fe86842a83e31238df2b0195a7dbdcc7aaf243c08da9c7a2c3668` |
| 56 | 20261206174805 | `ehos_require_aal2_for_task_transitions_v1` | 2,338 | 2,338 | `2b23caa821b4c53f8844e330485095fd5b4ce3679469e879ea8316c51c0f461e` |
| 57 | 20261206175610 | `ehos_require_reason_for_task_transitions_v1` | 2,362 | 2,362 | `c696f53ee64352583ee5df7927bf1a1df475ef35b82769f1f36498815f26bc76` |
| 58 | 20261206180707 | `ehos_protect_specialist_operating_standard_v1` | 51,619 | 51,625 | `9c8edbf7609e10036504a7ca7ad3fa61dd4eddec4e7477f3313508ee4c20428f` |

**Ledger totals:** 58 applied migrations; 685,864 SQL characters; 685,870 UTF-8 bytes.

**Integrity boundary:** this manifest records the live ledger payloads as observed on the snapshot date. Applied migration payloads are immutable; future schema changes require a new versioned migration. This offline source check does not replace replaying the archive against a clean, isolated PostgreSQL 17 database.
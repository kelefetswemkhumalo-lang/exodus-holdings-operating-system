# Production-ledger source recovery — 6 December 2026

Five migration files were absent from the Git archive but already present in the live Supabase migration ledger. Their SQL contents below were recovered from `supabase_migrations.schema_migrations.statements[1]` using read-only database access.

These are archival source-control restorations, not new migrations. **Do not replay these statements against the already-migrated production database.** They were not executed as part of this recovery.

| Version | Migration | UTF-8 characters | SHA-256 |
|---|---|---:|---|
| 20261206162236 | `ehos_harden_audit_chain_head_rls_and_index_plan_foreign_keys_v1` | 888 | `03eb136439baed38f928ca77d9bc73553d5cd5c278dd9f0d76913102c799914d` |
| 20261206162313 | `ehos_refresh_foundation_quickcheck_seed_expectations_v1` | 11,117 | `c098de3f1b1fe86842a83e31238df2b0195a7dbdcc7aaf243c08da9c7a2c3668` |
| 20261206174805 | `ehos_require_aal2_for_task_transitions_v1` | 2,338 | `2b23caa821b4c53f8844e330485095fd5b4ce3679469e879ea8316c51c0f461e` |
| 20261206175610 | `ehos_require_reason_for_task_transitions_v1` | 2,362 | `c696f53ee64352583ee5df7927bf1a1df475ef35b82769f1f36498815f26bc76` |
| 20261206180707 | `ehos_protect_specialist_operating_standard_v1` | 51,619 | `9c8edbf7609e10036504a7ca7ad3fa61dd4eddec4e7477f3313508ee4c20428f` |

The static verifier and deployed-state register now expect 58 versioned SQL files totalling 685,864 UTF-8 characters. A clean disposable-database replay remains an independent release gate.

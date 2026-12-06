export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.1"
  }
  public: {
    Tables: {
      ehos_agent_artifacts: {
        Row: {
          agent_run_id: string
          artifact_type: string
          company_id: string
          content: NonNullable<Json>
          content_sha256: string | null
          created_at: string
          id: string
          task_id: string
        }
        ComputedFields: never
        Insert: {
          agent_run_id: string
          artifact_type: string
          company_id: string
          content: NonNullable<Json>
          content_sha256?: string | null
          created_at?: string
          id?: string
          task_id: string
        }
        Update: {
          agent_run_id?: string
          artifact_type?: string
          company_id?: string
          content?: NonNullable<Json>
          content_sha256?: string | null
          created_at?: string
          id?: string
          task_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_agent_artifacts_company_id_agent_run_id_fkey"
            columns: ["company_id", "agent_run_id"]
            isOneToOne: false
            referencedRelation: "ehos_agent_runs"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_agent_artifacts_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_agent_runs: {
        Row: {
          agent_number: number
          claimed_by_user_id: string | null
          company_id: string
          completion_tokens: number
          created_at: string
          declared_cost_zar: number
          ended_at: string | null
          error_code: string | null
          error_message: string | null
          execution_mode: string
          heartbeat_at: string | null
          id: string
          idempotency_key: string | null
          last_checkpoint: NonNullable<Json>
          latency_ms: number | null
          lease_expires_at: string | null
          metering_status: string
          model_name: string
          prompt_tokens: number
          provider: string
          result_sha256: string | null
          result_summary: string | null
          run_role: string
          started_at: string | null
          status: string
          task_id: string
          verification_status: string
          zero_cost_attested: boolean
        }
        ComputedFields: never
        Insert: {
          agent_number: number
          claimed_by_user_id?: string | null
          company_id: string
          completion_tokens?: number
          created_at?: string
          declared_cost_zar?: number
          ended_at?: string | null
          error_code?: string | null
          error_message?: string | null
          execution_mode?: string
          heartbeat_at?: string | null
          id?: string
          idempotency_key?: string | null
          last_checkpoint?: NonNullable<Json>
          latency_ms?: number | null
          lease_expires_at?: string | null
          metering_status?: string
          model_name: string
          prompt_tokens?: number
          provider: string
          result_sha256?: string | null
          result_summary?: string | null
          run_role?: string
          started_at?: string | null
          status?: string
          task_id: string
          verification_status?: string
          zero_cost_attested?: boolean
        }
        Update: {
          agent_number?: number
          claimed_by_user_id?: string | null
          company_id?: string
          completion_tokens?: number
          created_at?: string
          declared_cost_zar?: number
          ended_at?: string | null
          error_code?: string | null
          error_message?: string | null
          execution_mode?: string
          heartbeat_at?: string | null
          id?: string
          idempotency_key?: string | null
          last_checkpoint?: NonNullable<Json>
          latency_ms?: number | null
          lease_expires_at?: string | null
          metering_status?: string
          model_name?: string
          prompt_tokens?: number
          provider?: string
          result_sha256?: string | null
          result_summary?: string | null
          run_role?: string
          started_at?: string | null
          status?: string
          task_id?: string
          verification_status?: string
          zero_cost_attested?: boolean
        }
        Relationships: [
          {
            foreignKeyName: "ehos_agent_runs_agent_number_fkey"
            columns: ["agent_number"]
            isOneToOne: false
            referencedRelation: "ehos_agents"
            referencedColumns: ["agent_number"]
          },
          {
            foreignKeyName: "ehos_agent_runs_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_agents: {
        Row: {
          agent_number: number
          code: string
          is_enabled: boolean
          is_paused: boolean
          name: string
          purpose: string
        }
        ComputedFields: never
        Insert: {
          agent_number: number
          code: string
          is_enabled?: boolean
          is_paused?: boolean
          name: string
          purpose: string
        }
        Update: {
          agent_number?: number
          code?: string
          is_enabled?: boolean
          is_paused?: boolean
          name?: string
          purpose?: string
        }
        Relationships: []
      }
      ehos_approval_decisions: {
        Row: {
          approval_request_id: string
          company_id: string
          created_at: string
          decided_by_user_id: string
          decision: string
          id: string
          rationale: string
        }
        ComputedFields: never
        Insert: {
          approval_request_id: string
          company_id: string
          created_at?: string
          decided_by_user_id: string
          decision: string
          id?: string
          rationale: string
        }
        Update: {
          approval_request_id?: string
          company_id?: string
          created_at?: string
          decided_by_user_id?: string
          decision?: string
          id?: string
          rationale?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_approval_decisions_company_id_approval_request_id_fkey"
            columns: ["company_id", "approval_request_id"]
            isOneToOne: true
            referencedRelation: "ehos_approval_requests"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_approval_requests: {
        Row: {
          company_id: string
          created_at: string
          decided_at: string | null
          decided_by_user_id: string | null
          id: string
          proposal_summary: string
          proposed_by_agent_number: number | null
          proposed_by_user_id: string | null
          review_mode: string
          source_agent_run_id: string | null
          status: string
          task_id: string
          unresolved_risks: string | null
          why_required: string
        }
        ComputedFields: never
        Insert: {
          company_id: string
          created_at?: string
          decided_at?: string | null
          decided_by_user_id?: string | null
          id?: string
          proposal_summary: string
          proposed_by_agent_number?: number | null
          proposed_by_user_id?: string | null
          review_mode?: string
          source_agent_run_id?: string | null
          status?: string
          task_id: string
          unresolved_risks?: string | null
          why_required: string
        }
        Update: {
          company_id?: string
          created_at?: string
          decided_at?: string | null
          decided_by_user_id?: string | null
          id?: string
          proposal_summary?: string
          proposed_by_agent_number?: number | null
          proposed_by_user_id?: string | null
          review_mode?: string
          source_agent_run_id?: string | null
          status?: string
          task_id?: string
          unresolved_risks?: string | null
          why_required?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_approval_requests_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_approval_requests_proposed_by_agent_number_fkey"
            columns: ["proposed_by_agent_number"]
            isOneToOne: false
            referencedRelation: "ehos_agents"
            referencedColumns: ["agent_number"]
          },
          {
            foreignKeyName: "ehos_approval_requests_source_agent_run_id_fkey"
            columns: ["source_agent_run_id"]
            isOneToOne: false
            referencedRelation: "ehos_agent_runs"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_audit_events: {
        Row: {
          actor_user_id: string | null
          chain_seq: number | null
          company_id: string | null
          created_at: string
          entity_id: string | null
          entity_table: string | null
          event_type: string
          id: number
          payload: NonNullable<Json>
          prev_hash: string | null
          record_hash: string | null
        }
        ComputedFields: never
        Insert: {
          actor_user_id?: string | null
          chain_seq?: number | null
          company_id?: string | null
          created_at?: string
          entity_id?: string | null
          entity_table?: string | null
          event_type: string
          id?: never
          payload?: NonNullable<Json>
          prev_hash?: string | null
          record_hash?: string | null
        }
        Update: {
          actor_user_id?: string | null
          chain_seq?: number | null
          company_id?: string | null
          created_at?: string
          entity_id?: string | null
          entity_table?: string | null
          event_type?: string
          id?: never
          payload?: NonNullable<Json>
          prev_hash?: string | null
          record_hash?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ehos_audit_events_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_chief_of_staff_plans: {
        Row: {
          acceptance_rationale: string
          accepted_at: string
          accepted_by: string
          approval_request_id: string
          child_task_map: NonNullable<Json>
          company_id: string
          created_at: string
          id: string
          parent_run_id: string
          parent_task_id: string
          plan_json: NonNullable<Json>
          plan_version: string
          synthesis_task_id: string
        }
        ComputedFields: never
        Insert: {
          acceptance_rationale: string
          accepted_at?: string
          accepted_by: string
          approval_request_id: string
          child_task_map: NonNullable<Json>
          company_id: string
          created_at?: string
          id?: string
          parent_run_id: string
          parent_task_id: string
          plan_json: NonNullable<Json>
          plan_version?: string
          synthesis_task_id: string
        }
        Update: {
          acceptance_rationale?: string
          accepted_at?: string
          accepted_by?: string
          approval_request_id?: string
          child_task_map?: NonNullable<Json>
          company_id?: string
          created_at?: string
          id?: string
          parent_run_id?: string
          parent_task_id?: string
          plan_json?: NonNullable<Json>
          plan_version?: string
          synthesis_task_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_chief_of_staff_plans_approval_request_id_fkey"
            columns: ["approval_request_id"]
            isOneToOne: false
            referencedRelation: "ehos_approval_requests"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "ehos_chief_of_staff_plans_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "ehos_chief_of_staff_plans_parent_run_fk"
            columns: ["company_id", "parent_run_id"]
            isOneToOne: false
            referencedRelation: "ehos_agent_runs"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_chief_of_staff_plans_parent_task_fk"
            columns: ["company_id", "parent_task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_chief_of_staff_plans_synthesis_task_id_fkey"
            columns: ["synthesis_task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_companies: {
        Row: {
          created_at: string
          entity_type: string
          id: string
          is_active: boolean
          is_paused: boolean
          name: string
          slug: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          entity_type: string
          id?: string
          is_active?: boolean
          is_paused?: boolean
          name: string
          slug: string
        }
        Update: {
          created_at?: string
          entity_type?: string
          id?: string
          is_active?: boolean
          is_paused?: boolean
          name?: string
          slug?: string
        }
        Relationships: []
      }
      ehos_company_agent_assignments: {
        Row: {
          agent_number: number
          assignment_scope: string
          company_id: string
          created_at: string
          is_enabled: boolean
        }
        ComputedFields: never
        Insert: {
          agent_number: number
          assignment_scope: string
          company_id: string
          created_at?: string
          is_enabled?: boolean
        }
        Update: {
          agent_number?: number
          assignment_scope?: string
          company_id?: string
          created_at?: string
          is_enabled?: boolean
        }
        Relationships: [
          {
            foreignKeyName: "ehos_company_agent_assignments_agent_number_fkey"
            columns: ["agent_number"]
            isOneToOne: false
            referencedRelation: "ehos_agents"
            referencedColumns: ["agent_number"]
          },
          {
            foreignKeyName: "ehos_company_agent_assignments_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_compliance_reviews: {
        Row: {
          classification: string
          company_id: string
          created_at: string
          id: string
          recommendation: string
          resolution_status: string
          resolved_at: string | null
          resolved_by: string | null
          reviewer_agent_number: number | null
          severity: string
          source_citation: string | null
          source_date: string | null
          task_id: string
          unresolved_questions: string | null
        }
        ComputedFields: never
        Insert: {
          classification: string
          company_id: string
          created_at?: string
          id?: string
          recommendation: string
          resolution_status?: string
          resolved_at?: string | null
          resolved_by?: string | null
          reviewer_agent_number?: number | null
          severity: string
          source_citation?: string | null
          source_date?: string | null
          task_id: string
          unresolved_questions?: string | null
        }
        Update: {
          classification?: string
          company_id?: string
          created_at?: string
          id?: string
          recommendation?: string
          resolution_status?: string
          resolved_at?: string | null
          resolved_by?: string | null
          reviewer_agent_number?: number | null
          severity?: string
          source_citation?: string | null
          source_date?: string | null
          task_id?: string
          unresolved_questions?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ehos_compliance_reviews_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_compliance_reviews_reviewer_agent_number_fkey"
            columns: ["reviewer_agent_number"]
            isOneToOne: false
            referencedRelation: "ehos_agents"
            referencedColumns: ["agent_number"]
          },
        ]
      }
      ehos_control_tests: {
        Row: {
          company_id: string
          control_code: string
          evidence_reference: string | null
          id: string
          notes: string | null
          result: string
          tested_at: string
          tester_user_id: string | null
        }
        ComputedFields: never
        Insert: {
          company_id: string
          control_code: string
          evidence_reference?: string | null
          id?: string
          notes?: string | null
          result: string
          tested_at?: string
          tester_user_id?: string | null
        }
        Update: {
          company_id?: string
          control_code?: string
          evidence_reference?: string | null
          id?: string
          notes?: string | null
          result?: string
          tested_at?: string
          tester_user_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ehos_control_tests_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_documents: {
        Row: {
          approval_status: string
          approved_at: string | null
          approved_by: string | null
          company_id: string
          content_uri: string | null
          created_at: string
          created_by: string | null
          document_type: string
          id: string
          sha256_hex: string | null
          title: string
          version_label: string
        }
        ComputedFields: never
        Insert: {
          approval_status?: string
          approved_at?: string | null
          approved_by?: string | null
          company_id: string
          content_uri?: string | null
          created_at?: string
          created_by?: string | null
          document_type: string
          id?: string
          sha256_hex?: string | null
          title: string
          version_label: string
        }
        Update: {
          approval_status?: string
          approved_at?: string | null
          approved_by?: string | null
          company_id?: string
          content_uri?: string | null
          created_at?: string
          created_by?: string | null
          document_type?: string
          id?: string
          sha256_hex?: string | null
          title?: string
          version_label?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_documents_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_evidence_items: {
        Row: {
          company_id: string
          created_at: string
          description: string
          evidence_type: string
          id: string
          rejection_reason: string | null
          sha256_hex: string | null
          source_uri: string | null
          submitted_by: string
          task_id: string
          verification_status: string
          verified_at: string | null
          verified_by: string | null
        }
        ComputedFields: never
        Insert: {
          company_id: string
          created_at?: string
          description: string
          evidence_type: string
          id?: string
          rejection_reason?: string | null
          sha256_hex?: string | null
          source_uri?: string | null
          submitted_by: string
          task_id: string
          verification_status?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Update: {
          company_id?: string
          created_at?: string
          description?: string
          evidence_type?: string
          id?: string
          rejection_reason?: string | null
          sha256_hex?: string | null
          source_uri?: string | null
          submitted_by?: string
          task_id?: string
          verification_status?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ehos_evidence_items_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_exceptions: {
        Row: {
          category: string
          company_id: string
          created_at: string
          description: string
          detected_by: string
          id: string
          resolved_at: string | null
          resolved_by: string | null
          severity: string
          status: string
          task_id: string | null
        }
        ComputedFields: never
        Insert: {
          category: string
          company_id: string
          created_at?: string
          description: string
          detected_by: string
          id?: string
          resolved_at?: string | null
          resolved_by?: string | null
          severity: string
          status?: string
          task_id?: string | null
        }
        Update: {
          category?: string
          company_id?: string
          created_at?: string
          description?: string
          detected_by?: string
          id?: string
          resolved_at?: string | null
          resolved_by?: string | null
          severity?: string
          status?: string
          task_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ehos_exceptions_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "ehos_exceptions_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_feature_flags: {
        Row: {
          description: string
          enabled: boolean
          key: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          description: string
          enabled?: boolean
          key: string
          updated_at?: string
        }
        Update: {
          description?: string
          enabled?: boolean
          key?: string
          updated_at?: string
        }
        Relationships: []
      }
      ehos_finance_records: {
        Row: {
          amount: number
          company_id: string
          currency: string
          description: string | null
          external_reference: string
          id: string
          imported_at: string
          record_date: string
          source_hash: string | null
          source_system: string
          transaction_type: string
        }
        ComputedFields: never
        Insert: {
          amount: number
          company_id: string
          currency?: string
          description?: string | null
          external_reference: string
          id?: string
          imported_at?: string
          record_date: string
          source_hash?: string | null
          source_system: string
          transaction_type: string
        }
        Update: {
          amount?: number
          company_id?: string
          currency?: string
          description?: string | null
          external_reference?: string
          id?: string
          imported_at?: string
          record_date?: string
          source_hash?: string | null
          source_system?: string
          transaction_type?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_finance_records_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_knowledge_articles: {
        Row: {
          company_id: string
          created_at: string
          document_id: string
          id: string
          is_current: boolean
          title: string
        }
        ComputedFields: never
        Insert: {
          company_id: string
          created_at?: string
          document_id: string
          id?: string
          is_current?: boolean
          title: string
        }
        Update: {
          company_id?: string
          created_at?: string
          document_id?: string
          id?: string
          is_current?: boolean
          title?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_knowledge_articles_company_id_document_id_fkey"
            columns: ["company_id", "document_id"]
            isOneToOne: false
            referencedRelation: "ehos_documents"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_knowledge_versions: {
        Row: {
          approved_by: string | null
          article_id: string
          company_id: string
          content_sha256: string
          created_at: string
          id: string
          version_label: string
        }
        ComputedFields: never
        Insert: {
          approved_by?: string | null
          article_id: string
          company_id: string
          content_sha256: string
          created_at?: string
          id?: string
          version_label: string
        }
        Update: {
          approved_by?: string | null
          article_id?: string
          company_id?: string
          content_sha256?: string
          created_at?: string
          id?: string
          version_label?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_knowledge_versions_company_id_article_id_fkey"
            columns: ["company_id", "article_id"]
            isOneToOne: false
            referencedRelation: "ehos_knowledge_articles"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_memberships: {
        Row: {
          company_id: string
          created_at: string
          id: string
          is_active: boolean
          role_code: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          company_id: string
          created_at?: string
          id?: string
          is_active?: boolean
          role_code: string
          user_id: string
        }
        Update: {
          company_id?: string
          created_at?: string
          id?: string
          is_active?: boolean
          role_code?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_memberships_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "ehos_memberships_role_code_fkey"
            columns: ["role_code"]
            isOneToOne: false
            referencedRelation: "ehos_roles"
            referencedColumns: ["code"]
          },
        ]
      }
      ehos_model_usage_logs: {
        Row: {
          agent_run_id: string
          billed_amount: number
          company_id: string
          completion_tokens: number
          created_at: string
          currency: string
          id: string
          model_name: string
          prompt_tokens: number
          provider: string
        }
        ComputedFields: never
        Insert: {
          agent_run_id: string
          billed_amount?: number
          company_id: string
          completion_tokens?: number
          created_at?: string
          currency?: string
          id?: string
          model_name: string
          prompt_tokens?: number
          provider: string
        }
        Update: {
          agent_run_id?: string
          billed_amount?: number
          company_id?: string
          completion_tokens?: number
          created_at?: string
          currency?: string
          id?: string
          model_name?: string
          prompt_tokens?: number
          provider?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_model_usage_logs_company_id_agent_run_id_fkey"
            columns: ["company_id", "agent_run_id"]
            isOneToOne: false
            referencedRelation: "ehos_agent_runs"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_provider_circuits: {
        Row: {
          consecutive_failures: number
          cooldown_until: string | null
          last_failure_reason: string | null
          opened_at: string | null
          provider: string
          state: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          consecutive_failures?: number
          cooldown_until?: string | null
          last_failure_reason?: string | null
          opened_at?: string | null
          provider: string
          state?: string
          updated_at?: string
        }
        Update: {
          consecutive_failures?: number
          cooldown_until?: string | null
          last_failure_reason?: string | null
          opened_at?: string | null
          provider?: string
          state?: string
          updated_at?: string
        }
        Relationships: []
      }
      ehos_reconciliation_batches: {
        Row: {
          batch_reference: string
          company_id: string
          created_at: string
          created_by: string | null
          id: string
          period_end: string
          period_start: string
          status: string
        }
        ComputedFields: never
        Insert: {
          batch_reference: string
          company_id: string
          created_at?: string
          created_by?: string | null
          id?: string
          period_end: string
          period_start: string
          status?: string
        }
        Update: {
          batch_reference?: string
          company_id?: string
          created_at?: string
          created_by?: string | null
          id?: string
          period_end?: string
          period_start?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_reconciliation_batches_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_reconciliation_matches: {
        Row: {
          batch_id: string
          company_id: string
          confidence: number | null
          created_at: string
          finance_record_id: string
          id: string
          match_status: string
          notes: string | null
          reviewed_at: string | null
          reviewed_by: string | null
        }
        ComputedFields: never
        Insert: {
          batch_id: string
          company_id: string
          confidence?: number | null
          created_at?: string
          finance_record_id: string
          id?: string
          match_status?: string
          notes?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
        }
        Update: {
          batch_id?: string
          company_id?: string
          confidence?: number | null
          created_at?: string
          finance_record_id?: string
          id?: string
          match_status?: string
          notes?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "ehos_reconciliation_matches_company_id_batch_id_fkey"
            columns: ["company_id", "batch_id"]
            isOneToOne: false
            referencedRelation: "ehos_reconciliation_batches"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_reconciliation_matches_company_id_finance_record_id_fkey"
            columns: ["company_id", "finance_record_id"]
            isOneToOne: false
            referencedRelation: "ehos_finance_records"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_release_gates: {
        Row: {
          evidence_reference: string | null
          gate_code: string
          notes: string | null
          status: string
          title: string
          verified_at: string | null
          verified_by: string | null
        }
        ComputedFields: never
        Insert: {
          evidence_reference?: string | null
          gate_code: string
          notes?: string | null
          status?: string
          title: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Update: {
          evidence_reference?: string | null
          gate_code?: string
          notes?: string | null
          status?: string
          title?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Relationships: []
      }
      ehos_report_snapshots: {
        Row: {
          approved_at: string | null
          approved_by: string | null
          company_id: string
          created_at: string
          generated_by: string | null
          id: string
          payload: NonNullable<Json>
          period_end: string
          period_start: string
          report_type: string
        }
        ComputedFields: never
        Insert: {
          approved_at?: string | null
          approved_by?: string | null
          company_id: string
          created_at?: string
          generated_by?: string | null
          id?: string
          payload: NonNullable<Json>
          period_end: string
          period_start: string
          report_type: string
        }
        Update: {
          approved_at?: string | null
          approved_by?: string | null
          company_id?: string
          created_at?: string
          generated_by?: string | null
          id?: string
          payload?: NonNullable<Json>
          period_end?: string
          period_start?: string
          report_type?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_report_snapshots_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_roles: {
        Row: {
          code: string
          description: string
        }
        ComputedFields: never
        Insert: {
          code: string
          description: string
        }
        Update: {
          code?: string
          description?: string
        }
        Relationships: []
      }
      ehos_system_controls: {
        Row: {
          description: string
          enabled: boolean
          key: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          description: string
          enabled: boolean
          key: string
          updated_at?: string
        }
        Update: {
          description?: string
          enabled?: boolean
          key?: string
          updated_at?: string
        }
        Relationships: []
      }
      ehos_task_dependencies: {
        Row: {
          company_id: string
          created_at: string
          created_by: string
          depends_on_task_id: string
          id: string
          task_id: string
        }
        ComputedFields: never
        Insert: {
          company_id: string
          created_at?: string
          created_by: string
          depends_on_task_id: string
          id?: string
          task_id: string
        }
        Update: {
          company_id?: string
          created_at?: string
          created_by?: string
          depends_on_task_id?: string
          id?: string
          task_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_task_dependencies_company_id_depends_on_task_id_fkey"
            columns: ["company_id", "depends_on_task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
          {
            foreignKeyName: "ehos_task_dependencies_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_task_events: {
        Row: {
          actor_user_id: string | null
          company_id: string
          created_at: string
          details: NonNullable<Json>
          event_type: string
          id: string
          task_id: string
        }
        ComputedFields: never
        Insert: {
          actor_user_id?: string | null
          company_id: string
          created_at?: string
          details?: NonNullable<Json>
          event_type: string
          id?: string
          task_id: string
        }
        Update: {
          actor_user_id?: string | null
          company_id?: string
          created_at?: string
          details?: NonNullable<Json>
          event_type?: string
          id?: string
          task_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_task_events_company_id_task_id_fkey"
            columns: ["company_id", "task_id"]
            isOneToOne: false
            referencedRelation: "ehos_tasks"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_tasks: {
        Row: {
          assigned_agent_number: number
          blocked_since: string | null
          company_id: string
          completed_at: string | null
          created_at: string
          created_by: string
          id: string
          idempotency_key: string
          objective: string
          priority: string
          requires_evidence: boolean
          rework_count: number
          status: string
          title: string
          updated_at: string
          workspace_id: string
        }
        ComputedFields: never
        Insert: {
          assigned_agent_number: number
          blocked_since?: string | null
          company_id: string
          completed_at?: string | null
          created_at?: string
          created_by: string
          id?: string
          idempotency_key: string
          objective: string
          priority?: string
          requires_evidence?: boolean
          rework_count?: number
          status?: string
          title: string
          updated_at?: string
          workspace_id: string
        }
        Update: {
          assigned_agent_number?: number
          blocked_since?: string | null
          company_id?: string
          completed_at?: string | null
          created_at?: string
          created_by?: string
          id?: string
          idempotency_key?: string
          objective?: string
          priority?: string
          requires_evidence?: boolean
          rework_count?: number
          status?: string
          title?: string
          updated_at?: string
          workspace_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_tasks_assigned_agent_number_fkey"
            columns: ["assigned_agent_number"]
            isOneToOne: false
            referencedRelation: "ehos_agents"
            referencedColumns: ["agent_number"]
          },
          {
            foreignKeyName: "ehos_tasks_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "ehos_tasks_company_workspace_fkey"
            columns: ["company_id", "workspace_id"]
            isOneToOne: false
            referencedRelation: "ehos_workspaces"
            referencedColumns: ["company_id", "id"]
          },
        ]
      }
      ehos_workflow_steps: {
        Row: {
          agent_number: number | null
          configuration: NonNullable<Json>
          id: string
          name: string
          requires_human_review: boolean
          step_number: number
          template_id: string
        }
        ComputedFields: never
        Insert: {
          agent_number?: number | null
          configuration?: NonNullable<Json>
          id?: string
          name: string
          requires_human_review?: boolean
          step_number: number
          template_id: string
        }
        Update: {
          agent_number?: number | null
          configuration?: NonNullable<Json>
          id?: string
          name?: string
          requires_human_review?: boolean
          step_number?: number
          template_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_workflow_steps_agent_number_fkey"
            columns: ["agent_number"]
            isOneToOne: false
            referencedRelation: "ehos_agents"
            referencedColumns: ["agent_number"]
          },
          {
            foreignKeyName: "ehos_workflow_steps_template_id_fkey"
            columns: ["template_id"]
            isOneToOne: false
            referencedRelation: "ehos_workflow_templates"
            referencedColumns: ["id"]
          },
        ]
      }
      ehos_workflow_templates: {
        Row: {
          code: string
          created_at: string
          description: string | null
          id: string
          is_active: boolean
          name: string
        }
        ComputedFields: never
        Insert: {
          code: string
          created_at?: string
          description?: string | null
          id?: string
          is_active?: boolean
          name: string
        }
        Update: {
          code?: string
          created_at?: string
          description?: string | null
          id?: string
          is_active?: boolean
          name?: string
        }
        Relationships: []
      }
      ehos_workspaces: {
        Row: {
          company_id: string
          created_at: string
          id: string
          name: string
          slug: string
          status: string
        }
        ComputedFields: never
        Insert: {
          company_id: string
          created_at?: string
          id?: string
          name: string
          slug: string
          status?: string
        }
        Update: {
          company_id?: string
          created_at?: string
          id?: string
          name?: string
          slug?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "ehos_workspaces_company_id_fkey"
            columns: ["company_id"]
            isOneToOne: false
            referencedRelation: "ehos_companies"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      ehos_accept_chief_of_staff_plan: {
        Args: { p_plan: Json; p_rationale: string; p_run_id: string }
        Returns: Json
      }
      ehos_activate_manual_lane: {
        Args: { p_confirmation: string; p_reason: string }
        Returns: Json
      }
      ehos_add_evidence: {
        Args: {
          p_description: string
          p_evidence_type: string
          p_sha256_hex?: string
          p_source_uri?: string
          p_task_id: string
        }
        Returns: Json
      }
      ehos_add_task_dependency: {
        Args: { p_depends_on_task_id: string; p_task_id: string }
        Returns: Json
      }
      ehos_complete_manual_execution: {
        Args: {
          p_result_sha256?: string
          p_result_summary: string
          p_run_id: string
          p_source_uri?: string
          p_zero_cost_attestation?: boolean
        }
        Returns: Json
      }
      ehos_create_task: {
        Args: {
          p_agent_number: number
          p_company_id: string
          p_idempotency_key: string
          p_instruction: string
          p_priority: string
        }
        Returns: Json
      }
      ehos_deactivate_manual_lane: { Args: { p_reason: string }; Returns: Json }
      ehos_decide_approval: {
        Args: { p_decision: string; p_rationale: string; p_request_id: string }
        Returns: Json
      }
      ehos_founder_review_manual_result: {
        Args: { p_decision: string; p_rationale: string; p_run_id: string }
        Returns: Json
      }
      ehos_get_specialist_operating_standard: {
        Args: Record<PropertyKey, never>
        Returns: Json
      }
      ehos_grant_company_membership: {
        Args: {
          p_company_id: string
          p_email: string
          p_reason: string
          p_role_code: string
        }
        Returns: Json
      }
      ehos_heartbeat_manual_execution: {
        Args: { p_checkpoint?: Json; p_run_id: string }
        Returns: Json
      }
      ehos_public_health: { Args: Record<PropertyKey, never>; Returns: Json }
      ehos_quickcheck: { Args: Record<PropertyKey, never>; Returns: Json }
      ehos_recover_expired_manual_execution: {
        Args: { p_reason: string; p_run_id: string }
        Returns: Json
      }
      ehos_release_ready_chief_of_staff_tasks: {
        Args: { p_plan_id: string }
        Returns: Json
      }
      ehos_resolve_compliance_review: {
        Args: { p_rationale: string; p_resolution: string; p_review_id: string }
        Returns: Json
      }
      ehos_revoke_company_membership: {
        Args: { p_membership_id: string; p_reason: string }
        Returns: Json
      }
      ehos_run_acceptance_tests: {
        Args: Record<PropertyKey, never>
        Returns: Json
      }
      ehos_start_manual_execution: {
        Args: { p_idempotency_key: string; p_task_id: string }
        Returns: Json
      }
      ehos_submit_for_founder: {
        Args: {
          p_risks?: string
          p_summary: string
          p_task_id: string
          p_why: string
        }
        Returns: Json
      }
      ehos_transition_task: {
        Args: { p_next_status: string; p_reason?: string; p_task_id: string }
        Returns: Json
      }
      ehos_verify_audit_chain: {
        Args: Record<PropertyKey, never>
        Returns: Json
      }
      ehos_verify_evidence: {
        Args: {
          p_decision: string
          p_evidence_id: string
          p_rejection_reason?: string
        }
        Returns: Json
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const

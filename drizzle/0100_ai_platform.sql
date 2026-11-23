CREATE TABLE IF NOT EXISTS "ai_conversation" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"channel" text DEFAULT 'web' NOT NULL,
"title" text,
"scope_kind" text,
"workspace_id" uuid,
"school_id" uuid,
"academic_term_id" uuid,
"model_tier" text DEFAULT 'balanced' NOT NULL,
"status" text DEFAULT 'active' NOT NULL,
"summary" text,
"summary_through_message_id" uuid,
"summary_tokens" integer,
"message_count" integer DEFAULT 0 NOT NULL,
"credits_used" integer DEFAULT 0 NOT NULL,
"last_message_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_conversation_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_conversation_workspace_fk" FOREIGN KEY ("workspace_id") REFERENCES "workspace"("id") ON DELETE CASCADE,
CONSTRAINT "ai_conversation_school_fk" FOREIGN KEY ("school_id") REFERENCES "school"("id") ON DELETE CASCADE,
CONSTRAINT "ai_conversation_term_fk" FOREIGN KEY ("academic_term_id") REFERENCES "academic_term"("id") ON DELETE SET NULL,
CONSTRAINT "ai_conversation_channel_ck" CHECK ("channel" IN ('web', 'line', 'api')),
CONSTRAINT "ai_conversation_status_ck" CHECK ("status" IN ('active', 'archived')),
CONSTRAINT "ai_conversation_tier_ck" CHECK ("model_tier" IN ('economy', 'balanced', 'advanced')),
CONSTRAINT "ai_conversation_scope_shape_ck" CHECK (
("scope_kind" IS NULL AND "workspace_id" IS NULL AND "school_id" IS NULL)
OR ("scope_kind" = 'personal' AND "workspace_id" IS NOT NULL AND "school_id" IS NULL)
OR ("scope_kind" = 'school' AND "school_id" IS NOT NULL AND "workspace_id" IS NULL)
)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_conversation_account_recent_idx" ON "ai_conversation" ("account_id", "status", "last_message_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_conversation_workspace_idx" ON "ai_conversation" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_conversation_school_idx" ON "ai_conversation" ("school_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_message" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"conversation_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"role" text NOT NULL,
"seq" integer NOT NULL,
"parent_message_id" uuid,
"is_active" boolean DEFAULT true NOT NULL,
"status" text DEFAULT 'complete' NOT NULL,
"parts" jsonb NOT NULL,
"text_preview" text,
"run_id" uuid,
"token_estimate" integer,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_message_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
CONSTRAINT "ai_message_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_message_parent_fk" FOREIGN KEY ("parent_message_id") REFERENCES "ai_message"("id") ON DELETE SET NULL,
CONSTRAINT "ai_message_role_ck" CHECK ("role" IN ('user', 'assistant', 'system')),
CONSTRAINT "ai_message_status_ck" CHECK ("status" IN ('streaming', 'complete', 'stopped', 'failed'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_message_conversation_seq_uq" ON "ai_message" ("conversation_id", "seq");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_message_conversation_active_idx" ON "ai_message" ("conversation_id", "is_active", "seq");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_message_account_idx" ON "ai_message" ("account_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_message_run_idx" ON "ai_message" ("run_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_attachment" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"conversation_id" uuid NOT NULL,
"message_id" uuid,
"kind" text NOT NULL,
"storage_key" text NOT NULL,
"mime" text NOT NULL,
"byte_size" bigint NOT NULL,
"filename" text NOT NULL,
"checksum" text,
"status" text DEFAULT 'pending' NOT NULL,
"expires_at" timestamp with time zone NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_attachment_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_attachment_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
CONSTRAINT "ai_attachment_message_fk" FOREIGN KEY ("message_id") REFERENCES "ai_message"("id") ON DELETE SET NULL,
CONSTRAINT "ai_attachment_kind_ck" CHECK ("kind" IN ('image', 'document')),
CONSTRAINT "ai_attachment_status_ck" CHECK ("status" IN ('pending', 'ready', 'failed', 'expired')),
CONSTRAINT "ai_attachment_size_ck" CHECK ("byte_size" > 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_attachment_storage_key_uq" ON "ai_attachment" ("storage_key");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_attachment_conversation_idx" ON "ai_attachment" ("conversation_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_attachment_expiry_idx" ON "ai_attachment" ("status", "expires_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_run" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"conversation_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"channel" text DEFAULT 'web' NOT NULL,
"workflow_run_id" text,
"status" text DEFAULT 'queued' NOT NULL,
"trigger_message_id" uuid,
"response_message_id" uuid,
"model_tier" text NOT NULL,
"provider" text,
"model" text,
"attempts" jsonb,
"input_tokens" integer DEFAULT 0 NOT NULL,
"cached_input_tokens" integer DEFAULT 0 NOT NULL,
"output_tokens" integer DEFAULT 0 NOT NULL,
"reasoning_tokens" integer DEFAULT 0 NOT NULL,
"tool_call_count" integer DEFAULT 0 NOT NULL,
"web_search_count" integer DEFAULT 0 NOT NULL,
"file_count" integer DEFAULT 0 NOT NULL,
"step_count" integer DEFAULT 0 NOT NULL,
"provider_cost_micro" bigint DEFAULT 0 NOT NULL,
"credits_used" integer DEFAULT 0 NOT NULL,
"credits_reserved" integer DEFAULT 0 NOT NULL,
"pricing_version" text,
"error_code" text,
"error_message" text,
"idempotency_key" text,
"started_at" timestamp with time zone,
"completed_at" timestamp with time zone,
"cancel_requested_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_run_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
CONSTRAINT "ai_run_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_run_trigger_message_fk" FOREIGN KEY ("trigger_message_id") REFERENCES "ai_message"("id") ON DELETE SET NULL,
CONSTRAINT "ai_run_response_message_fk" FOREIGN KEY ("response_message_id") REFERENCES "ai_message"("id") ON DELETE SET NULL,
CONSTRAINT "ai_run_channel_ck" CHECK ("channel" IN ('web', 'line', 'api')),
CONSTRAINT "ai_run_tier_ck" CHECK ("model_tier" IN ('economy', 'balanced', 'advanced')),
CONSTRAINT "ai_run_status_ck" CHECK ("status" IN ('queued', 'running', 'awaiting_approval', 'succeeded', 'failed', 'cancelled'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_run_idempotency_uq" ON "ai_run" ("account_id", "idempotency_key") WHERE "idempotency_key" IS NOT NULL;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_run_conversation_idx" ON "ai_run" ("conversation_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_run_open_idx" ON "ai_run" ("status", "updated_at") WHERE "status" IN ('queued', 'running', 'awaiting_approval');
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_run_account_cost_idx" ON "ai_run" ("account_id", "created_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_tool_execution" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"run_id" uuid NOT NULL,
"conversation_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"tool_name" text NOT NULL,
"tool_action" text,
"kind" text NOT NULL,
"status" text DEFAULT 'running' NOT NULL,
"input_summary" jsonb,
"result_summary" jsonb,
"integration_operation_id" uuid,
"denied_reason" text,
"credits_used" integer DEFAULT 0 NOT NULL,
"duration_ms" integer,
"started_at" timestamp with time zone DEFAULT now() NOT NULL,
"completed_at" timestamp with time zone,
CONSTRAINT "ai_tool_execution_run_fk" FOREIGN KEY ("run_id") REFERENCES "ai_run"("id") ON DELETE CASCADE,
CONSTRAINT "ai_tool_execution_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
CONSTRAINT "ai_tool_execution_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_tool_execution_operation_fk" FOREIGN KEY ("integration_operation_id") REFERENCES "integration_operation"("id") ON DELETE SET NULL,
CONSTRAINT "ai_tool_execution_kind_ck" CHECK ("kind" IN ('read', 'write_plan', 'write_commit', 'general')),
CONSTRAINT "ai_tool_execution_status_ck" CHECK ("status" IN ('running', 'succeeded', 'failed', 'denied', 'awaiting_approval', 'cancelled'))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_tool_execution_run_idx" ON "ai_tool_execution" ("run_id", "started_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_tool_execution_account_idx" ON "ai_tool_execution" ("account_id", "started_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_tool_execution_operation_idx" ON "ai_tool_execution" ("integration_operation_id") WHERE "integration_operation_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_approval" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"run_id" uuid NOT NULL,
"conversation_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"tool_call_id" text NOT NULL,
"operation_id" uuid,
"snapshot_hash" text NOT NULL,
"plan_summary" jsonb,
"status" text DEFAULT 'pending' NOT NULL,
"decided_at" timestamp with time zone,
"decided_by" uuid,
"expires_at" timestamp with time zone NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_approval_run_fk" FOREIGN KEY ("run_id") REFERENCES "ai_run"("id") ON DELETE CASCADE,
CONSTRAINT "ai_approval_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
CONSTRAINT "ai_approval_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_approval_operation_fk" FOREIGN KEY ("operation_id") REFERENCES "integration_operation"("id") ON DELETE SET NULL,
CONSTRAINT "ai_approval_decided_by_fk" FOREIGN KEY ("decided_by") REFERENCES "account"("id") ON DELETE SET NULL,
CONSTRAINT "ai_approval_status_ck" CHECK ("status" IN ('pending', 'approved', 'rejected', 'expired')),
CONSTRAINT "ai_approval_decision_shape_ck" CHECK (
("status" = 'pending' AND "decided_at" IS NULL) OR ("status" <> 'pending')
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_approval_tool_call_uq" ON "ai_approval" ("run_id", "tool_call_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_approval_account_pending_idx" ON "ai_approval" ("account_id", "status", "expires_at") WHERE "status" = 'pending';
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_approval_operation_idx" ON "ai_approval" ("operation_id") WHERE "operation_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_usage_event" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"run_id" uuid,
"conversation_id" uuid,
"kind" text NOT NULL,
"provider" text,
"model" text,
"model_tier" text,
"metrics" jsonb,
"unit_price_snapshot" jsonb,
"provider_cost_micro" bigint DEFAULT 0 NOT NULL,
"credits_delta" integer NOT NULL,
"pricing_version" text,
"occurred_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_usage_event_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_usage_event_run_fk" FOREIGN KEY ("run_id") REFERENCES "ai_run"("id") ON DELETE SET NULL,
CONSTRAINT "ai_usage_event_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE SET NULL,
CONSTRAINT "ai_usage_event_kind_ck" CHECK ("kind" IN ('model', 'summary', 'web_search', 'file', 'tool', 'adjustment', 'grant'))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_usage_event_account_time_idx" ON "ai_usage_event" ("account_id", "occurred_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_usage_event_run_idx" ON "ai_usage_event" ("run_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_usage_event_cost_idx" ON "ai_usage_event" ("occurred_at", "provider", "model");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_credit_period" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"period_start" timestamp with time zone NOT NULL,
"period_end" timestamp with time zone NOT NULL,
"plan_key" text NOT NULL,
"granted_credits" integer DEFAULT 0 NOT NULL,
"bonus_credits" integer DEFAULT 0 NOT NULL,
"used_credits" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_period_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_credit_period_range_ck" CHECK ("period_end" > "period_start"),
CONSTRAINT "ai_credit_period_used_ck" CHECK ("used_credits" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_period_account_start_uq" ON "ai_credit_period" ("account_id", "period_start");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_period_account_end_idx" ON "ai_credit_period" ("account_id", "period_end");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_model_catalog" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"provider" text NOT NULL,
"model" text NOT NULL,
"gateway_model_id" text NOT NULL,
"display_label" text,
"capabilities" jsonb NOT NULL,
"status" text DEFAULT 'active' NOT NULL,
"source" text DEFAULT 'gateway_sync' NOT NULL,
"synced_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_model_catalog_status_ck" CHECK ("status" IN ('active', 'disabled')),
CONSTRAINT "ai_model_catalog_source_ck" CHECK ("source" IN ('gateway_sync', 'manual'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_model_catalog_gateway_id_uq" ON "ai_model_catalog" ("gateway_model_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_model_catalog_provider_idx" ON "ai_model_catalog" ("provider", "status");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_model_price" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"model_id" uuid NOT NULL,
"currency" text DEFAULT 'USD' NOT NULL,
"input_price_micro" bigint NOT NULL,
"cached_input_price_micro" bigint,
"cache_write_price_micro" bigint,
"output_price_micro" bigint NOT NULL,
"reasoning_price_micro" bigint,
"source" text DEFAULT 'gateway_sync' NOT NULL,
"effective_from" timestamp with time zone NOT NULL,
"effective_to" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_model_price_model_fk" FOREIGN KEY ("model_id") REFERENCES "ai_model_catalog"("id") ON DELETE CASCADE,
CONSTRAINT "ai_model_price_range_ck" CHECK ("effective_to" IS NULL OR "effective_to" > "effective_from"),
CONSTRAINT "ai_model_price_source_ck" CHECK ("source" IN ('gateway_sync', 'manual'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_model_price_model_from_uq" ON "ai_model_price" ("model_id", "effective_from");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_model_price_active_idx" ON "ai_model_price" ("model_id", "effective_to");
--> statement-breakpoint
CREATE EXTENSION IF NOT EXISTS btree_gist;
--> statement-breakpoint
ALTER TABLE "ai_model_price" DROP CONSTRAINT IF EXISTS "ai_model_price_no_overlap_ck";
--> statement-breakpoint
ALTER TABLE "ai_model_price" ADD CONSTRAINT "ai_model_price_no_overlap_ck"
EXCLUDE USING gist ("model_id" WITH =, tstzrange("effective_from", "effective_to") WITH &&);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_tool_price" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"tool_key" text NOT NULL,
"unit" text NOT NULL,
"price_micro" bigint NOT NULL,
"currency" text DEFAULT 'USD' NOT NULL,
"effective_from" timestamp with time zone NOT NULL,
"effective_to" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_tool_price_range_ck" CHECK ("effective_to" IS NULL OR "effective_to" > "effective_from"),
CONSTRAINT "ai_tool_price_unit_ck" CHECK ("unit" IN ('call', 'megabyte', 'thousand_tokens'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_tool_price_key_from_uq" ON "ai_tool_price" ("tool_key", "effective_from");
--> statement-breakpoint
ALTER TABLE "ai_tool_price" DROP CONSTRAINT IF EXISTS "ai_tool_price_no_overlap_ck";
--> statement-breakpoint
ALTER TABLE "ai_tool_price" ADD CONSTRAINT "ai_tool_price_no_overlap_ck"
EXCLUDE USING gist ("tool_key" WITH =, tstzrange("effective_from", "effective_to") WITH &&);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_tier_routing" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"tier" text NOT NULL,
"position" integer NOT NULL,
"model_id" uuid NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_tier_routing_model_fk" FOREIGN KEY ("model_id") REFERENCES "ai_model_catalog"("id") ON DELETE CASCADE,
CONSTRAINT "ai_tier_routing_tier_ck" CHECK ("tier" IN ('economy', 'balanced', 'advanced')),
CONSTRAINT "ai_tier_routing_position_ck" CHECK ("position" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_tier_routing_tier_position_uq" ON "ai_tier_routing" ("tier", "position");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_tier_routing_tier_idx" ON "ai_tier_routing" ("tier", "enabled", "position");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_provider_state" (
"provider" text PRIMARY KEY NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"disabled_reason" text,
"updated_by" uuid,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_provider_state_updated_by_fk" FOREIGN KEY ("updated_by") REFERENCES "account"("id") ON DELETE SET NULL
);
--> statement-breakpoint
ALTER TABLE "ai_conversation" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_conversation" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_conversation_self ON ai_conversation;
--> statement-breakpoint
CREATE POLICY ai_conversation_self ON ai_conversation
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_message" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_message" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_message_self ON ai_message;
--> statement-breakpoint
CREATE POLICY ai_message_self ON ai_message
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_attachment" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_attachment" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_attachment_self ON ai_attachment;
--> statement-breakpoint
CREATE POLICY ai_attachment_self ON ai_attachment
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_run" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_run" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_run_self ON ai_run;
--> statement-breakpoint
CREATE POLICY ai_run_self ON ai_run
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_tool_execution" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_tool_execution" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_tool_execution_self ON ai_tool_execution;
--> statement-breakpoint
CREATE POLICY ai_tool_execution_self ON ai_tool_execution
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_approval" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_approval" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_approval_self ON ai_approval;
--> statement-breakpoint
CREATE POLICY ai_approval_self ON ai_approval
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_usage_event_self ON ai_usage_event;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_usage_event_self_select ON ai_usage_event;
--> statement-breakpoint
CREATE POLICY ai_usage_event_self_select ON ai_usage_event FOR SELECT
USING (account_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS ai_usage_event_self_insert ON ai_usage_event;
--> statement-breakpoint
CREATE POLICY ai_usage_event_self_insert ON ai_usage_event FOR INSERT
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_credit_period" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_period" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_credit_period_self ON ai_credit_period;
--> statement-breakpoint
CREATE POLICY ai_credit_period_self ON ai_credit_period
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_model_catalog" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_model_catalog" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_model_price" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_model_price" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_tool_price" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_tool_price" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_tier_routing" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_tier_routing" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_provider_state" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_provider_state" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON
"ai_conversation", "ai_message", "ai_attachment", "ai_run", "ai_tool_execution", "ai_approval", "ai_credit_period"
TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT ON "ai_usage_event" TO app_rls;
--> statement-breakpoint
REVOKE UPDATE, DELETE ON "ai_usage_event" FROM app_rls;
--> statement-breakpoint
REVOKE ALL ON "ai_model_catalog", "ai_model_price", "ai_tool_price", "ai_tier_routing", "ai_provider_state" FROM app_rls;

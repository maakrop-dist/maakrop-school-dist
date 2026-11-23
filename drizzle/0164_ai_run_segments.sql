CREATE TABLE IF NOT EXISTS "ai_run_segment" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"run_id" uuid NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"segment_index" integer NOT NULL,
"status" text DEFAULT 'pending' NOT NULL,
"main_steps_started" integer DEFAULT 0 NOT NULL,
"main_steps_completed" integer DEFAULT 0 NOT NULL,
"child_steps_started" integer DEFAULT 0 NOT NULL,
"child_steps_completed" integer DEFAULT 0 NOT NULL,
"active_ms" integer DEFAULT 0 NOT NULL,
"delivery_count" integer DEFAULT 0 NOT NULL,
"queue_message_id" text,
"checkpoint" jsonb,
"progress_fingerprint" text,
"started_at" timestamp with time zone,
"completed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_run_segment_run_account_fk"
FOREIGN KEY ("run_id", "account_id")
REFERENCES "ai_run"("id", "account_id")
ON DELETE CASCADE,
CONSTRAINT "ai_run_segment_index_ck" CHECK ("segment_index" >= 1),
CONSTRAINT "ai_run_segment_status_ck"
CHECK ("status" IN ('pending', 'running', 'completed', 'interrupted', 'failed')),
CONSTRAINT "ai_run_segment_active_ms_ck" CHECK ("active_ms" >= 0),
CONSTRAINT "ai_run_segment_delivery_count_ck" CHECK ("delivery_count" >= 0),
CONSTRAINT "ai_run_segment_progress_fingerprint_ck"
CHECK ("progress_fingerprint" IS NULL OR char_length("progress_fingerprint") = 64),
CONSTRAINT "ai_run_segment_step_counters_ck"
CHECK (
"main_steps_started" >= 0
AND "main_steps_completed" >= 0
AND "main_steps_completed" <= "main_steps_started"
AND "child_steps_started" >= 0
AND "child_steps_completed" >= 0
AND "child_steps_completed" <= "child_steps_started"
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_run_segment_run_index_uq"
ON "ai_run_segment" ("run_id", "segment_index");
CREATE INDEX IF NOT EXISTS "ai_run_segment_account_run_idx"
ON "ai_run_segment" ("account_id", "run_id", "segment_index");
--> statement-breakpoint
ALTER TABLE "ai_run_segment" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_run_segment" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_run_segment_self ON ai_run_segment;
CREATE POLICY ai_run_segment_self ON ai_run_segment
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_run_segment" TO app_rls;
--> statement-breakpoint
ALTER TABLE "ai_task"
ADD COLUMN IF NOT EXISTS "plan_segment" integer DEFAULT 1 NOT NULL;
ALTER TABLE "ai_task"
DROP CONSTRAINT IF EXISTS "ai_task_plan_segment_ck";
ALTER TABLE "ai_task"
ADD CONSTRAINT "ai_task_plan_segment_ck" CHECK ("plan_segment" >= 1);
DROP INDEX IF EXISTS "ai_task_run_position_uq";
CREATE UNIQUE INDEX IF NOT EXISTS "ai_task_run_segment_position_uq"
ON "ai_task" ("run_id", "plan_segment", "position");
DROP INDEX IF EXISTS "ai_task_account_run_idx";
CREATE INDEX IF NOT EXISTS "ai_task_account_run_idx"
ON "ai_task" ("account_id", "run_id", "plan_segment");
--> statement-breakpoint
ALTER TABLE "ai_tool_execution"
ADD COLUMN IF NOT EXISTS "segment_index" integer DEFAULT 1 NOT NULL;
ALTER TABLE "ai_tool_execution"
DROP CONSTRAINT IF EXISTS "ai_tool_execution_segment_index_ck";
ALTER TABLE "ai_tool_execution"
ADD CONSTRAINT "ai_tool_execution_segment_index_ck" CHECK ("segment_index" >= 1);
CREATE INDEX IF NOT EXISTS "ai_tool_execution_run_segment_idx"
ON "ai_tool_execution" ("run_id", "segment_index", "started_at");

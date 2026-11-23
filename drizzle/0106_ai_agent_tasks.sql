CREATE TABLE IF NOT EXISTS "ai_task" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"run_id" uuid NOT NULL REFERENCES "ai_run"("id") ON DELETE CASCADE,
"conversation_id" uuid NOT NULL REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"position" integer NOT NULL,
"title" text NOT NULL,
"status" text DEFAULT 'pending' NOT NULL,
"result_summary" text,
"started_at" timestamp with time zone,
"completed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_task_position_ck" CHECK ("position" >= 1 AND "position" <= 8),
CONSTRAINT "ai_task_status_ck" CHECK ("status" IN ('pending', 'running', 'done', 'failed', 'skipped'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_task_run_position_uq" ON "ai_task" ("run_id", "position");
CREATE INDEX IF NOT EXISTS "ai_task_conversation_idx" ON "ai_task" ("conversation_id", "created_at");
CREATE INDEX IF NOT EXISTS "ai_task_account_run_idx" ON "ai_task" ("account_id", "run_id");
--> statement-breakpoint
ALTER TABLE "ai_task" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_task" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_task_self ON ai_task;
CREATE POLICY ai_task_self ON ai_task
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_task" TO app_rls;
--> statement-breakpoint
INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES ('ai.agent_mode', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 198)
ON CONFLICT ("key") DO UPDATE SET "active" = true, "updated_at" = now();
--> statement-breakpoint
WITH seed("plan_key", "state") AS (
VALUES ('free', 'off'), ('teacher_pro', 'on'), ('teacher_pro_plus', 'on'), ('teacher_max', 'on'), ('school_annual', 'on')
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT seed."plan_key", fd."id", seed."state" FROM seed
JOIN "feature_definition" fd ON fd."key" = 'ai.agent_mode'
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET "state" = EXCLUDED."state", "updated_at" = now();
--> statement-breakpoint
INSERT INTO "school_subscription_feature_entitlement" (
"subscription_id", "feature_id", "state", "limit_value", "number_value", "config"
)
SELECT s."id", fd."id", pfe."state", pfe."limit_value", pfe."number_value", pfe."config"
FROM "subscription" s
JOIN "feature_definition" fd ON fd."key" = 'ai.agent_mode'
JOIN "plan_feature_entitlement" pfe
ON pfe."plan_key" = 'school_annual' AND pfe."feature_id" = fd."id"
WHERE s."plan"::text = 'school_annual' AND s."school_id" IS NOT NULL
ON CONFLICT ("subscription_id", "feature_id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "platform_setting" ("key", "value") VALUES
('ai.agent.max_steps', '24'::jsonb),
('ai.agent.max_credit_multiplier', '8'::jsonb)
ON CONFLICT ("key") DO NOTHING;

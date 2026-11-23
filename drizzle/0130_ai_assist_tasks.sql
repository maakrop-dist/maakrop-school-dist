CREATE TABLE IF NOT EXISTS "ai_task_routing" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"task_key" text NOT NULL,
"position" integer NOT NULL,
"model_id" uuid NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_task_routing_model_fk" FOREIGN KEY ("model_id") REFERENCES "ai_model_catalog"("id") ON DELETE CASCADE,
CONSTRAINT "ai_task_routing_task_ck" CHECK ("task_key" IN ('text_rewrite', 'voice_transcribe')),
CONSTRAINT "ai_task_routing_position_ck" CHECK ("position" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_task_routing_task_position_uq" ON "ai_task_routing" ("task_key", "position");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_task_routing_task_idx" ON "ai_task_routing" ("task_key", "enabled", "position");
--> statement-breakpoint
REVOKE ALL ON "ai_task_routing" FROM app_rls;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" DROP CONSTRAINT IF EXISTS "ai_usage_event_kind_ck";
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_kind_ck"
CHECK ("kind" IN ('model', 'summary', 'memory', 'web_search', 'file', 'tool', 'adjustment', 'grant', 'assist', 'transcribe'));
--> statement-breakpoint
INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES
('ai.text_assist',      'teaching', 'state',  NULL, 'hard', '["personal", "school"]'::jsonb, 199),
('ai.voice_max_seconds','teaching', 'number', NULL, 'hard', '["personal", "school"]'::jsonb, 199)
ON CONFLICT ("key") DO UPDATE SET
"category" = EXCLUDED."category",
"value_type" = EXCLUDED."value_type",
"unit_key" = EXCLUDED."unit_key",
"restriction_mode" = EXCLUDED."restriction_mode",
"scopes" = EXCLUDED."scopes",
"sort_order" = EXCLUDED."sort_order",
"active" = true,
"updated_at" = now();
--> statement-breakpoint
WITH state_seed("plan_key", "state") AS (
VALUES ('free', 'off'), ('teacher_pro', 'on'), ('teacher_pro_plus', 'on'), ('teacher_max', 'on'), ('school_annual', 'on')
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT seed."plan_key", fd."id", seed."state"
FROM state_seed seed
JOIN "feature_definition" fd ON fd."key" = 'ai.text_assist'
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = NULL,
"number_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
WITH number_seed("plan_key", "number_value") AS (
VALUES ('free', 60), ('teacher_pro', 60), ('teacher_pro_plus', 60), ('teacher_max', 60), ('school_annual', 60)
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state", "number_value")
SELECT seed."plan_key", fd."id", 'on', seed."number_value"
FROM number_seed seed
JOIN "feature_definition" fd ON fd."key" = 'ai.voice_max_seconds'
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"number_value" = EXCLUDED."number_value",
"limit_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
INSERT INTO "school_subscription_feature_entitlement" (
"subscription_id", "feature_id", "state", "limit_value", "number_value", "config"
)
SELECT s."id", fd."id", pfe."state", pfe."limit_value", pfe."number_value", pfe."config"
FROM "subscription" s
JOIN "feature_definition" fd ON fd."key" IN ('ai.text_assist', 'ai.voice_max_seconds')
JOIN "plan_feature_entitlement" pfe
ON pfe."plan_key" = 'school_annual' AND pfe."feature_id" = fd."id"
WHERE s."plan"::text = 'school_annual' AND s."school_id" IS NOT NULL
ON CONFLICT ("subscription_id", "feature_id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "platform_setting" ("key", "value") VALUES
('ai.voice.engine', '"llm_audio"'::jsonb),
('ai.voice.max_seconds', '120'::jsonb)
ON CONFLICT ("key") DO NOTHING;

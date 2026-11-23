ALTER TABLE "ai_conversation" DROP CONSTRAINT IF EXISTS "ai_conversation_tier_ck";
--> statement-breakpoint
ALTER TABLE "ai_conversation" ADD CONSTRAINT "ai_conversation_tier_ck"
CHECK ("model_tier" IN ('light', 'economy', 'balanced', 'advanced', 'max'));
--> statement-breakpoint
ALTER TABLE "ai_run" DROP CONSTRAINT IF EXISTS "ai_run_tier_ck";
--> statement-breakpoint
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_tier_ck"
CHECK ("model_tier" IN ('light', 'economy', 'balanced', 'advanced', 'max'));
--> statement-breakpoint
ALTER TABLE "ai_tier_routing" DROP CONSTRAINT IF EXISTS "ai_tier_routing_tier_ck";
--> statement-breakpoint
ALTER TABLE "ai_tier_routing" ADD CONSTRAINT "ai_tier_routing_tier_ck"
CHECK ("tier" IN ('light', 'economy', 'balanced', 'advanced', 'max'));
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_tier_definition" (
"tier" text PRIMARY KEY NOT NULL,
"rank" integer NOT NULL,
"enabled" boolean DEFAULT false NOT NULL,
"is_default" boolean DEFAULT false NOT NULL,
"name_th" text NOT NULL,
"name_en" text NOT NULL,
"description_th" text NOT NULL,
"description_en" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_tier_definition_key_ck" CHECK ("tier" IN ('light', 'economy', 'balanced', 'advanced', 'max')),
CONSTRAINT "ai_tier_definition_rank_ck" CHECK ("rank" BETWEEN 0 AND 4),
CONSTRAINT "ai_tier_definition_name_th_ck" CHECK (char_length(btrim("name_th")) BETWEEN 1 AND 80),
CONSTRAINT "ai_tier_definition_name_en_ck" CHECK (char_length(btrim("name_en")) BETWEEN 1 AND 80),
CONSTRAINT "ai_tier_definition_desc_th_ck" CHECK (char_length(btrim("description_th")) BETWEEN 1 AND 320),
CONSTRAINT "ai_tier_definition_desc_en_ck" CHECK (char_length(btrim("description_en")) BETWEEN 1 AND 320)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_tier_definition_rank_uq" ON "ai_tier_definition" ("rank");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_tier_definition_default_uq"
ON "ai_tier_definition" ("is_default") WHERE "is_default" = true;
--> statement-breakpoint
INSERT INTO "ai_tier_definition"
("tier", "rank", "enabled", "is_default", "name_th", "name_en", "description_th", "description_en")
VALUES
('light',    0, false, false, 'เบา',       'Light',    'เหมาะกับงานสั้นและตรงไปตรงมา',                         'For short, straightforward tasks'),
('economy',  1, true,  true,  'เร็ว',       'Fast',     'ตอบไว เหมาะกับงานทั่วไป',                              'Quick answers for everyday work'),
('balanced', 2, true,  false, 'สมดุล',      'Balanced', 'สมดุลระหว่างความเร็วกับความละเอียด',                    'A balance of speed and depth'),
('advanced', 3, true,  false, 'คิดละเอียด', 'Thorough', 'ใช้เวลามากขึ้น เหมาะกับงานที่ต้องคิดซับซ้อน',             'Takes longer and suits more complex work'),
('max',      4, false, false, 'สูงสุด',      'Maximum',  'ใช้การคิดระดับสูงสุดสำหรับงานที่ซับซ้อนมาก',              'Maximum depth for highly complex work')
ON CONFLICT ("tier") DO UPDATE SET
"rank" = EXCLUDED."rank",
"updated_at" = "ai_tier_definition"."updated_at";
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_user_model_option" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"model_id" uuid NOT NULL REFERENCES "ai_model_catalog"("id") ON DELETE CASCADE,
"display_label_th" text,
"display_label_en" text,
"cost_level" integer DEFAULT 3 NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"position" integer NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_user_model_option_cost_ck" CHECK ("cost_level" BETWEEN 1 AND 5),
CONSTRAINT "ai_user_model_option_position_ck" CHECK ("position" >= 0),
CONSTRAINT "ai_user_model_option_label_th_ck" CHECK ("display_label_th" IS NULL OR char_length(btrim("display_label_th")) BETWEEN 1 AND 120),
CONSTRAINT "ai_user_model_option_label_en_ck" CHECK ("display_label_en" IS NULL OR char_length(btrim("display_label_en")) BETWEEN 1 AND 120)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_user_model_option_model_uq" ON "ai_user_model_option" ("model_id");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_user_model_option_position_uq" ON "ai_user_model_option" ("position");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_user_model_option_enabled_idx" ON "ai_user_model_option" ("enabled", "position");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_conversation_model_preference" (
"conversation_id" uuid PRIMARY KEY NOT NULL REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"preferred_model_option_id" uuid NOT NULL REFERENCES "ai_user_model_option"("id") ON DELETE CASCADE,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_conversation_model_pref_account_idx"
ON "ai_conversation_model_preference" ("account_id", "updated_at");
--> statement-breakpoint
ALTER TABLE "ai_tier_definition" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_tier_definition" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_user_model_option" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_user_model_option" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON "ai_tier_definition", "ai_user_model_option" FROM app_rls;
--> statement-breakpoint
ALTER TABLE "ai_conversation_model_preference" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_conversation_model_preference" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS ai_conversation_model_preference_self ON "ai_conversation_model_preference";
--> statement-breakpoint
CREATE POLICY ai_conversation_model_preference_self ON "ai_conversation_model_preference"
USING (
"account_id" = app_current_account()
AND "conversation_id" IN (
SELECT "id" FROM "ai_conversation" WHERE "account_id" = app_current_account()
)
)
WITH CHECK (
"account_id" = app_current_account()
AND "conversation_id" IN (
SELECT "id" FROM "ai_conversation" WHERE "account_id" = app_current_account()
)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_conversation_model_preference" TO app_rls;
--> statement-breakpoint
INSERT INTO "feature_definition"
("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES
('ai.tier_light',    'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 194),
('ai.tier_economy',  'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 195),
('ai.tier_balanced', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 196),
('ai.tier_advanced', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 197),
('ai.tier_max',      'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 198)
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
WITH state_seed("feature_key", "plan_key", "state") AS (
VALUES
('ai.tier_light',    'free',             'off'),
('ai.tier_light',    'teacher_pro',      'off'),
('ai.tier_light',    'teacher_pro_plus', 'off'),
('ai.tier_light',    'teacher_max',      'off'),
('ai.tier_light',    'school_annual',    'off'),
('ai.tier_economy',  'free',             'on'),
('ai.tier_economy',  'teacher_pro',      'on'),
('ai.tier_economy',  'teacher_pro_plus', 'on'),
('ai.tier_economy',  'teacher_max',      'on'),
('ai.tier_economy',  'school_annual',    'on'),
('ai.tier_balanced', 'free',             'off'),
('ai.tier_balanced', 'teacher_pro',      'on'),
('ai.tier_balanced', 'teacher_pro_plus', 'on'),
('ai.tier_balanced', 'teacher_max',      'on'),
('ai.tier_balanced', 'school_annual',    'on'),
('ai.tier_advanced', 'free',             'off'),
('ai.tier_advanced', 'teacher_pro',      'off'),
('ai.tier_advanced', 'teacher_pro_plus', 'on'),
('ai.tier_advanced', 'teacher_max',      'on'),
('ai.tier_advanced', 'school_annual',    'on'),
('ai.tier_max',      'free',             'off'),
('ai.tier_max',      'teacher_pro',      'off'),
('ai.tier_max',      'teacher_pro_plus', 'off'),
('ai.tier_max',      'teacher_max',      'on'),
('ai.tier_max',      'school_annual',    'off')
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT seed."plan_key", fd."id", seed."state"
FROM state_seed seed
JOIN "feature_definition" fd ON fd."key" = seed."feature_key"
ON CONFLICT ("plan_key", "feature_id") DO NOTHING;

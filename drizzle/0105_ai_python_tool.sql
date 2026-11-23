ALTER TABLE "ai_tool_price" DROP CONSTRAINT IF EXISTS "ai_tool_price_unit_ck";
--> statement-breakpoint
ALTER TABLE "ai_tool_price"
ADD CONSTRAINT "ai_tool_price_unit_ck"
CHECK ("unit" IN ('call', 'megabyte', 'thousand_tokens', 'second'));
--> statement-breakpoint
INSERT INTO "ai_tool_price" ("tool_key", "unit", "price_micro", "currency", "effective_from")
SELECT 'python_exec', 'second', 80, 'USD', now()
WHERE NOT EXISTS (
SELECT 1 FROM "ai_tool_price"
WHERE "tool_key" = 'python_exec' AND "effective_to" IS NULL
);
--> statement-breakpoint
INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES ('ai.python', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 199)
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
('ai.python', 'free',             'off'),
('ai.python', 'teacher_pro',      'on'),
('ai.python', 'teacher_pro_plus', 'on'),
('ai.python', 'teacher_max',      'on'),
('ai.python', 'school_annual',    'on')
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT seed."plan_key", fd."id", seed."state"
FROM state_seed seed
JOIN "feature_definition" fd ON fd."key" = seed."feature_key"
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = NULL,
"number_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
INSERT INTO "school_subscription_feature_entitlement" (
"subscription_id", "feature_id", "state", "limit_value", "number_value", "config"
)
SELECT s."id", fd."id", pfe."state", pfe."limit_value", pfe."number_value", pfe."config"
FROM "subscription" s
JOIN "feature_definition" fd ON fd."key" = 'ai.python'
JOIN "plan_feature_entitlement" pfe
ON pfe."plan_key" = 'school_annual' AND pfe."feature_id" = fd."id"
WHERE s."plan"::text = 'school_annual' AND s."school_id" IS NOT NULL
ON CONFLICT ("subscription_id", "feature_id") DO NOTHING;

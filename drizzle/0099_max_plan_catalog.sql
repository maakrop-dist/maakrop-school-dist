INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES
('ai.assistant', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 190)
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
WITH values_to_seed("plan_key", "state") AS (
VALUES
('free', 'off'),
('teacher_pro', 'off'),
('teacher_pro_plus', 'off'),
('teacher_max', 'soon'),
('school_annual', 'off')
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT seed."plan_key", fd."id", seed."state"
FROM values_to_seed seed
JOIN "feature_definition" fd ON fd."key" = 'ai.assistant'
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = NULL,
"number_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state", "limit_value", "number_value", "config")
SELECT 'teacher_max', pfe."feature_id", pfe."state", pfe."limit_value", pfe."number_value", pfe."config"
FROM "plan_feature_entitlement" pfe
WHERE pfe."plan_key" = 'teacher_pro_plus'
ON CONFLICT ("plan_key", "feature_id") DO NOTHING;
--> statement-breakpoint
UPDATE "plan_feature_entitlement" pfe
SET "limit_value" = NULL, "updated_at" = now()
FROM "feature_definition" fd
WHERE fd."id" = pfe."feature_id"
AND pfe."plan_key" = 'teacher_max'
AND fd."value_type" = 'quota'
AND fd."key" <> 'portfolio.storage_bytes';
--> statement-breakpoint
UPDATE "plan_feature_entitlement" pfe
SET "limit_value" = 107374182400, "updated_at" = now()
FROM "feature_definition" fd
WHERE fd."id" = pfe."feature_id"
AND pfe."plan_key" = 'teacher_max'
AND fd."key" = 'portfolio.storage_bytes';
--> statement-breakpoint
UPDATE "plan_feature_entitlement" pfe
SET "number_value" = NULL, "updated_at" = now()
FROM "feature_definition" fd
WHERE fd."id" = pfe."feature_id"
AND pfe."plan_key" = 'teacher_max'
AND fd."value_type" = 'number';
--> statement-breakpoint
INSERT INTO "plan_catalog" ("plan", "price_month_thb", "price_year_thb", "promo_month_thb", "promo_year_thb")
VALUES ('teacher_max', 750, 7500, 650, 5000)
ON CONFLICT ("plan") DO NOTHING;

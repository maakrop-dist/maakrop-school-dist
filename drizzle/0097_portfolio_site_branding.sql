ALTER TABLE "teacher_portfolio_site"
ADD COLUMN IF NOT EXISTS "hide_branding" boolean NOT NULL DEFAULT false;
--> statement-breakpoint
INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES
('portfolio.no_branding', 'documents', 'state', NULL, 'watermark', '["personal", "school"]'::jsonb, 425)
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
WITH values_to_seed("plan_key", "feature_key", "state") AS (
VALUES
('free', 'portfolio.no_branding', 'off'),
('teacher_pro', 'portfolio.no_branding', 'on'),
('teacher_pro_plus', 'portfolio.no_branding', 'on'),
('school_annual', 'portfolio.no_branding', 'on')
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT seed."plan_key", fd."id", seed."state"
FROM values_to_seed seed
JOIN "feature_definition" fd ON fd."key" = seed."feature_key"
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = NULL,
"number_value" = NULL,
"updated_at" = now();

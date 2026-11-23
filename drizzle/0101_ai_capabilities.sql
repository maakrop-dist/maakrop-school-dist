INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES
('ai.credits_per_period', 'teaching', 'quota',  'credits', 'hard', '["personal", "school"]'::jsonb, 191),
('ai.credits_per_day',    'teaching', 'quota',  'credits', 'hard', '["personal", "school"]'::jsonb, 192),
('ai.credits_per_run',    'teaching', 'number', NULL,      'hard', '["personal", "school"]'::jsonb, 193),
('ai.tier_balanced',      'teaching', 'state',  NULL,      'hard', '["personal", "school"]'::jsonb, 194),
('ai.tier_advanced',      'teaching', 'state',  NULL,      'hard', '["personal", "school"]'::jsonb, 195),
('ai.web_search_per_run', 'teaching', 'number', NULL,      'hard', '["personal", "school"]'::jsonb, 196),
('ai.attachments_per_run','teaching', 'number', NULL,      'hard', '["personal", "school"]'::jsonb, 197),
('ai.write_actions',      'teaching', 'state',  NULL,      'hard', '["personal", "school"]'::jsonb, 198)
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
WITH quota_seed("feature_key", "plan_key", "limit_value") AS (
VALUES
('ai.credits_per_period', 'free',             2000),
('ai.credits_per_period', 'teacher_pro',     20000),
('ai.credits_per_period', 'teacher_pro_plus', 60000),
('ai.credits_per_period', 'teacher_max',    300000),
('ai.credits_per_period', 'school_annual',   60000),
('ai.credits_per_day',    'free',              500),
('ai.credits_per_day',    'teacher_pro',      3000),
('ai.credits_per_day',    'teacher_pro_plus',  8000),
('ai.credits_per_day',    'teacher_max',     30000),
('ai.credits_per_day',    'school_annual',    8000)
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state", "limit_value")
SELECT seed."plan_key", fd."id", 'on', seed."limit_value"
FROM quota_seed seed
JOIN "feature_definition" fd ON fd."key" = seed."feature_key"
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = EXCLUDED."limit_value",
"number_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
WITH number_seed("feature_key", "plan_key", "number_value") AS (
VALUES
('ai.credits_per_run',     'free',              1000),
('ai.credits_per_run',     'teacher_pro',       3000),
('ai.credits_per_run',     'teacher_pro_plus',  6000),
('ai.credits_per_run',     'teacher_max',      15000),
('ai.credits_per_run',     'school_annual',     6000),
('ai.web_search_per_run',  'free',                 1),
('ai.web_search_per_run',  'teacher_pro',          3),
('ai.web_search_per_run',  'teacher_pro_plus',     5),
('ai.web_search_per_run',  'teacher_max',         10),
('ai.web_search_per_run',  'school_annual',        5),
('ai.attachments_per_run', 'free',                 1),
('ai.attachments_per_run', 'teacher_pro',          3),
('ai.attachments_per_run', 'teacher_pro_plus',     5),
('ai.attachments_per_run', 'teacher_max',         10),
('ai.attachments_per_run', 'school_annual',        5)
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state", "number_value")
SELECT seed."plan_key", fd."id", 'on', seed."number_value"
FROM number_seed seed
JOIN "feature_definition" fd ON fd."key" = seed."feature_key"
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"number_value" = EXCLUDED."number_value",
"limit_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
WITH state_seed("feature_key", "plan_key", "state") AS (
VALUES
('ai.tier_balanced',  'free',             'off'),
('ai.tier_balanced',  'teacher_pro',      'on'),
('ai.tier_balanced',  'teacher_pro_plus', 'on'),
('ai.tier_balanced',  'teacher_max',      'on'),
('ai.tier_balanced',  'school_annual',    'on'),
('ai.tier_advanced',  'free',             'off'),
('ai.tier_advanced',  'teacher_pro',      'off'),
('ai.tier_advanced',  'teacher_pro_plus', 'on'),
('ai.tier_advanced',  'teacher_max',      'on'),
('ai.tier_advanced',  'school_annual',    'on'),
('ai.write_actions',  'free',             'off'),
('ai.write_actions',  'teacher_pro',      'on'),
('ai.write_actions',  'teacher_pro_plus', 'on'),
('ai.write_actions',  'teacher_max',      'on'),
('ai.write_actions',  'school_annual',    'on')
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

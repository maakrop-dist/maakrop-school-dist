INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exam_reactions', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 213)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state)
SELECT profile.plan_key, fd.id, COALESCE(delivery.state, 'off')
FROM feature_definition fd
CROSS JOIN (VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus'), ('teacher_max'), ('school_annual')) AS profile(plan_key)
LEFT JOIN plan_feature_entitlement delivery
ON delivery.plan_key = profile.plan_key
AND delivery.feature_id = (SELECT id FROM feature_definition WHERE key = 'grading.exam_delivery')
WHERE fd.key = 'grading.exam_reactions'
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state)
SELECT existing.subscription_id, fd.id, COALESCE(delivery.state, 'off')
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
LEFT JOIN school_subscription_feature_entitlement delivery
ON delivery.subscription_id = existing.subscription_id
AND delivery.feature_id = (SELECT id FROM feature_definition WHERE key = 'grading.exam_delivery')
WHERE fd.key = 'grading.exam_reactions'
ON CONFLICT (subscription_id, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exams_max', 'grading', 'quota', 'create_only', '["personal", "school"]'::jsonb, 204)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state, limit_value)
SELECT profile.plan_key, fd.id, 'on', profile.limit_value
FROM feature_definition fd
CROSS JOIN (
VALUES ('free', 2), ('teacher_pro', NULL::integer), ('teacher_pro_plus', NULL::integer), ('teacher_max', NULL::integer), ('school_annual', NULL::integer)
) AS profile(plan_key, limit_value)
WHERE fd.key = 'grading.exams_max'
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state, limit_value)
SELECT existing.subscription_id, fd.id, 'on', NULL
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key = 'grading.exams_max'
ON CONFLICT (subscription_id, feature_id) DO NOTHING;
--> statement-breakpoint
ALTER TABLE exam_theme ADD COLUMN builtin_key text;
--> statement-breakpoint
ALTER TABLE exam_theme ADD CONSTRAINT exam_theme_builtin_key_uq UNIQUE (builtin_key);
--> statement-breakpoint
ALTER TABLE exam_theme ADD CONSTRAINT exam_theme_builtin_key_ck CHECK (builtin_key IS NULL OR builtin_key = key);
--> statement-breakpoint
ALTER TABLE exam_theme DROP CONSTRAINT exam_theme_published_release_ck;
--> statement-breakpoint
ALTER TABLE exam_theme ADD CONSTRAINT exam_theme_published_release_ck CHECK (
status <> 'published' OR current_release_id IS NOT NULL OR builtin_key IS NOT NULL);
--> statement-breakpoint
ALTER TABLE exam_theme ADD CONSTRAINT exam_theme_builtin_no_release_ck CHECK (builtin_key IS NULL OR current_release_id IS NULL);
--> statement-breakpoint
INSERT INTO exam_theme (id, key, builtin_key, name, status, access, sort_order)
VALUES
('019a2b3c-0000-7000-8000-000000000201', 'golden-quest', 'golden-quest', '{"th": "ภารกิจทองคำ", "en": "Golden Quest"}'::jsonb, 'published', 'premium', -40),
('019a2b3c-0000-7000-8000-000000000202', 'flower-garden', 'flower-garden', '{"th": "สวนดอกไม้", "en": "Flower Garden"}'::jsonb, 'published', 'premium', -30),
('019a2b3c-0000-7000-8000-000000000203', 'space', 'space', '{"th": "ผจญภัยอวกาศ", "en": "Space Voyage"}'::jsonb, 'published', 'premium', -20),
('019a2b3c-0000-7000-8000-000000000204', 'maakrop-cat', 'maakrop-cat', '{"th": "แมวมากรอบ", "en": "maakrop Cat"}'::jsonb, 'published', 'free', -10)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
ALTER TABLE exam_delivery DROP CONSTRAINT exam_delivery_reaction_palette_ck;
--> statement-breakpoint
ALTER TABLE exam_delivery ADD CONSTRAINT exam_delivery_reaction_palette_ck CHECK (
reaction_palette IS NULL OR (jsonb_typeof(reaction_palette) = 'array' AND jsonb_array_length(reaction_palette) <= 96));
--> statement-breakpoint
ALTER TABLE sticker DROP CONSTRAINT sticker_object_key_ck;
--> statement-breakpoint
ALTER TABLE sticker ADD CONSTRAINT sticker_object_key_ck CHECK (
object_key IS NULL OR (object_key ~ '^public/exam-stickers/platform/[0-9a-f-]{36}\.webp$' AND mime_type = 'image/webp'
AND width BETWEEN 1 AND 1024 AND height BETWEEN 1 AND 1024 AND byte_size BETWEEN 1 AND 4194304));
--> statement-breakpoint
ALTER TABLE teacher_sticker DROP CONSTRAINT teacher_sticker_size_ck;
--> statement-breakpoint
ALTER TABLE teacher_sticker ADD CONSTRAINT teacher_sticker_size_ck CHECK (byte_size BETWEEN 1 AND 4194304);
--> statement-breakpoint
ALTER TABLE exam_theme_release DROP CONSTRAINT exam_theme_release_files_ck;
--> statement-breakpoint
ALTER TABLE exam_theme_release ADD CONSTRAINT exam_theme_release_files_ck CHECK (file_count BETWEEN 0 AND 200);
--> statement-breakpoint
ALTER TABLE exam_theme_release DROP CONSTRAINT exam_theme_release_bytes_ck;
--> statement-breakpoint
ALTER TABLE exam_theme_release ADD CONSTRAINT exam_theme_release_bytes_ck CHECK (byte_total BETWEEN 0 AND 10485760);

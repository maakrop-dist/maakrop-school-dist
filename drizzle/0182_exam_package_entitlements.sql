INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES
('grading.exam_delivery', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 206),
('grading.exam_external_import', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 207),
('grading.exam_grading', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 208),
('grading.exam_ai_grading', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 209),
('grading.exam_score_sync', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 210)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state)
SELECT profile.plan_key, fd.id, 'off'
FROM feature_definition fd
CROSS JOIN (VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus'), ('teacher_max'), ('school_annual')) AS profile(plan_key)
WHERE fd.key IN (
'grading.exam_delivery', 'grading.exam_external_import', 'grading.exam_grading',
'grading.exam_ai_grading', 'grading.exam_score_sync'
)
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state)
SELECT existing.subscription_id, fd.id, 'off'
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key IN (
'grading.exams', 'grading.exam_delivery', 'grading.exam_external_import',
'grading.exam_grading', 'grading.exam_ai_grading', 'grading.exam_score_sync'
)
ON CONFLICT (subscription_id, feature_id) DO NOTHING;

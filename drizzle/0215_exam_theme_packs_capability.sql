INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exam_theme_packs', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 211)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state)
SELECT profile.plan_key, fd.id, profile.state
FROM feature_definition fd
CROSS JOIN (
VALUES ('free', 'off'), ('teacher_pro', 'on'), ('teacher_pro_plus', 'on'), ('teacher_max', 'on'), ('school_annual', 'on')
) AS profile(plan_key, state)
WHERE fd.key = 'grading.exam_theme_packs'
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state)
SELECT existing.subscription_id, fd.id, 'off'
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key = 'grading.exam_theme_packs'
ON CONFLICT (subscription_id, feature_id) DO NOTHING;

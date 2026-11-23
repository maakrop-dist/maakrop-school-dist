INSERT INTO feature_definition (key, category, value_type, unit_key, restriction_mode, scopes, sort_order)
VALUES
('omr.sheets_max', 'grading', 'quota', 'items', 'create_only', '["personal"]'::jsonb, 411),
('omr.scans_per_assessment', 'grading', 'quota', 'items', 'create_only', '["personal"]'::jsonb, 412),
('teaching.activities_per_term', 'teaching', 'quota', 'items', 'create_only', '["personal", "school"]'::jsonb, 151),
('class_fund.funds_max', 'student_care', 'quota', 'items', 'create_only', '["personal"]'::jsonb, 521),
('class_fund.collections_per_term', 'student_care', 'quota', 'items', 'create_only', '["personal"]'::jsonb, 522),
('certificates.templates_max', 'documents', 'quota', 'items', 'create_only', '["personal"]'::jsonb, 381)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state, limit_value, config)
SELECT p.plan_key, fd.id, 'on',
CASE p.plan_key WHEN 'free' THEN 0 WHEN 'teacher_pro' THEN q.pro
WHEN 'teacher_pro_plus' THEN q.pro_plus WHEN 'teacher_max' THEN NULL
WHEN 'school_annual' THEN CASE WHEN q.school_supported THEN NULL ELSE 0 END END,
jsonb_build_object('usagePolicy', jsonb_build_object('version', 1,
'gate', CASE WHEN p.plan_key = 'school_annual' AND NOT q.school_supported THEN 'off' ELSE 'on' END,
'quotaEnabled', true))
FROM (VALUES
('omr.sheets_max', 50, 200, false),
('omr.scans_per_assessment', 60, 200, false),
('teaching.activities_per_term', 20, 100, true),
('class_fund.funds_max', 3, 10, false),
('class_fund.collections_per_term', 30, 100, false),
('certificates.templates_max', 10, 50, false)
) AS q(key, pro, pro_plus, school_supported)
JOIN feature_definition fd ON fd.key = q.key
CROSS JOIN (VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus'), ('teacher_max'), ('school_annual')) p(plan_key)
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state, limit_value, config)
SELECT existing.subscription_id, fd.id, 'on',
CASE WHEN fd.key = 'teaching.activities_per_term' THEN NULL ELSE 0 END,
jsonb_build_object('usagePolicy', jsonb_build_object('version', 1,
'gate', CASE WHEN fd.key = 'teaching.activities_per_term' THEN 'on' ELSE 'off' END,
'quotaEnabled', true))
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) existing
CROSS JOIN feature_definition fd
WHERE fd.key IN ('omr.sheets_max', 'omr.scans_per_assessment', 'teaching.activities_per_term', 'class_fund.funds_max', 'class_fund.collections_per_term', 'certificates.templates_max')
ON CONFLICT (subscription_id, feature_id) DO NOTHING;

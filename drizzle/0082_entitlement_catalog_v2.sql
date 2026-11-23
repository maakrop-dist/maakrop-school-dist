CREATE TABLE "feature_definition" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"key" text NOT NULL,
"category" text NOT NULL,
"value_type" text NOT NULL,
"unit_key" text,
"restriction_mode" text NOT NULL,
"scopes" jsonb NOT NULL,
"active" boolean DEFAULT true NOT NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "feature_definition_key_unique" UNIQUE("key"),
CONSTRAINT "feature_definition_value_type_chk" CHECK ("value_type" IN ('state','quota','number')),
CONSTRAINT "feature_definition_restriction_mode_chk" CHECK ("restriction_mode" IN ('hard','create_only','read_only','watermark','wind_down'))
);
--> statement-breakpoint
CREATE INDEX "feature_definition_category_sort_idx" ON "feature_definition" ("category","sort_order");
--> statement-breakpoint
CREATE TABLE "plan_feature_entitlement" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"plan_key" text NOT NULL,
"feature_id" uuid NOT NULL REFERENCES "feature_definition"("id") ON DELETE CASCADE,
"state" text,
"limit_value" integer,
"number_value" integer,
"config" jsonb,
"updated_by_account_id" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "plan_feature_entitlement_state_chk" CHECK ("state" IS NULL OR "state" IN ('on','off','soon')),
CONSTRAINT "plan_feature_entitlement_limit_chk" CHECK ("limit_value" IS NULL OR "limit_value" >= 0),
CONSTRAINT "plan_feature_entitlement_number_chk" CHECK ("number_value" IS NULL OR "number_value" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "plan_feature_entitlement_plan_feature_uq" ON "plan_feature_entitlement" ("plan_key","feature_id");
--> statement-breakpoint
CREATE INDEX "plan_feature_entitlement_plan_idx" ON "plan_feature_entitlement" ("plan_key");
--> statement-breakpoint
CREATE INDEX "plan_feature_entitlement_feature_idx" ON "plan_feature_entitlement" ("feature_id");
--> statement-breakpoint
GRANT SELECT ON "feature_definition", "plan_feature_entitlement" TO app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON "feature_definition", "plan_feature_entitlement" FROM app_rls;
--> statement-breakpoint
INSERT INTO "feature_definition" ("key","category","value_type","unit_key","restriction_mode","scopes","sort_order")
VALUES
('structure.terms', 'structure', 'state', NULL, 'create_only', '["personal"]'::jsonb, 10),
('structure.cohorts', 'structure', 'state', NULL, 'create_only', '["personal", "school"]'::jsonb, 20),
('structure.classrooms', 'structure', 'quota', 'rooms', 'create_only', '["personal", "school"]'::jsonb, 30),
('structure.students', 'structure', 'quota', 'students', 'create_only', '["personal", "school"]'::jsonb, 40),
('structure.subjects', 'structure', 'quota', 'subjects', 'create_only', '["personal", "school"]'::jsonb, 50),
('structure.imports', 'structure', 'state', NULL, 'create_only', '["personal", "school"]'::jsonb, 60),
('structure.teaching_assignments', 'structure', 'state', NULL, 'create_only', '["personal", "school"]'::jsonb, 70),
('teaching.overview', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 100),
('teaching.timetable', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 110),
('teaching.attendance', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 120),
('teaching.attendance_history', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 130),
('teaching.attendance_stats', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 140),
('teaching.activities', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 150),
('teaching.advisory', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 160),
('teaching.leave', 'teaching', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 170),
('teaching.classroom_tools', 'teaching', 'state', NULL, 'hard', '["personal"]'::jsonb, 180),
('grading.scores', 'grading', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 200),
('grading.assessments_per_room', 'grading', 'quota', 'items', 'create_only', '["personal", "school"]'::jsonb, 210),
('grading.bulk_score', 'grading', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 220),
('grading.formula_canvas', 'grading', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 230),
('grading.deep_stats', 'grading', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 240),
('grading.evaluations', 'grading', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 250),
('grading.grade_cutoff', 'grading', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 260),
('grading.score_policy', 'grading', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 270),
('grading.templates', 'grading', 'quota', 'templates', 'create_only', '["personal", "school"]'::jsonb, 280),
('grading.copy_targets', 'grading', 'quota', 'targets', 'create_only', '["personal", "school"]'::jsonb, 290),
('export.csv', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 300),
('export.excel', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 310),
('export.pdf', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 320),
('export.docx', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 330),
('documents.official_forms', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 340),
('documents.templates', 'documents', 'state', NULL, 'hard', '["personal"]'::jsonb, 350),
('documents.qr_print', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 360),
('documents.cloud_export', 'documents', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 370),
('certificates.core', 'documents', 'state', NULL, 'read_only', '["personal"]'::jsonb, 380),
('certificates.no_watermark', 'documents', 'state', NULL, 'watermark', '["personal"]'::jsonb, 390),
('omr.scan', 'grading', 'state', NULL, 'hard', '["personal"]'::jsonb, 400),
('omr.archive_days', 'documents', 'number', 'days', 'read_only', '["personal"]'::jsonb, 410),
('home_visit.core', 'student_care', 'state', NULL, 'read_only', '["personal"]'::jsonb, 500),
('savings.core', 'student_care', 'state', NULL, 'wind_down', '["personal"]'::jsonb, 510),
('class_fund.core', 'student_care', 'state', NULL, 'wind_down', '["personal"]'::jsonb, 520),
('portal.student', 'engagement', 'state', NULL, 'read_only', '["portal"]'::jsonb, 600),
('portal.parent', 'engagement', 'state', NULL, 'read_only', '["portal"]'::jsonb, 610),
('portal.visibility', 'engagement', 'state', NULL, 'read_only', '["personal", "school", "portal"]'::jsonb, 620),
('engagement.notifications', 'engagement', 'state', NULL, 'read_only', '["personal", "school", "portal"]'::jsonb, 630),
('engagement.gamification', 'engagement', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 640),
('appearance.premium_themes', 'engagement', 'state', NULL, 'hard', '["personal", "school", "portal"]'::jsonb, 650),
('appearance.card_decor', 'engagement', 'state', NULL, 'hard', '["personal"]'::jsonb, 660),
('materials.core', 'engagement', 'state', NULL, 'read_only', '["personal"]'::jsonb, 670),
('community.core', 'engagement', 'state', NULL, 'read_only', '["personal", "school", "portal"]'::jsonb, 680),
('settings.teaching', 'settings', 'state', NULL, 'read_only', '["personal"]'::jsonb, 700),
('settings.periods', 'settings', 'state', NULL, 'read_only', '["personal"]'::jsonb, 710),
('settings.holidays', 'settings', 'state', NULL, 'read_only', '["personal"]'::jsonb, 720),
('settings.leave_reasons', 'settings', 'state', NULL, 'read_only', '["personal"]'::jsonb, 730),
('settings.appearance', 'settings', 'state', NULL, 'read_only', '["personal", "school", "portal"]'::jsonb, 740),
('help.core', 'support', 'state', NULL, 'read_only', '["personal", "school", "portal"]'::jsonb, 800),
('support.core', 'support', 'state', NULL, 'read_only', '["personal", "school", "portal"]'::jsonb, 810),
('support.priority', 'support', 'state', NULL, 'hard', '["personal", "school", "portal"]'::jsonb, 820),
('profile.pro_badge', 'support', 'state', NULL, 'hard', '["personal", "school", "portal"]'::jsonb, 830),
('school.forms', 'school', 'state', NULL, 'read_only', '["school"]'::jsonb, 900)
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
WITH state_seed("key","legacy_key","free_default","pro_default","plus_default") AS (
VALUES
('structure.terms', NULL, 'on', 'on', 'on'),
('structure.cohorts', NULL, 'on', 'on', 'on'),
('structure.imports', NULL, 'on', 'on', 'on'),
('structure.teaching_assignments', NULL, 'on', 'on', 'on'),
('teaching.overview', NULL, 'on', 'on', 'on'),
('teaching.timetable', NULL, 'on', 'on', 'on'),
('teaching.attendance', NULL, 'on', 'on', 'on'),
('teaching.attendance_history', NULL, 'on', 'on', 'on'),
('teaching.attendance_stats', NULL, 'on', 'on', 'on'),
('teaching.activities', NULL, 'on', 'on', 'on'),
('teaching.advisory', NULL, 'on', 'on', 'on'),
('teaching.leave', NULL, 'on', 'on', 'on'),
('teaching.classroom_tools', NULL, 'on', 'on', 'on'),
('grading.scores', NULL, 'on', 'on', 'on'),
('grading.bulk_score', 'bulkScore', 'off', 'on', 'on'),
('grading.formula_canvas', 'formulaCanvas', 'off', 'on', 'on'),
('grading.deep_stats', 'deepStats', 'off', 'on', 'on'),
('grading.evaluations', NULL, 'on', 'on', 'on'),
('grading.grade_cutoff', NULL, 'on', 'on', 'on'),
('grading.score_policy', NULL, 'on', 'on', 'on'),
('export.csv', NULL, 'on', 'on', 'on'),
('export.excel', 'excel', 'off', 'on', 'on'),
('export.pdf', 'pdf', 'off', 'off', 'on'),
('export.docx', 'docx', 'off', 'off', 'on'),
('documents.official_forms', 'officialForms', 'off', 'off', 'on'),
('documents.templates', NULL, 'off', 'off', 'on'),
('documents.qr_print', NULL, 'on', 'on', 'on'),
('documents.cloud_export', 'cloudExport', 'off', 'off', 'soon'),
('certificates.core', NULL, 'on', 'on', 'on'),
('certificates.no_watermark', 'certificates', 'off', 'on', 'on'),
('omr.scan', 'omr', 'off', 'on', 'on'),
('home_visit.core', 'homevisit', 'off', 'on', 'on'),
('savings.core', 'savings', 'off', 'on', 'on'),
('class_fund.core', 'classFund', 'off', 'on', 'on'),
('portal.student', NULL, 'on', 'on', 'on'),
('portal.parent', NULL, 'on', 'on', 'on'),
('portal.visibility', NULL, 'on', 'on', 'on'),
('engagement.notifications', NULL, 'on', 'on', 'on'),
('engagement.gamification', NULL, 'on', 'on', 'on'),
('appearance.premium_themes', 'premiumThemesAll', 'off', 'on', 'on'),
('appearance.card_decor', 'cardDecor', 'off', 'on', 'on'),
('materials.core', NULL, 'on', 'on', 'on'),
('community.core', NULL, 'on', 'on', 'on'),
('settings.teaching', NULL, 'on', 'on', 'on'),
('settings.periods', NULL, 'on', 'on', 'on'),
('settings.holidays', NULL, 'on', 'on', 'on'),
('settings.leave_reasons', NULL, 'on', 'on', 'on'),
('settings.appearance', NULL, 'on', 'on', 'on'),
('help.core', NULL, 'on', 'on', 'on'),
('support.core', NULL, 'on', 'on', 'on'),
('support.priority', 'prioritySupport', 'off', 'off', 'on'),
('profile.pro_badge', 'proBadge', 'off', 'off', 'on'),
('school.forms', NULL, 'off', 'off', 'off')
),
profiles("plan_key") AS (
VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus')
),
effective AS (
SELECT
p.plan_key,
s.key,
CASE
WHEN s.legacy_key IS NOT NULL
AND pc.features IS NOT NULL
AND pc.features ? s.legacy_key
THEN CASE pc.features ->> s.legacy_key
WHEN 'true' THEN 'on'
WHEN 'soon' THEN 'soon'
ELSE 'off'
END
WHEN p.plan_key = 'free' THEN s.free_default
WHEN p.plan_key = 'teacher_pro' THEN s.pro_default
ELSE s.plus_default
END AS state
FROM profiles p
CROSS JOIN state_seed s
LEFT JOIN plan_catalog pc ON pc.plan = p.plan_key
)
INSERT INTO plan_feature_entitlement ("plan_key","feature_id","state")
SELECT e.plan_key, fd.id, e.state
FROM effective e
JOIN feature_definition fd ON fd.key = e.key
ON CONFLICT ("plan_key","feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = NULL,
"number_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
WITH quota_seed("key","legacy_cap","free_default","pro_default","plus_default") AS (
VALUES
('structure.classrooms', 'classrooms', 2::integer, NULL::integer, NULL::integer),
('structure.students', 'students', 60::integer, NULL::integer, NULL::integer),
('structure.subjects', 'subjects', 8::integer, NULL::integer, NULL::integer),
('grading.assessments_per_room', 'assessmentsPerRoom', 30::integer, NULL::integer, NULL::integer),
('grading.templates', 'templates', 3::integer, NULL::integer, NULL::integer),
('grading.copy_targets', 'copyTargets', 1::integer, NULL::integer, NULL::integer)
),
profiles("plan_key") AS (
VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus')
),
effective AS (
SELECT
p.plan_key,
q.key,
CASE
WHEN pc.caps IS NOT NULL AND pc.caps ? q.legacy_cap THEN
CASE
WHEN jsonb_typeof(pc.caps -> q.legacy_cap) = 'null' THEN NULL
ELSE GREATEST(0, (pc.caps ->> q.legacy_cap)::integer)
END
WHEN p.plan_key = 'free' THEN q.free_default
WHEN p.plan_key = 'teacher_pro' THEN q.pro_default
ELSE q.plus_default
END AS limit_value
FROM profiles p
CROSS JOIN quota_seed q
LEFT JOIN plan_catalog pc ON pc.plan = p.plan_key
)
INSERT INTO plan_feature_entitlement ("plan_key","feature_id","limit_value")
SELECT e.plan_key, fd.id, e.limit_value
FROM effective e
JOIN feature_definition fd ON fd.key = e.key
ON CONFLICT ("plan_key","feature_id") DO UPDATE SET
"state" = NULL,
"limit_value" = EXCLUDED."limit_value",
"number_value" = NULL,
"updated_at" = now();
--> statement-breakpoint
WITH profiles("plan_key","omr_default","archive_default") AS (
VALUES
('free','off','off'),
('teacher_pro','on','off'),
('teacher_pro_plus','on','on')
),
resolved AS (
SELECT
p.plan_key,
CASE
WHEN pc.features IS NOT NULL AND pc.features ? 'omr'
THEN CASE pc.features ->> 'omr' WHEN 'true' THEN 'on' WHEN 'soon' THEN 'soon' ELSE 'off' END
ELSE p.omr_default
END AS omr_state,
CASE
WHEN pc.features IS NOT NULL AND pc.features ? 'omrArchive'
THEN CASE pc.features ->> 'omrArchive' WHEN 'true' THEN 'on' WHEN 'soon' THEN 'soon' ELSE 'off' END
ELSE p.archive_default
END AS archive_state
FROM profiles p
LEFT JOIN plan_catalog pc ON pc.plan = p.plan_key
)
INSERT INTO plan_feature_entitlement ("plan_key","feature_id","number_value")
SELECT
r.plan_key,
fd.id,
CASE WHEN r.archive_state = 'on' THEN NULL WHEN r.omr_state = 'on' THEN 30 ELSE 0 END
FROM resolved r
JOIN feature_definition fd ON fd.key = 'omr.archive_days'
ON CONFLICT ("plan_key","feature_id") DO UPDATE SET
"state" = NULL,
"limit_value" = NULL,
"number_value" = EXCLUDED."number_value",
"updated_at" = now();
--> statement-breakpoint
INSERT INTO plan_feature_entitlement
("plan_key","feature_id","state","limit_value","number_value","config")
SELECT
'school_annual', "feature_id", "state", "limit_value", "number_value", "config"
FROM plan_feature_entitlement
WHERE "plan_key" = 'teacher_pro_plus'
ON CONFLICT ("plan_key","feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = EXCLUDED."limit_value",
"number_value" = EXCLUDED."number_value",
"config" = EXCLUDED."config",
"updated_at" = now();
--> statement-breakpoint
UPDATE plan_feature_entitlement pfe
SET "state" = 'on', "updated_at" = now()
FROM feature_definition fd
WHERE pfe.feature_id = fd.id
AND pfe.plan_key = 'school_annual'
AND fd.key = 'school.forms';

ALTER TYPE submission_ref_type ADD VALUE IF NOT EXISTS 'evaluation';
--> statement-breakpoint
DO $$ BEGIN CREATE TYPE evaluation_kind AS ENUM ('characteristics', 'reading_thinking_writing', 'competencies');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
--> statement-breakpoint
DO $$ BEGIN CREATE TYPE evaluation_grade_band AS ENUM ('all', 'p1_3', 'p4_6', 'm1_3', 'm4_6');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
--> statement-breakpoint
DO $$ BEGIN CREATE TYPE evaluation_aggregation AS ENUM ('mode', 'mean', 'sum_range', 'percentage', 'manual');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
--> statement-breakpoint
DO $$ BEGIN CREATE TYPE evaluation_tie_break AS ENUM ('lower', 'latest', 'manual');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
--> statement-breakpoint
DO $$ BEGIN CREATE TYPE document_export_job_status AS ENUM ('queued', 'running', 'succeeded', 'failed');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
--> statement-breakpoint
CREATE TABLE evaluation_profile (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
workspace_id uuid REFERENCES workspace(id) ON DELETE CASCADE,
school_id uuid REFERENCES school(id) ON DELETE CASCADE,
curriculum_code text DEFAULT 'core_2551' NOT NULL,
primary_1_3_confirmed_at timestamptz,
confirmed_by uuid REFERENCES account(id),
allow_teacher_override boolean DEFAULT false NOT NULL,
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT evaluation_profile_scope_ck CHECK (num_nonnulls(workspace_id, school_id) = 1),
CONSTRAINT evaluation_profile_curriculum_ck CHECK (curriculum_code IN ('core_2551', 'primary_2568', 'custom')),
CONSTRAINT evaluation_profile_confirmation_ck CHECK (num_nonnulls(primary_1_3_confirmed_at, confirmed_by) IN (0, 2))
);
--> statement-breakpoint
CREATE UNIQUE INDEX evaluation_profile_workspace_uq ON evaluation_profile(workspace_id) WHERE workspace_id IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX evaluation_profile_school_uq ON evaluation_profile(school_id) WHERE school_id IS NOT NULL;
--> statement-breakpoint
CREATE TABLE evaluation_template (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
workspace_id uuid REFERENCES workspace(id) ON DELETE CASCADE,
school_id uuid REFERENCES school(id) ON DELETE CASCADE,
kind evaluation_kind NOT NULL,
name_th text NOT NULL,
name_en text,
curriculum_code text DEFAULT 'core_2551' NOT NULL,
revision integer DEFAULT 1 NOT NULL,
is_active boolean DEFAULT true NOT NULL,
scale jsonb NOT NULL,
aggregation_method evaluation_aggregation DEFAULT 'mode' NOT NULL,
aggregation_config jsonb DEFAULT '{}'::jsonb NOT NULL,
tie_break_rule evaluation_tie_break DEFAULT 'lower' NOT NULL,
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT evaluation_template_scope_ck CHECK (num_nonnulls(workspace_id, school_id) = 1),
CONSTRAINT evaluation_template_curriculum_ck CHECK (curriculum_code IN ('core_2551', 'primary_2568', 'custom')),
CONSTRAINT evaluation_template_revision_ck CHECK (revision > 0),
CONSTRAINT evaluation_template_scale_ck CHECK (jsonb_typeof(scale) = 'array' AND jsonb_array_length(scale) > 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX evaluation_template_workspace_active_uq ON evaluation_template(workspace_id, kind) WHERE workspace_id IS NOT NULL AND is_active;
--> statement-breakpoint
CREATE UNIQUE INDEX evaluation_template_school_active_uq ON evaluation_template(school_id, kind) WHERE school_id IS NOT NULL AND is_active;
--> statement-breakpoint
CREATE INDEX evaluation_template_workspace_idx ON evaluation_template(workspace_id, kind);
--> statement-breakpoint
CREATE INDEX evaluation_template_school_idx ON evaluation_template(school_id, kind);
--> statement-breakpoint
CREATE TABLE evaluation_template_item (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
template_id uuid NOT NULL REFERENCES evaluation_template(id) ON DELETE CASCADE,
stable_key text NOT NULL,
grade_band evaluation_grade_band DEFAULT 'all' NOT NULL,
title_th text NOT NULL,
title_en text,
description_th text,
description_en text,
position integer DEFAULT 0 NOT NULL,
is_active boolean DEFAULT true NOT NULL,
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT evaluation_template_item_key_uq UNIQUE(template_id, grade_band, stable_key)
);
--> statement-breakpoint
CREATE INDEX evaluation_template_item_order_idx ON evaluation_template_item(template_id, grade_band, position);
--> statement-breakpoint
CREATE TABLE course_evaluation (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
teaching_assignment_id uuid NOT NULL REFERENCES teaching_assignment(id) ON DELETE CASCADE,
template_id uuid NOT NULL REFERENCES evaluation_template(id),
template_revision integer NOT NULL,
kind evaluation_kind NOT NULL,
grade_band evaluation_grade_band NOT NULL,
curriculum_code text NOT NULL,
scale jsonb NOT NULL,
aggregation_method evaluation_aggregation NOT NULL,
aggregation_config jsonb DEFAULT '{}'::jsonb NOT NULL,
tie_break_rule evaluation_tie_break NOT NULL,
created_by uuid NOT NULL REFERENCES account(id),
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT course_evaluation_assignment_kind_uq UNIQUE(teaching_assignment_id, kind),
CONSTRAINT course_evaluation_template_revision_ck CHECK (template_revision > 0),
CONSTRAINT course_evaluation_curriculum_ck CHECK (curriculum_code IN ('core_2551', 'primary_2568', 'custom')),
CONSTRAINT course_evaluation_scale_ck CHECK (jsonb_typeof(scale) = 'array' AND jsonb_array_length(scale) > 0)
);
--> statement-breakpoint
CREATE INDEX course_evaluation_assignment_idx ON course_evaluation(teaching_assignment_id);
--> statement-breakpoint
CREATE TABLE course_evaluation_item (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
course_evaluation_id uuid NOT NULL REFERENCES course_evaluation(id) ON DELETE CASCADE,
source_template_item_id uuid REFERENCES evaluation_template_item(id) ON DELETE SET NULL,
stable_key text NOT NULL,
title_th text NOT NULL,
title_en text,
description_th text,
description_en text,
position integer DEFAULT 0 NOT NULL,
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT course_evaluation_item_key_uq UNIQUE(course_evaluation_id, stable_key),
CONSTRAINT course_evaluation_item_parent_id_uq UNIQUE(course_evaluation_id, id)
);
--> statement-breakpoint
CREATE INDEX course_evaluation_item_order_idx ON course_evaluation_item(course_evaluation_id, position);
--> statement-breakpoint
CREATE TABLE course_evaluation_rating (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
course_evaluation_id uuid NOT NULL REFERENCES course_evaluation(id) ON DELETE CASCADE,
item_id uuid NOT NULL,
student_id uuid NOT NULL REFERENCES student(id),
level_value integer,
evidence_note text,
evaluator_account_id uuid NOT NULL REFERENCES account(id),
assessed_at timestamptz DEFAULT now() NOT NULL,
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT course_evaluation_rating_item_fk FOREIGN KEY(course_evaluation_id, item_id)
REFERENCES course_evaluation_item(course_evaluation_id, id) ON DELETE CASCADE,
CONSTRAINT course_evaluation_rating_cell_uq UNIQUE(course_evaluation_id, item_id, student_id),
CONSTRAINT course_evaluation_rating_level_ck CHECK (level_value IS NULL OR level_value BETWEEN 0 AND 100)
);
--> statement-breakpoint
CREATE INDEX course_evaluation_rating_progress_idx ON course_evaluation_rating(course_evaluation_id, student_id, level_value);
--> statement-breakpoint
CREATE TABLE document_export_job (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
workspace_id uuid REFERENCES workspace(id) ON DELETE CASCADE,
school_id uuid REFERENCES school(id) ON DELETE CASCADE,
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
requested_by uuid NOT NULL REFERENCES account(id),
request_spec jsonb NOT NULL,
status document_export_job_status DEFAULT 'queued' NOT NULL,
progress_done integer DEFAULT 0 NOT NULL,
progress_total integer DEFAULT 0 NOT NULL,
file_s3_key text,
error_code text,
expires_at timestamptz,
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT document_export_job_scope_ck CHECK (num_nonnulls(workspace_id, school_id) = 1),
CONSTRAINT document_export_job_progress_ck CHECK (progress_done >= 0 AND progress_total >= 0 AND progress_done <= progress_total)
);
--> statement-breakpoint
CREATE INDEX document_export_job_owner_status_idx ON document_export_job(workspace_id, school_id, status, created_at);
--> statement-breakpoint
CREATE INDEX document_export_job_expiry_idx ON document_export_job(expires_at);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_evaluation_owner(p_workspace_id uuid, p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT num_nonnulls(p_workspace_id, p_school_id) = 1 AND (
app_can_manage_workspace(p_workspace_id)
OR p_school_id IN (SELECT app_teacher_school_ids())
OR app_can_manage_school(p_school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_evaluation_owner(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_evaluation_owner(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_evaluation_owner(p_workspace_id uuid, p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT num_nonnulls(p_workspace_id, p_school_id) = 1 AND (
app_can_manage_workspace(p_workspace_id) OR app_can_manage_school(p_school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_evaluation_owner(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_evaluation_owner(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_course_evaluation(p_course_evaluation_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM course_evaluation ce
JOIN teaching_assignment ta ON ta.id = ce.teaching_assignment_id
JOIN classroom c ON c.id = ta.classroom_id
WHERE ce.id = p_course_evaluation_id
AND ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND (
c.workspace_id IN (SELECT app_owned_workspace_ids())
OR c.school_id IN (SELECT app_teacher_school_ids())
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_course_evaluation(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_course_evaluation(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_create_course_evaluation(p_teaching_assignment_id uuid, p_template_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
JOIN evaluation_template et ON et.id = p_template_id
WHERE ta.id = p_teaching_assignment_id
AND ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND (c.workspace_id IN (SELECT app_owned_workspace_ids()) OR c.school_id IN (SELECT app_teacher_school_ids()))
AND et.workspace_id IS NOT DISTINCT FROM c.workspace_id
AND et.school_id IS NOT DISTINCT FROM c.school_id
AND et.is_active
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_create_course_evaluation(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_create_course_evaluation(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_course_evaluation_item(p_evaluation_id uuid, p_source_template_item_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT app_can_manage_course_evaluation(p_evaluation_id) AND (
p_source_template_item_id IS NULL OR EXISTS (
SELECT 1 FROM course_evaluation ce
JOIN evaluation_template_item eti ON eti.template_id = ce.template_id
WHERE ce.id = p_evaluation_id AND eti.id = p_source_template_item_id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_course_evaluation_item(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_course_evaluation_item(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_course_evaluation_rating(p_evaluation_id uuid, p_item_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT app_can_manage_course_evaluation(p_evaluation_id) AND EXISTS (
SELECT 1 FROM course_evaluation ce
JOIN teaching_assignment ta ON ta.id = ce.teaching_assignment_id
JOIN course_evaluation_item cei ON cei.course_evaluation_id = ce.id AND cei.id = p_item_id
JOIN enrollment e ON e.classroom_id = ta.classroom_id AND e.student_id = p_student_id AND e.status = 'active'
WHERE ce.id = p_evaluation_id
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_course_evaluation_rating(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_course_evaluation_rating(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE evaluation_profile ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE evaluation_profile FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY evaluation_profile_read ON evaluation_profile FOR SELECT TO app_rls USING (app_can_read_evaluation_owner(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY evaluation_profile_manage ON evaluation_profile FOR ALL TO app_rls USING (app_can_manage_evaluation_owner(workspace_id, school_id)) WITH CHECK (app_can_manage_evaluation_owner(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE evaluation_template ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE evaluation_template FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY evaluation_template_read ON evaluation_template FOR SELECT TO app_rls USING (app_can_read_evaluation_owner(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY evaluation_template_manage ON evaluation_template FOR ALL TO app_rls USING (app_can_manage_evaluation_owner(workspace_id, school_id)) WITH CHECK (app_can_manage_evaluation_owner(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE evaluation_template_item ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE evaluation_template_item FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY evaluation_template_item_read ON evaluation_template_item FOR SELECT TO app_rls USING (template_id IN (SELECT id FROM evaluation_template));
--> statement-breakpoint
CREATE POLICY evaluation_template_item_manage ON evaluation_template_item FOR ALL TO app_rls USING (template_id IN (SELECT id FROM evaluation_template WHERE app_can_manage_evaluation_owner(workspace_id, school_id))) WITH CHECK (template_id IN (SELECT id FROM evaluation_template WHERE app_can_manage_evaluation_owner(workspace_id, school_id)));
--> statement-breakpoint
ALTER TABLE course_evaluation ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE course_evaluation FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY course_evaluation_teacher ON course_evaluation FOR ALL TO app_rls USING (app_can_manage_course_evaluation(id)) WITH CHECK (app_can_create_course_evaluation(teaching_assignment_id, template_id) AND created_by = app_current_account());
--> statement-breakpoint
ALTER TABLE course_evaluation_item ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE course_evaluation_item FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY course_evaluation_item_teacher ON course_evaluation_item FOR ALL TO app_rls USING (app_can_manage_course_evaluation(course_evaluation_id)) WITH CHECK (app_valid_course_evaluation_item(course_evaluation_id, source_template_item_id));
--> statement-breakpoint
ALTER TABLE course_evaluation_rating ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE course_evaluation_rating FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY course_evaluation_rating_teacher ON course_evaluation_rating FOR ALL TO app_rls USING (app_can_manage_course_evaluation(course_evaluation_id)) WITH CHECK (app_valid_course_evaluation_rating(course_evaluation_id, item_id, student_id) AND evaluator_account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE document_export_job ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE document_export_job FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY document_export_job_owner ON document_export_job FOR ALL TO app_rls USING (requested_by = app_current_account() AND app_can_read_evaluation_owner(workspace_id, school_id)) WITH CHECK (requested_by = app_current_account() AND app_can_read_evaluation_owner(workspace_id, school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON evaluation_profile, evaluation_template, evaluation_template_item, course_evaluation, course_evaluation_item, course_evaluation_rating, document_export_job TO app_rls;

CREATE TYPE curriculum_version_status AS ENUM ('draft', 'active', 'archived');
--> statement-breakpoint
CREATE TABLE school_curriculum_version (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
name text NOT NULL,
status curriculum_version_status NOT NULL DEFAULT 'draft',
created_by uuid REFERENCES account(id),
activated_by uuid REFERENCES account(id),
activated_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT school_curriculum_version_scope_uq UNIQUE(id, school_id, academic_term_id),
CONSTRAINT school_curriculum_activation_ck CHECK(status <> 'active' OR (activated_by IS NOT NULL AND activated_at IS NOT NULL))
);
--> statement-breakpoint
CREATE INDEX school_curriculum_version_term_idx ON school_curriculum_version(school_id, academic_term_id);
--> statement-breakpoint
CREATE UNIQUE INDEX school_curriculum_one_active_uq ON school_curriculum_version(school_id, academic_term_id) WHERE status = 'active';
--> statement-breakpoint
CREATE TABLE curriculum_expectation (
id uuid PRIMARY KEY DEFAULT uuidv7(),
curriculum_version_id uuid NOT NULL,
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
subject_id uuid NOT NULL REFERENCES subject(id),
education_level education_level NOT NULL,
grade_from integer NOT NULL,
grade_to integer NOT NULL,
required boolean NOT NULL DEFAULT true,
created_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT curriculum_expectation_version_scope_fk FOREIGN KEY(curriculum_version_id, school_id, academic_term_id)
REFERENCES school_curriculum_version(id, school_id, academic_term_id) ON DELETE CASCADE,
CONSTRAINT curriculum_expectation_scope_uq UNIQUE(id, school_id, academic_term_id),
CONSTRAINT curriculum_expectation_rule_uq UNIQUE(curriculum_version_id, subject_id, education_level, grade_from, grade_to),
CONSTRAINT curriculum_expectation_grade_ck CHECK(grade_from >= 1 AND grade_to >= grade_from AND grade_to <= 12)
);
--> statement-breakpoint
CREATE INDEX curriculum_expectation_version_idx ON curriculum_expectation(curriculum_version_id);
--> statement-breakpoint
CREATE INDEX curriculum_expectation_subject_idx ON curriculum_expectation(subject_id);
--> statement-breakpoint
CREATE TABLE curriculum_classroom_exception (
id uuid PRIMARY KEY DEFAULT uuidv7(),
expectation_id uuid NOT NULL,
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
classroom_id uuid NOT NULL REFERENCES classroom(id) ON DELETE CASCADE,
reason text NOT NULL,
created_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT curriculum_exception_expectation_scope_fk FOREIGN KEY(expectation_id, school_id, academic_term_id)
REFERENCES curriculum_expectation(id, school_id, academic_term_id) ON DELETE CASCADE,
CONSTRAINT curriculum_classroom_exception_uq UNIQUE(expectation_id, classroom_id),
CONSTRAINT curriculum_exception_reason_ck CHECK(length(btrim(reason)) BETWEEN 1 AND 500)
);
--> statement-breakpoint
CREATE INDEX curriculum_exception_classroom_idx ON curriculum_classroom_exception(classroom_id);
--> statement-breakpoint
ALTER TABLE school_curriculum_version ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE school_curriculum_version FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE curriculum_expectation ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE curriculum_expectation FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE curriculum_classroom_exception ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE curriculum_classroom_exception FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON school_curriculum_version, curriculum_expectation, curriculum_classroom_exception TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON school_curriculum_version, curriculum_expectation, curriculum_classroom_exception TO neon_service;
--> statement-breakpoint
CREATE POLICY school_curriculum_version_registrar ON school_curriculum_version FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY curriculum_expectation_registrar ON curriculum_expectation FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY curriculum_classroom_exception_registrar ON curriculum_classroom_exception FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_curriculum_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF TG_OP = 'UPDATE' AND (NEW.school_id IS DISTINCT FROM OLD.school_id OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id) THEN
RAISE EXCEPTION 'curriculum_scope_immutable' USING ERRCODE='23514';
END IF;
IF TG_TABLE_NAME = 'school_curriculum_version' THEN
IF NOT EXISTS(SELECT 1 FROM academic_term t WHERE t.id=NEW.academic_term_id AND t.school_id=NEW.school_id) THEN
RAISE EXCEPTION 'curriculum_term_scope_invalid' USING ERRCODE='23514';
END IF;
ELSIF TG_TABLE_NAME = 'curriculum_expectation' THEN
IF NOT EXISTS(SELECT 1 FROM subject s WHERE s.id=NEW.subject_id AND s.school_id=NEW.school_id) THEN
RAISE EXCEPTION 'curriculum_subject_scope_invalid' USING ERRCODE='23514';
END IF;
ELSIF TG_TABLE_NAME = 'curriculum_classroom_exception' THEN
IF NOT EXISTS(SELECT 1 FROM classroom c WHERE c.id=NEW.classroom_id AND c.school_id=NEW.school_id AND c.academic_term_id=NEW.academic_term_id) THEN
RAISE EXCEPTION 'curriculum_classroom_scope_invalid' USING ERRCODE='23514';
END IF;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_curriculum_scope() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER curriculum_version_scope_guard BEFORE INSERT OR UPDATE ON school_curriculum_version FOR EACH ROW EXECUTE FUNCTION app_guard_curriculum_scope();
--> statement-breakpoint
CREATE TRIGGER curriculum_expectation_scope_guard BEFORE INSERT OR UPDATE ON curriculum_expectation FOR EACH ROW EXECUTE FUNCTION app_guard_curriculum_scope();
--> statement-breakpoint
CREATE TRIGGER curriculum_exception_scope_guard BEFORE INSERT OR UPDATE ON curriculum_classroom_exception FOR EACH ROW EXECUTE FUNCTION app_guard_curriculum_scope();
--> statement-breakpoint
CREATE TRIGGER curriculum_version_scheduling_lock BEFORE INSERT OR UPDATE OR DELETE ON school_curriculum_version FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER curriculum_expectation_scheduling_lock BEFORE INSERT OR UPDATE OR DELETE ON curriculum_expectation FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER curriculum_exception_scheduling_lock BEFORE INSERT OR UPDATE OR DELETE ON curriculum_classroom_exception FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER curriculum_version_revision_insert AFTER INSERT ON school_curriculum_version REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER curriculum_version_revision_update AFTER UPDATE ON school_curriculum_version REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER curriculum_version_revision_delete AFTER DELETE ON school_curriculum_version REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER curriculum_expectation_revision_insert AFTER INSERT ON curriculum_expectation REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER curriculum_expectation_revision_update AFTER UPDATE ON curriculum_expectation REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER curriculum_expectation_revision_delete AFTER DELETE ON curriculum_expectation REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER curriculum_exception_revision_insert AFTER INSERT ON curriculum_classroom_exception REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER curriculum_exception_revision_update AFTER UPDATE ON curriculum_classroom_exception REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER curriculum_exception_revision_delete AFTER DELETE ON curriculum_classroom_exception REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();

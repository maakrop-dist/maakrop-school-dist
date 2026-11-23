ALTER TABLE academic_term
ADD COLUMN scheduling_revision integer DEFAULT 0 NOT NULL;
--> statement-breakpoint
ALTER TABLE timetable_draft
ADD COLUMN revision integer DEFAULT 0 NOT NULL;
--> statement-breakpoint
COMMENT ON COLUMN academic_term.scheduling_revision IS
'Monotonic revision for School scheduling inputs in this term';
--> statement-breakpoint
COMMENT ON COLUMN timetable_draft.revision IS
'Monotonic revision for the physical rows/state of this timetable draft';
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_scheduling_revision(p_school_id uuid, p_term_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF p_school_id IS NULL OR p_term_id IS NULL THEN
RETURN;
END IF;
UPDATE academic_term
SET scheduling_revision = scheduling_revision + 1
WHERE id = p_term_id
AND school_id = p_school_id;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_scheduling_revision(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_school_scheduling_revisions(p_school_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF p_school_id IS NULL THEN
RETURN;
END IF;
UPDATE academic_term
SET scheduling_revision = scheduling_revision + 1
WHERE school_id = p_school_id;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_school_scheduling_revisions(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_draft_revision_insert()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE timetable_draft d
SET revision = d.revision + 1
WHERE d.id IN (SELECT DISTINCT draft_id FROM new_rows);
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_draft_revision_update()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE timetable_draft d
SET revision = d.revision + 1
WHERE d.id IN (
SELECT draft_id FROM new_rows
UNION
SELECT draft_id FROM old_rows
);
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_draft_revision_delete()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE timetable_draft d
SET revision = d.revision + 1
WHERE d.id IN (SELECT DISTINCT draft_id FROM old_rows);
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_draft_revision_insert() FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_draft_revision_update() FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_draft_revision_delete() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER draft_slot_revision_insert
AFTER INSERT ON draft_slot
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_draft_revision_insert();
--> statement-breakpoint
CREATE TRIGGER draft_slot_revision_update
AFTER UPDATE ON draft_slot
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_draft_revision_update();
--> statement-breakpoint
CREATE TRIGGER draft_slot_revision_delete
AFTER DELETE ON draft_slot
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_draft_revision_delete();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_scoped_insert()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1 FROM new_rows r
WHERE r.school_id = t.school_id
AND r.academic_term_id = t.id
);
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_scoped_update()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1 FROM new_rows r
WHERE r.school_id = t.school_id
AND r.academic_term_id = t.id
) OR EXISTS (
SELECT 1 FROM old_rows r
WHERE r.school_id = t.school_id
AND r.academic_term_id = t.id
);
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_scoped_delete()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1 FROM old_rows r
WHERE r.school_id = t.school_id
AND r.academic_term_id = t.id
);
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_scoped_insert() FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_scoped_update() FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_scoped_delete() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER scheduling_requirement_revision_insert
AFTER INSERT ON scheduling_requirement
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER scheduling_requirement_revision_update
AFTER UPDATE ON scheduling_requirement
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER scheduling_requirement_revision_delete
AFTER DELETE ON scheduling_requirement
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER teacher_availability_revision_insert
AFTER INSERT ON teacher_availability
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER teacher_availability_revision_update
AFTER UPDATE ON teacher_availability
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER teacher_availability_revision_delete
AFTER DELETE ON teacher_availability
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER template_lock_revision_insert
AFTER INSERT ON template_lock
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER template_lock_revision_update
AFTER UPDATE ON template_lock
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER template_lock_revision_delete
AFTER DELETE ON template_lock
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_request_revision_insert
AFTER INSERT ON teaching_assignment_request
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_request_revision_update
AFTER UPDATE ON teaching_assignment_request
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_request_revision_delete
AFTER DELETE ON teaching_assignment_request
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_override_insert()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE t.school_id IS NOT NULL
AND EXISTS (SELECT 1 FROM new_rows r WHERE r.academic_term_id = t.id);
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_override_update()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE t.school_id IS NOT NULL
AND (
EXISTS (SELECT 1 FROM new_rows r WHERE r.academic_term_id = t.id)
OR EXISTS (SELECT 1 FROM old_rows r WHERE r.academic_term_id = t.id)
);
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_override_delete()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE t.school_id IS NOT NULL
AND EXISTS (SELECT 1 FROM old_rows r WHERE r.academic_term_id = t.id);
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_override_insert() FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_override_update() FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_override_delete() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER term_period_override_revision_insert
AFTER INSERT ON term_period_override
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_override_insert();
--> statement-breakpoint
CREATE TRIGGER term_period_override_revision_update
AFTER UPDATE ON term_period_override
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_override_update();
--> statement-breakpoint
CREATE TRIGGER term_period_override_revision_delete
AFTER DELETE ON term_period_override
REFERENCING OLD TABLE AS old_rows
FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_override_delete();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_assignment_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
old_classroom uuid;
new_classroom uuid;
s uuid;
t uuid;
BEGIN
IF TG_OP <> 'INSERT' THEN old_classroom := OLD.classroom_id; END IF;
IF TG_OP <> 'DELETE' THEN new_classroom := NEW.classroom_id; END IF;
IF old_classroom IS NOT NULL THEN
SELECT school_id, academic_term_id INTO s, t FROM classroom WHERE id = old_classroom;
PERFORM app_bump_scheduling_revision(s, t);
END IF;
IF new_classroom IS NOT NULL AND new_classroom IS DISTINCT FROM old_classroom THEN
SELECT school_id, academic_term_id INTO s, t FROM classroom WHERE id = new_classroom;
PERFORM app_bump_scheduling_revision(s, t);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_assignment_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_revision_insert
AFTER INSERT ON teaching_assignment
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_assignment_row();
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_revision_update
AFTER UPDATE OF teacher_membership_id, subject_id, classroom_id ON teaching_assignment
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_assignment_row();
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_revision_delete
AFTER DELETE ON teaching_assignment
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_assignment_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_classroom_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_bump_scheduling_revision(OLD.school_id, OLD.academic_term_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT'
OR NEW.school_id IS DISTINCT FROM OLD.school_id
OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id) THEN
PERFORM app_bump_scheduling_revision(NEW.school_id, NEW.academic_term_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_classroom_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER classroom_revision_insert
AFTER INSERT ON classroom
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_classroom_row();
--> statement-breakpoint
CREATE TRIGGER classroom_revision_update
AFTER UPDATE OF school_id, academic_term_id, education_level, grade_number, room_number, default_room_id, bell_template_id ON classroom
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_classroom_row();
--> statement-breakpoint
CREATE TRIGGER classroom_revision_delete
AFTER DELETE ON classroom
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_classroom_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_room_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_bump_school_scheduling_revisions(OLD.school_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT' OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN
PERFORM app_bump_school_scheduling_revisions(NEW.school_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_room_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER room_revision_insert
AFTER INSERT ON room
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_room_row();
--> statement-breakpoint
CREATE TRIGGER room_revision_update
AFTER UPDATE OF school_id, room_type, max_concurrent_groups ON room
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_room_row();
--> statement-breakpoint
CREATE TRIGGER room_revision_delete
AFTER DELETE ON room
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_room_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_subject_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE sid uuid;
BEGIN
sid := CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END;
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.subject_id = sid
AND c.school_id = t.school_id
AND c.academic_term_id = t.id
);
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_subject_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER subject_revision_update
AFTER UPDATE OF school_id, name, code, credit_units ON subject
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_subject_row();
--> statement-breakpoint
CREATE TRIGGER subject_revision_delete
AFTER DELETE ON subject
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_subject_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_teacher_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE tid uuid;
BEGIN
tid := CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END;
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.teacher_membership_id = tid
AND c.school_id = t.school_id
AND c.academic_term_id = t.id
);
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_teacher_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER teacher_membership_revision_update
AFTER UPDATE OF school_id, status ON teacher_membership
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_teacher_row();
--> statement-breakpoint
CREATE TRIGGER teacher_membership_revision_delete
AFTER DELETE ON teacher_membership
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_teacher_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_bell_period_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
old_template uuid;
new_template uuid;
BEGIN
IF TG_OP <> 'INSERT' THEN old_template := OLD.bell_template_id; END IF;
IF TG_OP <> 'DELETE' THEN new_template := NEW.bell_template_id; END IF;
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1
FROM classroom c
WHERE c.school_id = t.school_id
AND c.academic_term_id = t.id
AND c.bell_template_id IN (
SELECT x FROM (VALUES (old_template), (new_template)) AS v(x) WHERE x IS NOT NULL
)
);
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_bell_period_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER bell_period_revision_insert
AFTER INSERT ON bell_period
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_bell_period_row();
--> statement-breakpoint
CREATE TRIGGER bell_period_revision_update
AFTER UPDATE OF bell_template_id, period_no, kind, start_time, end_time ON bell_period
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_bell_period_row();
--> statement-breakpoint
CREATE TRIGGER bell_period_revision_delete
AFTER DELETE ON bell_period
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_bell_period_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_period_definition_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_bump_school_scheduling_revisions(OLD.school_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT' OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN
PERFORM app_bump_school_scheduling_revisions(NEW.school_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_period_definition_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER period_definition_revision_insert
AFTER INSERT ON period_definition
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_period_definition_row();
--> statement-breakpoint
CREATE TRIGGER period_definition_revision_update
AFTER UPDATE OF school_id, period_no, kind, start_time, end_time ON period_definition
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_period_definition_row();
--> statement-breakpoint
CREATE TRIGGER period_definition_revision_delete
AFTER DELETE ON period_definition
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_period_definition_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_bump_term_revision_for_handover_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
from_id uuid;
to_id uuid;
BEGIN
from_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.from_ta_id ELSE NEW.from_ta_id END;
to_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.to_ta_id ELSE NEW.to_ta_id END;
UPDATE academic_term t
SET scheduling_revision = t.scheduling_revision + 1
WHERE EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id IN (from_id, to_id)
AND c.school_id = t.school_id
AND c.academic_term_id = t.id
);
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_bump_term_revision_for_handover_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER teaching_handover_revision_insert
AFTER INSERT ON teaching_handover
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_handover_row();
--> statement-breakpoint
CREATE TRIGGER teaching_handover_revision_update
AFTER UPDATE OF school_id, from_ta_id, to_ta_id, from_teacher_id, to_teacher_id ON teaching_handover
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_handover_row();
--> statement-breakpoint
CREATE TRIGGER teaching_handover_revision_delete
AFTER DELETE ON teaching_handover
FOR EACH ROW EXECUTE FUNCTION app_bump_term_revision_for_handover_row();

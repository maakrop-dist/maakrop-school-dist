CREATE OR REPLACE FUNCTION app_lock_scheduling_term(p_school_id uuid, p_term_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF p_school_id IS NULL OR p_term_id IS NULL THEN
RETURN;
END IF;
PERFORM pg_advisory_xact_lock(
hashtext('school-scheduling:' || p_school_id::text || ':' || p_term_id::text)
);
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_scheduling_term(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_school_scheduling_terms(p_school_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE r record;
BEGIN
IF p_school_id IS NULL THEN
RETURN;
END IF;
FOR r IN
SELECT id FROM academic_term WHERE school_id = p_school_id ORDER BY id
LOOP
PERFORM app_lock_scheduling_term(p_school_id, r.id);
END LOOP;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_school_scheduling_terms(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_scoped_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_lock_scheduling_term(OLD.school_id, OLD.academic_term_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT'
OR NEW.school_id IS DISTINCT FROM OLD.school_id
OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id) THEN
PERFORM app_lock_scheduling_term(NEW.school_id, NEW.academic_term_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_scoped_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER scheduling_requirement_lock
BEFORE INSERT OR UPDATE OR DELETE ON scheduling_requirement
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER teacher_availability_lock
BEFORE INSERT OR UPDATE OR DELETE ON teacher_availability
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER template_lock_scheduling_lock
BEFORE INSERT OR UPDATE OR DELETE ON template_lock
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_request_scheduling_lock
BEFORE INSERT OR UPDATE OR DELETE ON teaching_assignment_request
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_draft_slot_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
old_draft uuid;
new_draft uuid;
r record;
BEGIN
IF TG_OP <> 'INSERT' THEN old_draft := OLD.draft_id; END IF;
IF TG_OP <> 'DELETE' THEN new_draft := NEW.draft_id; END IF;
FOR r IN
SELECT DISTINCT school_id, academic_term_id
FROM timetable_draft
WHERE id IN (old_draft, new_draft)
ORDER BY school_id, academic_term_id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.academic_term_id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_draft_slot_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER draft_slot_scheduling_lock
BEFORE INSERT OR UPDATE OR DELETE ON draft_slot
FOR EACH ROW EXECUTE FUNCTION app_lock_draft_slot_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_term_override_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
old_term uuid;
new_term uuid;
r record;
BEGIN
IF TG_OP <> 'INSERT' THEN old_term := OLD.academic_term_id; END IF;
IF TG_OP <> 'DELETE' THEN new_term := NEW.academic_term_id; END IF;
FOR r IN
SELECT school_id, id
FROM academic_term
WHERE school_id IS NOT NULL
AND id IN (old_term, new_term)
ORDER BY school_id, id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_term_override_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER term_period_override_scheduling_lock
BEFORE INSERT OR UPDATE OR DELETE ON term_period_override
FOR EACH ROW EXECUTE FUNCTION app_lock_term_override_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_assignment_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
old_classroom uuid;
new_classroom uuid;
r record;
BEGIN
IF TG_OP <> 'INSERT' THEN old_classroom := OLD.classroom_id; END IF;
IF TG_OP <> 'DELETE' THEN new_classroom := NEW.classroom_id; END IF;
FOR r IN
SELECT DISTINCT school_id, academic_term_id
FROM classroom
WHERE school_id IS NOT NULL
AND id IN (old_classroom, new_classroom)
ORDER BY school_id, academic_term_id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.academic_term_id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_assignment_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER teaching_assignment_scheduling_lock
BEFORE INSERT OR UPDATE OF teacher_membership_id, subject_id, classroom_id OR DELETE ON teaching_assignment
FOR EACH ROW EXECUTE FUNCTION app_lock_assignment_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_classroom_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_lock_scheduling_term(OLD.school_id, OLD.academic_term_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT'
OR NEW.school_id IS DISTINCT FROM OLD.school_id
OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id) THEN
PERFORM app_lock_scheduling_term(NEW.school_id, NEW.academic_term_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_classroom_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER classroom_scheduling_lock
BEFORE INSERT OR UPDATE OF school_id, academic_term_id, education_level, grade_number, room_number, default_room_id, bell_template_id OR DELETE ON classroom
FOR EACH ROW EXECUTE FUNCTION app_lock_classroom_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_room_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_lock_school_scheduling_terms(OLD.school_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT' OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN
PERFORM app_lock_school_scheduling_terms(NEW.school_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_room_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER room_scheduling_lock
BEFORE INSERT OR UPDATE OF school_id, room_type, max_concurrent_groups OR DELETE ON room
FOR EACH ROW EXECUTE FUNCTION app_lock_room_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_subject_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
sid uuid;
r record;
BEGIN
sid := CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END;
FOR r IN
SELECT DISTINCT c.school_id, c.academic_term_id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.subject_id = sid
AND c.school_id IS NOT NULL
ORDER BY c.school_id, c.academic_term_id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.academic_term_id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_subject_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER subject_scheduling_lock
BEFORE UPDATE OF school_id, name, code, credit_units OR DELETE ON subject
FOR EACH ROW EXECUTE FUNCTION app_lock_subject_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_teacher_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
tid uuid;
r record;
BEGIN
tid := CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END;
FOR r IN
SELECT DISTINCT c.school_id, c.academic_term_id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.teacher_membership_id = tid
AND c.school_id IS NOT NULL
ORDER BY c.school_id, c.academic_term_id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.academic_term_id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_teacher_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER teacher_membership_scheduling_lock
BEFORE UPDATE OF school_id, status OR DELETE ON teacher_membership
FOR EACH ROW EXECUTE FUNCTION app_lock_teacher_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_bell_period_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
old_template uuid;
new_template uuid;
r record;
BEGIN
IF TG_OP <> 'INSERT' THEN old_template := OLD.bell_template_id; END IF;
IF TG_OP <> 'DELETE' THEN new_template := NEW.bell_template_id; END IF;
FOR r IN
SELECT DISTINCT c.school_id, c.academic_term_id
FROM classroom c
WHERE c.school_id IS NOT NULL
AND c.bell_template_id IN (old_template, new_template)
ORDER BY c.school_id, c.academic_term_id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.academic_term_id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_bell_period_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER bell_period_scheduling_lock
BEFORE INSERT OR UPDATE OF bell_template_id, period_no, kind, start_time, end_time OR DELETE ON bell_period
FOR EACH ROW EXECUTE FUNCTION app_lock_bell_period_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_period_definition_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
PERFORM app_lock_school_scheduling_terms(OLD.school_id);
END IF;
IF TG_OP <> 'DELETE'
AND (TG_OP = 'INSERT' OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN
PERFORM app_lock_school_scheduling_terms(NEW.school_id);
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_period_definition_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER period_definition_scheduling_lock
BEFORE INSERT OR UPDATE OF school_id, period_no, kind, start_time, end_time OR DELETE ON period_definition
FOR EACH ROW EXECUTE FUNCTION app_lock_period_definition_scheduling_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_lock_handover_scheduling_row()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
from_id uuid;
to_id uuid;
r record;
BEGIN
from_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.from_ta_id ELSE NEW.from_ta_id END;
to_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.to_ta_id ELSE NEW.to_ta_id END;
FOR r IN
SELECT DISTINCT c.school_id, c.academic_term_id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id IN (from_id, to_id)
AND c.school_id IS NOT NULL
ORDER BY c.school_id, c.academic_term_id
LOOP
PERFORM app_lock_scheduling_term(r.school_id, r.academic_term_id);
END LOOP;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_lock_handover_scheduling_row() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER teaching_handover_scheduling_lock
BEFORE INSERT OR UPDATE OF school_id, from_ta_id, to_ta_id, from_teacher_id, to_teacher_id OR DELETE ON teaching_handover
FOR EACH ROW EXECUTE FUNCTION app_lock_handover_scheduling_row();

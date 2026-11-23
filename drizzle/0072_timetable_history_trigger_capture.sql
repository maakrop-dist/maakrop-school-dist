CREATE OR REPLACE FUNCTION app_capture_timetable_slot_history()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_effective date := COALESCE(
NULLIF(current_setting('app.timetable_effective_date', true), '')::date,
CURRENT_DATE
);
BEGIN
IF TG_OP = 'INSERT' THEN
INSERT INTO timetable_slot_history (
source_slot_id,
teaching_assignment_id,
teacher_membership_id,
subject_id,
classroom_id,
workspace_id,
school_id,
academic_term_id,
day_of_week,
period_no,
combined_group_id,
room_id,
valid_from,
valid_to,
captured_at
)
SELECT
NEW.id,
ta.id,
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id,
NEW.day_of_week,
NEW.period_no,
NEW.combined_group_id,
NEW.room_id,
v_effective,
NULL,
now()
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
RETURN NEW;
END IF;
DELETE FROM timetable_slot_history
WHERE source_slot_id = OLD.id
AND valid_from >= v_effective;
UPDATE timetable_slot_history
SET valid_to = v_effective - 1
WHERE source_slot_id = OLD.id
AND valid_from < v_effective
AND (valid_to IS NULL OR valid_to >= v_effective);
IF TG_OP = 'UPDATE' THEN
INSERT INTO timetable_slot_history (
source_slot_id,
teaching_assignment_id,
teacher_membership_id,
subject_id,
classroom_id,
workspace_id,
school_id,
academic_term_id,
day_of_week,
period_no,
combined_group_id,
room_id,
valid_from,
valid_to,
captured_at
)
SELECT
NEW.id,
ta.id,
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id,
NEW.day_of_week,
NEW.period_no,
NEW.combined_group_id,
NEW.room_id,
v_effective,
NULL,
now()
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
RETURN NEW;
END IF;
RETURN OLD;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_capture_timetable_slot_history() FROM PUBLIC;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_insert ON timetable_slot;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_update_trim ON timetable_slot;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_20_update_close ON timetable_slot;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_30_update_insert ON timetable_slot;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_delete_trim ON timetable_slot;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_20_delete_close ON timetable_slot;
--> statement-breakpoint
DROP TRIGGER IF EXISTS timetable_slot_history_capture ON timetable_slot;
--> statement-breakpoint
CREATE TRIGGER timetable_slot_history_capture
AFTER INSERT OR UPDATE OR DELETE ON timetable_slot
FOR EACH ROW EXECUTE FUNCTION app_capture_timetable_slot_history();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_timetable_slot_history_integrity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_source_id uuid := CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END;
v_current timetable_slot%ROWTYPE;
v_matches integer;
BEGIN
SELECT *
INTO v_current
FROM timetable_slot
WHERE id = v_source_id;
IF NOT FOUND THEN
IF EXISTS (
SELECT 1
FROM timetable_slot_history h
WHERE h.source_slot_id = v_source_id
AND h.valid_to IS NULL
) THEN
RAISE EXCEPTION USING
ERRCODE = 'P0001',
MESSAGE = 'timetable_history_integrity_violation';
END IF;
RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END IF;
SELECT count(*)::integer
INTO v_matches
FROM timetable_slot_history h
JOIN teaching_assignment ta ON ta.id = v_current.teaching_assignment_id
JOIN classroom c ON c.id = ta.classroom_id
WHERE h.source_slot_id = v_current.id
AND h.valid_to IS NULL
AND h.teaching_assignment_id = v_current.teaching_assignment_id
AND h.teacher_membership_id = ta.teacher_membership_id
AND h.subject_id = ta.subject_id
AND h.classroom_id = ta.classroom_id
AND h.workspace_id IS NOT DISTINCT FROM c.workspace_id
AND h.school_id IS NOT DISTINCT FROM c.school_id
AND h.academic_term_id = c.academic_term_id
AND h.day_of_week = v_current.day_of_week
AND h.period_no = v_current.period_no
AND h.combined_group_id IS NOT DISTINCT FROM v_current.combined_group_id
AND h.room_id IS NOT DISTINCT FROM v_current.room_id;
IF v_matches <> 1 THEN
RAISE EXCEPTION USING
ERRCODE = 'P0001',
MESSAGE = 'timetable_history_integrity_violation';
END IF;
RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_timetable_slot_history_integrity() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS timetable_slot_history_integrity_guard ON timetable_slot;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER timetable_slot_history_integrity_guard
AFTER INSERT OR UPDATE OR DELETE ON timetable_slot
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_timetable_slot_history_integrity();

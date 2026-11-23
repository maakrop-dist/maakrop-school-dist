CREATE OR REPLACE FUNCTION app_guard_published_timetable_history_write()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_school_id uuid;
v_term_id uuid;
BEGIN
IF TG_OP = 'DELETE' THEN
v_school_id := OLD.school_id;
v_term_id := OLD.academic_term_id;
ELSE
v_school_id := NEW.school_id;
v_term_id := NEW.academic_term_id;
END IF;
IF v_school_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM timetable_draft td
WHERE td.school_id = v_school_id
AND td.academic_term_id = v_term_id
AND td.status = 'published'
)
AND NOT app_can_manage_school(v_school_id) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_school_managed';
END IF;
IF TG_OP = 'DELETE' THEN
RETURN OLD;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_published_timetable_history_write() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS timetable_slot_history_published_write_guard ON timetable_slot_history;
--> statement-breakpoint
CREATE TRIGGER timetable_slot_history_published_write_guard
BEFORE INSERT OR UPDATE OR DELETE ON timetable_slot_history
FOR EACH ROW EXECUTE FUNCTION app_guard_published_timetable_history_write();

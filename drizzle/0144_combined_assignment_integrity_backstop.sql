CREATE FUNCTION app_check_combined_assignment_row() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
v_plan_id uuid;
v_assignment_id uuid := CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END;
BEGIN
IF TG_OP = 'UPDATE'
AND NEW.teacher_membership_id IS NOT DISTINCT FROM OLD.teacher_membership_id
AND NEW.subject_id IS NOT DISTINCT FROM OLD.subject_id
AND NEW.classroom_id IS NOT DISTINCT FROM OLD.classroom_id THEN
RETURN NULL;
END IF;
FOR v_plan_id IN
SELECT DISTINCT m.plan_id
FROM combined_lesson_member m
WHERE m.teaching_assignment_id = v_assignment_id
ORDER BY m.plan_id
LOOP
PERFORM app_assert_combined_plan(v_plan_id);
END LOOP;
IF EXISTS (
SELECT 1
FROM timetable_slot s
WHERE s.teaching_assignment_id = v_assignment_id
AND s.combined_group_id IS NOT NULL
) THEN
RAISE EXCEPTION 'combined_assignment_requires_reconfigure' USING ERRCODE = '23514';
END IF;
IF EXISTS (
SELECT 1
FROM draft_slot s
JOIN timetable_draft d ON d.id = s.draft_id
WHERE s.teaching_assignment_id = v_assignment_id
AND s.draft_combined_block_id IS NOT NULL
AND d.status <> 'archived'
) THEN
RAISE EXCEPTION 'combined_assignment_requires_reconfigure' USING ERRCODE = '23514';
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_check_combined_assignment_row() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER teaching_assignment_combined_valid
AFTER UPDATE OR DELETE ON teaching_assignment
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_check_combined_assignment_row();

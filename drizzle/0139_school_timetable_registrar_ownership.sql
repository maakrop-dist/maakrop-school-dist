CREATE OR REPLACE FUNCTION app_can_schedule_teaching_assignment(p_teaching_assignment_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = p_teaching_assignment_id
AND app_valid_teaching_assignment_scope(
ta.teacher_membership_id, ta.subject_id, ta.classroom_id
)
AND (
(c.school_id IS NULL AND app_can_manage_workspace(c.workspace_id))
OR (c.school_id IS NOT NULL AND app_can_manage_school(c.school_id))
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_schedule_teaching_assignment(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_schedule_teaching_assignment(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_published_timetable_history_write()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP <> 'INSERT' THEN
IF OLD.school_id IS NOT NULL AND NOT app_can_manage_school(OLD.school_id) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_school_managed';
END IF;
END IF;
IF TG_OP <> 'DELETE' THEN
IF NEW.school_id IS NOT NULL AND NOT app_can_manage_school(NEW.school_id) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_school_managed';
END IF;
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_published_timetable_history_write() FROM PUBLIC;
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_insert ON combined_group;
--> statement-breakpoint
CREATE POLICY combined_group_app_insert ON combined_group
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_update ON combined_group;
--> statement-breakpoint
CREATE POLICY combined_group_app_update ON combined_group
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_delete ON combined_group;
--> statement-breakpoint
CREATE POLICY combined_group_app_delete ON combined_group
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));

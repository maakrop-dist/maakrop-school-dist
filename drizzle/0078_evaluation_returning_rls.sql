DO $$
BEGIN
IF NOT EXISTS (
SELECT 1
FROM pg_roles
WHERE rolname = current_user
AND (rolsuper OR rolbypassrls)
) THEN
RAISE EXCEPTION
'Evaluation RETURNING RLS repair requires a migration owner with BYPASSRLS';
END IF;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_course_evaluation_assignment(
p_teaching_assignment_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = p_teaching_assignment_id
AND ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND (
c.workspace_id IN (SELECT app_owned_workspace_ids())
OR c.school_id IN (SELECT app_teacher_school_ids())
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_course_evaluation_assignment(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_course_evaluation_assignment(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_course_evaluation(p_course_evaluation_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM course_evaluation ce
WHERE ce.id = p_course_evaluation_id
AND app_can_manage_course_evaluation_assignment(ce.teaching_assignment_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_course_evaluation(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_course_evaluation(uuid) TO app_rls;
--> statement-breakpoint
DROP POLICY IF EXISTS course_evaluation_teacher ON course_evaluation;
--> statement-breakpoint
CREATE POLICY course_evaluation_teacher ON course_evaluation
FOR ALL TO app_rls
USING (app_can_manage_course_evaluation_assignment(teaching_assignment_id))
WITH CHECK (
app_can_create_course_evaluation(teaching_assignment_id, template_id)
AND created_by = app_current_account()
);

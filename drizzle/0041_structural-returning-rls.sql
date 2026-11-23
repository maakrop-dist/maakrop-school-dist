DO $$
BEGIN
IF NOT EXISTS (
SELECT 1
FROM pg_roles
WHERE rolname = current_user
AND (rolsuper OR rolbypassrls)
) THEN
RAISE EXCEPTION
'Structural RETURNING RLS repair requires a migration owner with BYPASSRLS';
END IF;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_classroom(
p_classroom_id uuid,
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_classroom_id IS NOT NULL
AND app_valid_owner_scope(p_workspace_id, p_school_id)
AND (
app_can_manage_workspace(p_workspace_id)
OR EXISTS (
SELECT 1
FROM registrar_membership rm
WHERE rm.school_id = p_school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.school_id = p_school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND (
EXISTS (
SELECT 1
FROM teaching_assignment ta
WHERE ta.classroom_id = p_classroom_id
AND ta.teacher_membership_id = tm.id
)
OR EXISTS (
SELECT 1
FROM homeroom_assignment ha
WHERE ha.classroom_id = p_classroom_id
AND ha.teacher_membership_id = tm.id
)
)
)
OR EXISTS (
SELECT 1
FROM enrollment e
WHERE e.classroom_id = p_classroom_id
AND e.student_id IN (SELECT app_linked_student_ids())
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_classroom(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_classroom(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_subject(
p_subject_id uuid,
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_subject_id IS NOT NULL
AND app_valid_owner_scope(p_workspace_id, p_school_id)
AND (
app_can_manage_workspace(p_workspace_id)
OR EXISTS (
SELECT 1
FROM registrar_membership rm
WHERE rm.school_id = p_school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.school_id = p_school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN enrollment e ON e.classroom_id = ta.classroom_id
WHERE ta.subject_id = p_subject_id
AND e.student_id IN (SELECT app_linked_student_ids())
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_subject(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_subject(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_teaching_assignment(
p_teaching_assignment_id uuid,
p_teacher_membership_id uuid,
p_subject_id uuid,
p_classroom_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_teaching_assignment_id IS NOT NULL
AND app_valid_teaching_assignment_scope(
p_teacher_membership_id,
p_subject_id,
p_classroom_id
)
AND EXISTS (
SELECT 1
FROM classroom c
WHERE c.id = p_classroom_id
AND app_can_read_classroom(c.id, c.workspace_id, c.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_teaching_assignment(uuid, uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_teaching_assignment(uuid, uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
DROP POLICY IF EXISTS teaching_assignment_app_read ON teaching_assignment;
--> statement-breakpoint
CREATE POLICY teaching_assignment_app_read ON teaching_assignment
FOR SELECT TO app_rls
USING (app_can_read_teaching_assignment(
id,
teacher_membership_id,
subject_id,
classroom_id
));

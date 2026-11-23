DO $$
BEGIN
IF NOT EXISTS (
SELECT 1
FROM pg_roles
WHERE rolname = current_user
AND (rolsuper OR rolbypassrls)
) THEN
RAISE EXCEPTION
'Part 48.2c requires a migration owner with BYPASSRLS for SECURITY DEFINER scope helpers';
END IF;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_workspace_catalog(p_workspace_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_workspace_id IS NOT NULL
AND (
EXISTS (
SELECT 1
FROM workspace w
WHERE w.id = p_workspace_id
AND w.owner_account_id = app_current_account()
)
OR EXISTS (
SELECT 1
FROM student s
WHERE s.id IN (SELECT app_linked_student_ids())
AND s.workspace_id = p_workspace_id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_workspace_catalog(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_workspace_catalog(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_school_catalog(p_school_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_school_id IS NOT NULL
AND (
EXISTS (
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
FROM student s
WHERE s.id IN (SELECT app_linked_student_ids())
AND s.school_id = p_school_id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_school_catalog(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_school_catalog(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_owner_scope(
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_owner_scope(p_workspace_id, p_school_id)
AND (
app_can_read_workspace_catalog(p_workspace_id)
OR app_can_read_school_catalog(p_school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_owner_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_owner_scope(uuid, uuid) TO app_rls;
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
AND EXISTS (
SELECT 1
FROM classroom c
WHERE c.id = p_classroom_id
AND c.workspace_id IS NOT DISTINCT FROM p_workspace_id
AND c.school_id IS NOT DISTINCT FROM p_school_id
AND (
app_can_manage_workspace(c.workspace_id)
OR EXISTS (
SELECT 1
FROM registrar_membership rm
WHERE rm.school_id = c.school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.school_id = c.school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND (
EXISTS (
SELECT 1
FROM teaching_assignment ta
WHERE ta.classroom_id = c.id
AND ta.teacher_membership_id = tm.id
)
OR EXISTS (
SELECT 1
FROM homeroom_assignment ha
WHERE ha.classroom_id = c.id
AND ha.teacher_membership_id = tm.id
)
)
)
OR EXISTS (
SELECT 1
FROM enrollment e
WHERE e.classroom_id = c.id
AND e.student_id IN (SELECT app_linked_student_ids())
)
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
AND EXISTS (
SELECT 1
FROM subject s
WHERE s.id = p_subject_id
AND s.workspace_id IS NOT DISTINCT FROM p_workspace_id
AND s.school_id IS NOT DISTINCT FROM p_school_id
AND (
app_can_manage_workspace(s.workspace_id)
OR EXISTS (
SELECT 1
FROM registrar_membership rm
WHERE rm.school_id = s.school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.school_id = s.school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN enrollment e ON e.classroom_id = ta.classroom_id
WHERE ta.subject_id = s.id
AND e.student_id IN (SELECT app_linked_student_ids())
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_subject(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_subject(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_teaching_assignment(
p_teaching_assignment_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_teaching_assignment_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = p_teaching_assignment_id
AND app_valid_teaching_assignment_scope(
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id
)
AND app_can_read_classroom(c.id, c.workspace_id, c.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_teaching_assignment(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_teaching_assignment(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_timetable_slot(
p_teaching_assignment_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_can_read_teaching_assignment(p_teaching_assignment_id)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_timetable_slot(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_timetable_slot(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_term(p_academic_term_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_academic_term_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM academic_term t
WHERE t.id = p_academic_term_id
AND app_can_read_owner_scope(t.workspace_id, t.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_term(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_term(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_school_classroom_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT ta.classroom_id
FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
JOIN classroom c ON c.id = ta.classroom_id AND c.school_id = tm.school_id
WHERE tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.school_id IS NOT NULL
UNION
SELECT ha.classroom_id
FROM homeroom_assignment ha
JOIN teacher_membership tm ON tm.id = ha.teacher_membership_id
JOIN classroom c ON c.id = ha.classroom_id AND c.school_id = tm.school_id
WHERE tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.school_id IS NOT NULL
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_school_classroom_ids() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_school_classroom_ids() TO app_rls;
--> statement-breakpoint
DROP POLICY IF EXISTS academic_term_app_read ON academic_term;
--> statement-breakpoint
CREATE POLICY academic_term_app_read ON academic_term
FOR SELECT TO app_rls
USING (app_can_read_owner_scope(workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classroom_app_read ON classroom;
--> statement-breakpoint
CREATE POLICY classroom_app_read ON classroom
FOR SELECT TO app_rls
USING (app_can_read_classroom(id, workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS subject_app_read ON subject;
--> statement-breakpoint
CREATE POLICY subject_app_read ON subject
FOR SELECT TO app_rls
USING (app_can_read_subject(id, workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS teaching_assignment_app_read ON teaching_assignment;
--> statement-breakpoint
CREATE POLICY teaching_assignment_app_read ON teaching_assignment
FOR SELECT TO app_rls
USING (app_can_read_teaching_assignment(id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_app_read ON timetable_slot;
--> statement-breakpoint
CREATE POLICY timetable_slot_app_read ON timetable_slot
FOR SELECT TO app_rls
USING (app_can_read_timetable_slot(teaching_assignment_id));
--> statement-breakpoint
DROP POLICY IF EXISTS period_definition_app_read ON period_definition;
--> statement-breakpoint
CREATE POLICY period_definition_app_read ON period_definition
FOR SELECT TO app_rls
USING (app_can_read_owner_scope(workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS term_period_override_app_read ON term_period_override;
--> statement-breakpoint
CREATE POLICY term_period_override_app_read ON term_period_override
FOR SELECT TO app_rls
USING (app_can_read_term(academic_term_id));

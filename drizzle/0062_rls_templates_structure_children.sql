CREATE OR REPLACE FUNCTION app_can_manage_classroom_scope(p_classroom_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM classroom c
WHERE c.id = p_classroom_id
AND app_can_manage_owner_scope(c.workspace_id, c.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_classroom_scope(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_classroom_scope(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_classroom_scope(p_classroom_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM classroom c
WHERE c.id = p_classroom_id
AND app_can_read_owner_scope(c.workspace_id, c.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_classroom_scope(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_classroom_scope(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_student_scope(p_student_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM student s
WHERE s.id = p_student_id
AND app_can_manage_owner_scope(s.workspace_id, s.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_student_scope(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_student_scope(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_assignment_record(p_teaching_assignment_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = p_teaching_assignment_id
AND (
app_can_manage_owner_scope(c.workspace_id, c.school_id)
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = ta.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_assignment_record(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_assignment_record(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE grading_template ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE grading_template FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_read ON grading_template;
--> statement-breakpoint
CREATE POLICY grading_template_app_read ON grading_template
FOR SELECT TO app_rls
USING (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_insert ON grading_template;
--> statement-breakpoint
CREATE POLICY grading_template_app_insert ON grading_template
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_update ON grading_template;
--> statement-breakpoint
CREATE POLICY grading_template_app_update ON grading_template
FOR UPDATE TO app_rls
USING (app_can_manage_workspace(workspace_id))
WITH CHECK (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_delete ON grading_template;
--> statement-breakpoint
CREATE POLICY grading_template_app_delete ON grading_template
FOR DELETE TO app_rls
USING (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
ALTER TABLE document_template ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE document_template FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_read ON document_template;
--> statement-breakpoint
CREATE POLICY document_template_app_read ON document_template
FOR SELECT TO app_rls
USING (
app_can_manage_workspace(workspace_id)
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_insert ON document_template;
--> statement-breakpoint
CREATE POLICY document_template_app_insert ON document_template
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_workspace(workspace_id)
OR (school_id IS NOT NULL AND app_can_manage_school(school_id))
);
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_update ON document_template;
--> statement-breakpoint
CREATE POLICY document_template_app_update ON document_template
FOR UPDATE TO app_rls
USING (
app_can_manage_workspace(workspace_id)
OR (school_id IS NOT NULL AND app_can_manage_school(school_id))
)
WITH CHECK (
app_can_manage_workspace(workspace_id)
OR (school_id IS NOT NULL AND app_can_manage_school(school_id))
);
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_delete ON document_template;
--> statement-breakpoint
CREATE POLICY document_template_app_delete ON document_template
FOR DELETE TO app_rls
USING (
app_can_manage_workspace(workspace_id)
OR (school_id IS NOT NULL AND app_can_manage_school(school_id))
);
--> statement-breakpoint
ALTER TABLE template_lock ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE template_lock FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS template_lock_app_read ON template_lock;
--> statement-breakpoint
CREATE POLICY template_lock_app_read ON template_lock
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS template_lock_app_insert ON template_lock;
--> statement-breakpoint
CREATE POLICY template_lock_app_insert ON template_lock
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS template_lock_app_update ON template_lock;
--> statement-breakpoint
CREATE POLICY template_lock_app_update ON template_lock
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS template_lock_app_delete ON template_lock;
--> statement-breakpoint
CREATE POLICY template_lock_app_delete ON template_lock
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE enrollment_token ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE enrollment_token FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS enrollment_token_app_read ON enrollment_token;
--> statement-breakpoint
CREATE POLICY enrollment_token_app_read ON enrollment_token
FOR SELECT TO app_rls
USING (app_can_manage_student_scope(student_id));
--> statement-breakpoint
DROP POLICY IF EXISTS enrollment_token_app_insert ON enrollment_token;
--> statement-breakpoint
CREATE POLICY enrollment_token_app_insert ON enrollment_token
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_student_scope(student_id));
--> statement-breakpoint
DROP POLICY IF EXISTS enrollment_token_app_update ON enrollment_token;
--> statement-breakpoint
CREATE POLICY enrollment_token_app_update ON enrollment_token
FOR UPDATE TO app_rls
USING (app_can_manage_student_scope(student_id))
WITH CHECK (app_can_manage_student_scope(student_id));
--> statement-breakpoint
DROP POLICY IF EXISTS enrollment_token_app_delete ON enrollment_token;
--> statement-breakpoint
CREATE POLICY enrollment_token_app_delete ON enrollment_token
FOR DELETE TO app_rls
USING (app_can_manage_student_scope(student_id));
--> statement-breakpoint
ALTER TABLE class_join_code ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE class_join_code FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS class_join_code_app_read ON class_join_code;
--> statement-breakpoint
CREATE POLICY class_join_code_app_read ON class_join_code
FOR SELECT TO app_rls
USING (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS class_join_code_app_insert ON class_join_code;
--> statement-breakpoint
CREATE POLICY class_join_code_app_insert ON class_join_code
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS class_join_code_app_update ON class_join_code;
--> statement-breakpoint
CREATE POLICY class_join_code_app_update ON class_join_code
FOR UPDATE TO app_rls
USING (app_can_manage_classroom_scope(classroom_id))
WITH CHECK (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS class_join_code_app_delete ON class_join_code;
--> statement-breakpoint
CREATE POLICY class_join_code_app_delete ON class_join_code
FOR DELETE TO app_rls
USING (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
ALTER TABLE homeroom_assignment ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE homeroom_assignment FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_assignment_app_read ON homeroom_assignment;
--> statement-breakpoint
CREATE POLICY homeroom_assignment_app_read ON homeroom_assignment
FOR SELECT TO app_rls
USING (app_can_read_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_assignment_app_insert ON homeroom_assignment;
--> statement-breakpoint
CREATE POLICY homeroom_assignment_app_insert ON homeroom_assignment
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_assignment_app_update ON homeroom_assignment;
--> statement-breakpoint
CREATE POLICY homeroom_assignment_app_update ON homeroom_assignment
FOR UPDATE TO app_rls
USING (app_can_manage_classroom_scope(classroom_id))
WITH CHECK (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_assignment_app_delete ON homeroom_assignment;
--> statement-breakpoint
CREATE POLICY homeroom_assignment_app_delete ON homeroom_assignment
FOR DELETE TO app_rls
USING (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
ALTER TABLE homeroom_permission ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE homeroom_permission FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_permission_app_read ON homeroom_permission;
--> statement-breakpoint
CREATE POLICY homeroom_permission_app_read ON homeroom_permission
FOR SELECT TO app_rls
USING (app_can_read_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_permission_app_insert ON homeroom_permission;
--> statement-breakpoint
CREATE POLICY homeroom_permission_app_insert ON homeroom_permission
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_permission_app_update ON homeroom_permission;
--> statement-breakpoint
CREATE POLICY homeroom_permission_app_update ON homeroom_permission
FOR UPDATE TO app_rls
USING (app_can_manage_classroom_scope(classroom_id))
WITH CHECK (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
DROP POLICY IF EXISTS homeroom_permission_app_delete ON homeroom_permission;
--> statement-breakpoint
CREATE POLICY homeroom_permission_app_delete ON homeroom_permission
FOR DELETE TO app_rls
USING (app_can_manage_classroom_scope(classroom_id));
--> statement-breakpoint
ALTER TABLE grade_change_log ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE grade_change_log FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS grade_change_log_app_read ON grade_change_log;
--> statement-breakpoint
CREATE POLICY grade_change_log_app_read ON grade_change_log
FOR SELECT TO app_rls
USING (app_can_manage_assignment_record(teaching_assignment_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_change_log_app_insert ON grade_change_log;
--> statement-breakpoint
CREATE POLICY grade_change_log_app_insert ON grade_change_log
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_assignment_record(teaching_assignment_id));

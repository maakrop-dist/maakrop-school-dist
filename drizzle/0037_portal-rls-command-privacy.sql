CREATE OR REPLACE FUNCTION app_linked_student_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT sa.student_id
FROM student_account sa
WHERE sa.account_id = app_current_account()
UNION
SELECT pl.student_id
FROM parent_link pl
WHERE pl.account_id = app_current_account()
UNION
SELECT sibling.student_id
FROM parent_link pl
JOIN student_account linked_record ON linked_record.student_id = pl.student_id
JOIN student_account sibling ON sibling.account_id = linked_record.account_id
WHERE pl.account_id = app_current_account()
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_linked_student_ids() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_linked_student_ids() TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_portal_visibility_allowed(
p_student_id uuid,
p_owner_membership_id uuid,
p_subject_id uuid,
p_data_type visibility_data_type
) RETURNS boolean
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
portal_audience visibility_audience;
configured_value boolean;
BEGIN
IF app_current_account() IS NULL OR p_student_id IS NULL OR p_owner_membership_id IS NULL THEN
RETURN false;
END IF;
FOR portal_audience IN
SELECT relation.audience
FROM (
SELECT 'student'::visibility_audience AS audience
WHERE EXISTS (
SELECT 1 FROM student_account sa
WHERE sa.account_id = app_current_account()
AND sa.student_id = p_student_id
)
UNION
SELECT 'parent'::visibility_audience AS audience
WHERE EXISTS (
SELECT 1
FROM parent_link pl
WHERE pl.account_id = app_current_account()
AND pl.student_id = p_student_id
) OR EXISTS (
SELECT 1
FROM parent_link pl
JOIN student_account linked_record ON linked_record.student_id = pl.student_id
JOIN student_account sibling ON sibling.account_id = linked_record.account_id
WHERE pl.account_id = app_current_account()
AND sibling.student_id = p_student_id
)
) relation
LOOP
configured_value := NULL;
SELECT vr.is_visible
INTO configured_value
FROM visibility_rule vr
WHERE vr.owner_membership_id = p_owner_membership_id
AND vr.audience = portal_audience
AND vr.data_type = p_data_type
AND (
vr.subject_id IS NULL
OR (p_subject_id IS NOT NULL AND vr.subject_id = p_subject_id)
)
ORDER BY
(vr.subject_id IS NOT NULL) DESC,
vr.updated_at DESC,
vr.id DESC
LIMIT 1;
IF configured_value IS TRUE THEN
RETURN true;
ELSIF configured_value IS NULL THEN
IF portal_audience = 'student'::visibility_audience THEN
RETURN true;
ELSIF p_data_type IN (
'attendance'::visibility_data_type,
'submission_status'::visibility_data_type
) THEN
RETURN true;
END IF;
END IF;
END LOOP;
RETURN false;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_portal_visibility_allowed(uuid, uuid, uuid, visibility_data_type) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_portal_visibility_allowed(uuid, uuid, uuid, visibility_data_type) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_portal_submission_status(p_student_id uuid)
RETURNS TABLE(assessment_id uuid, submitted boolean)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT DISTINCT
a.id AS assessment_id,
(
s.id IS NOT NULL
AND (
s.numeric_value IS NOT NULL
OR s.retake_value IS NOT NULL
OR NULLIF(s.enum_value, '') IS NOT NULL
)
) AS submitted
FROM assessment a
JOIN enrollment e
ON e.classroom_id = a.classroom_id
AND e.student_id = p_student_id
LEFT JOIN score s
ON s.assessment_id = a.id
AND s.student_id = p_student_id
WHERE p_student_id IN (SELECT app_linked_student_ids())
AND a.is_published
AND app_portal_visibility_allowed(
p_student_id,
a.teacher_membership_id,
a.subject_id,
'submission_status'::visibility_data_type
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_portal_submission_status(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_portal_submission_status(uuid) TO app_rls;
--> statement-breakpoint
DROP POLICY IF EXISTS student_portal ON student;
--> statement-breakpoint
CREATE POLICY student_portal ON student FOR SELECT
USING (id IN (SELECT app_linked_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS enrollment_portal ON enrollment;
--> statement-breakpoint
CREATE POLICY enrollment_portal ON enrollment FOR SELECT
USING (student_id IN (SELECT app_linked_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS assessment_portal ON assessment;
--> statement-breakpoint
CREATE POLICY assessment_portal ON assessment FOR SELECT
USING (
is_published
AND EXISTS (
SELECT 1
FROM enrollment e
WHERE e.classroom_id = assessment.classroom_id
AND e.student_id IN (SELECT app_linked_student_ids())
AND (
app_portal_visibility_allowed(
e.student_id,
assessment.teacher_membership_id,
assessment.subject_id,
CASE
WHEN assessment.type IN ('exam', 'midterm', 'final')
THEN 'exam_score'::visibility_data_type
ELSE 'work_score'::visibility_data_type
END
)
OR app_portal_visibility_allowed(
e.student_id,
assessment.teacher_membership_id,
assessment.subject_id,
'submission_status'::visibility_data_type
)
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS score_portal ON score;
--> statement-breakpoint
CREATE POLICY score_portal ON score FOR SELECT
USING (
student_id IN (SELECT app_linked_student_ids())
AND EXISTS (
SELECT 1
FROM assessment a
JOIN enrollment e
ON e.classroom_id = a.classroom_id
AND e.student_id = score.student_id
WHERE a.id = score.assessment_id
AND a.is_published
AND app_portal_visibility_allowed(
score.student_id,
a.teacher_membership_id,
a.subject_id,
CASE
WHEN a.type IN ('exam', 'midterm', 'final')
THEN 'exam_score'::visibility_data_type
ELSE 'work_score'::visibility_data_type
END
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS attendance_session_portal ON attendance_session;
--> statement-breakpoint
CREATE POLICY attendance_session_portal ON attendance_session FOR SELECT
USING (
EXISTS (
SELECT 1
FROM enrollment e
WHERE e.classroom_id = attendance_session.classroom_id
AND e.student_id IN (SELECT app_linked_student_ids())
AND app_portal_visibility_allowed(
e.student_id,
attendance_session.teacher_membership_id,
attendance_session.subject_id,
'attendance'::visibility_data_type
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS attendance_record_portal ON attendance_record;
--> statement-breakpoint
CREATE POLICY attendance_record_portal ON attendance_record FOR SELECT
USING (
student_id IN (SELECT app_linked_student_ids())
AND EXISTS (
SELECT 1
FROM attendance_session sess
JOIN enrollment e
ON e.classroom_id = sess.classroom_id
AND e.student_id = attendance_record.student_id
WHERE sess.id = attendance_record.session_id
AND app_portal_visibility_allowed(
attendance_record.student_id,
sess.teacher_membership_id,
sess.subject_id,
'attendance'::visibility_data_type
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subject_grade_portal ON subject_grade;
--> statement-breakpoint
CREATE POLICY subject_grade_portal ON subject_grade FOR SELECT
USING (
student_id IN (SELECT app_linked_student_ids())
AND EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
JOIN enrollment e
ON e.classroom_id = c.id
AND e.student_id = subject_grade.student_id
WHERE ta.id = subject_grade.teaching_assignment_id
AND c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND app_portal_visibility_allowed(
subject_grade.student_id,
ta.teacher_membership_id,
ta.subject_id,
'grade'::visibility_data_type
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subject_grade_cutoff_portal ON subject_grade_cutoff;
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_portal ON subject_grade_cutoff FOR SELECT
USING (
EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
JOIN enrollment e ON e.classroom_id = c.id
WHERE ta.id = subject_grade_cutoff.teaching_assignment_id
AND e.student_id IN (SELECT app_linked_student_ids())
AND c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND app_portal_visibility_allowed(
e.student_id,
ta.teacher_membership_id,
ta.subject_id,
'grade'::visibility_data_type
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS grading_scheme_portal ON grading_scheme;
--> statement-breakpoint
CREATE POLICY grading_scheme_portal ON grading_scheme FOR SELECT
USING (
EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
JOIN enrollment e ON e.classroom_id = c.id
WHERE ta.id = grading_scheme.teaching_assignment_id
AND e.student_id IN (SELECT app_linked_student_ids())
AND c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND app_portal_visibility_allowed(
e.student_id,
ta.teacher_membership_id,
ta.subject_id,
'grade'::visibility_data_type
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS certificate_issuance_portal ON certificate_issuance;
--> statement-breakpoint
CREATE POLICY certificate_issuance_portal ON certificate_issuance FOR SELECT
USING (student_id IN (SELECT app_linked_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS home_visit_collection_portal ON home_visit_collection;
--> statement-breakpoint
CREATE POLICY home_visit_collection_portal ON home_visit_collection FOR SELECT
USING (
classroom_id IN (
SELECT e.classroom_id
FROM enrollment e
WHERE e.student_id IN (SELECT app_linked_student_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS leave_portal ON leave_request;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_portal_select ON leave_request;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_portal_insert ON leave_request;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_portal_delete ON leave_request;
--> statement-breakpoint
CREATE POLICY leave_portal_select ON leave_request FOR SELECT
USING (student_id IN (SELECT app_linked_student_ids()));
--> statement-breakpoint
CREATE POLICY leave_portal_insert ON leave_request FOR INSERT
WITH CHECK (
requested_by_account_id = app_current_account()
AND student_id IN (SELECT app_linked_student_ids())
AND status = 'submitted'
AND reviewed_by IS NULL
AND reviewed_at IS NULL
);
--> statement-breakpoint
CREATE POLICY leave_portal_delete ON leave_request FOR DELETE
USING (
requested_by_account_id = app_current_account()
AND student_id IN (SELECT app_linked_student_ids())
AND status = 'submitted'
);
--> statement-breakpoint
DROP POLICY IF EXISTS home_location_submission_portal ON home_location_submission;
--> statement-breakpoint
DROP POLICY IF EXISTS home_location_submission_portal_select ON home_location_submission;
--> statement-breakpoint
DROP POLICY IF EXISTS home_location_submission_portal_insert ON home_location_submission;
--> statement-breakpoint
DROP POLICY IF EXISTS home_location_submission_portal_update ON home_location_submission;
--> statement-breakpoint
CREATE POLICY home_location_submission_portal_select
ON home_location_submission FOR SELECT
USING (student_id IN (SELECT app_linked_student_ids()));
--> statement-breakpoint
CREATE POLICY home_location_submission_portal_insert
ON home_location_submission FOR INSERT
WITH CHECK (
submitted_by_account_id = app_current_account()
AND student_id IN (SELECT app_linked_student_ids())
AND EXISTS (
SELECT 1
FROM student s
WHERE s.id = home_location_submission.student_id
AND s.workspace_id = home_location_submission.workspace_id
AND s.school_id IS NULL
)
);
--> statement-breakpoint
CREATE POLICY home_location_submission_portal_update
ON home_location_submission FOR UPDATE
USING (student_id IN (SELECT app_linked_student_ids()))
WITH CHECK (
submitted_by_account_id = app_current_account()
AND student_id IN (SELECT app_linked_student_ids())
AND EXISTS (
SELECT 1
FROM student s
WHERE s.id = home_location_submission.student_id
AND s.workspace_id = home_location_submission.workspace_id
AND s.school_id IS NULL
)
);

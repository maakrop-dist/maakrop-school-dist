GRANT USAGE ON SCHEMA public TO app_rls;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_rls;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_rls;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_rls;
CREATE OR REPLACE FUNCTION app_current_account() RETURNS uuid
LANGUAGE sql STABLE AS $$ SELECT NULLIF(current_setting('app.current_account_id', true), '')::uuid $$;
CREATE OR REPLACE FUNCTION app_owned_workspace_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$ SELECT id FROM workspace WHERE owner_account_id = app_current_account() $$;
CREATE OR REPLACE FUNCTION app_linked_student_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT student_id FROM student_account WHERE account_id = app_current_account()
UNION
SELECT student_id FROM parent_link  WHERE account_id = app_current_account()
$$;
CREATE OR REPLACE FUNCTION app_managed_class_fund_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT m.fund_id
FROM class_fund_manager m
JOIN student_account sa ON sa.student_id = m.student_id
JOIN cohort_member cm ON cm.id = m.cohort_member_id AND cm.student_id = m.student_id
JOIN class_fund f ON f.id = m.fund_id AND f.cohort_id = cm.cohort_id
WHERE sa.account_id = app_current_account()
AND m.status = 'active'
AND cm.status = 'active'
$$;
REVOKE ALL ON FUNCTION app_managed_class_fund_ids() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_managed_class_fund_ids() TO app_rls;
CREATE OR REPLACE FUNCTION app_teacher_school_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT school_id FROM teacher_membership
WHERE account_id = app_current_account() AND status = 'active' AND school_id IS NOT NULL
$$;
CREATE OR REPLACE FUNCTION app_registrar_school_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT school_id FROM registrar_membership
WHERE account_id = app_current_account() AND status = 'active'
$$;
CREATE OR REPLACE FUNCTION app_student_school_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT DISTINCT s.school_id FROM student_account sa
JOIN student s ON s.id = sa.student_id
WHERE sa.account_id = app_current_account() AND s.school_id IS NOT NULL
$$;
CREATE OR REPLACE FUNCTION app_parent_school_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT DISTINCT s.school_id FROM parent_link pl
JOIN student s ON s.id = pl.student_id
WHERE pl.account_id = app_current_account() AND s.school_id IS NOT NULL
$$;
CREATE OR REPLACE FUNCTION app_school_classroom_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT ta.classroom_id FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
JOIN classroom c ON c.id = ta.classroom_id AND c.school_id = tm.school_id
WHERE tm.account_id = app_current_account() AND tm.status = 'active' AND tm.school_id IS NOT NULL
UNION
SELECT ha.classroom_id FROM homeroom_assignment ha
JOIN teacher_membership tm ON tm.id = ha.teacher_membership_id
JOIN classroom c ON c.id = ha.classroom_id AND c.school_id = tm.school_id
WHERE tm.account_id = app_current_account() AND tm.status = 'active' AND tm.school_id IS NOT NULL
$$;
ALTER TABLE student ENABLE ROW LEVEL SECURITY;
ALTER TABLE student FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS student_teacher ON student;
DROP POLICY IF EXISTS student_portal ON student;
DROP POLICY IF EXISTS student_registrar ON student;
DROP POLICY IF EXISTS student_school_teacher ON student;
DROP POLICY IF EXISTS student_class_fund_manager_read ON student;
CREATE POLICY student_teacher ON student
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY student_portal ON student
USING (id IN (SELECT app_linked_student_ids()));
CREATE POLICY student_class_fund_manager_read ON student FOR SELECT
USING (id IN (
SELECT cm.student_id
FROM cohort_member cm
JOIN class_fund f ON f.cohort_id = cm.cohort_id
WHERE f.id IN (SELECT app_managed_class_fund_ids())
));
CREATE POLICY student_registrar ON student
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY student_school_teacher ON student
FOR SELECT USING (id IN (SELECT student_id FROM enrollment
WHERE classroom_id IN (SELECT app_school_classroom_ids())));
ALTER TABLE enrollment ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollment FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS enrollment_teacher ON enrollment;
DROP POLICY IF EXISTS enrollment_portal ON enrollment;
DROP POLICY IF EXISTS enrollment_registrar ON enrollment;
DROP POLICY IF EXISTS enrollment_school_teacher ON enrollment;
CREATE POLICY enrollment_teacher ON enrollment
USING      (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY enrollment_portal ON enrollment
USING (student_id IN (SELECT app_linked_student_ids()));
CREATE POLICY enrollment_registrar ON enrollment
USING      (classroom_id IN (SELECT id FROM classroom WHERE school_id IN (SELECT app_registrar_school_ids())))
WITH CHECK (classroom_id IN (SELECT id FROM classroom WHERE school_id IN (SELECT app_registrar_school_ids())));
CREATE POLICY enrollment_school_teacher ON enrollment
FOR SELECT USING (classroom_id IN (SELECT app_school_classroom_ids()));
ALTER TABLE assessment ENABLE ROW LEVEL SECURITY;
ALTER TABLE assessment FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS assessment_teacher ON assessment;
DROP POLICY IF EXISTS assessment_portal ON assessment;
CREATE POLICY assessment_teacher ON assessment
USING      (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY assessment_portal ON assessment
USING (classroom_id IN (SELECT classroom_id FROM enrollment WHERE student_id IN (SELECT app_linked_student_ids())));
ALTER TABLE score ENABLE ROW LEVEL SECURITY;
ALTER TABLE score FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS score_teacher ON score;
DROP POLICY IF EXISTS score_portal ON score;
CREATE POLICY score_teacher ON score
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY score_portal ON score
USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE attendance_session ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_session FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS attendance_session_teacher ON attendance_session;
DROP POLICY IF EXISTS attendance_session_portal ON attendance_session;
CREATE POLICY attendance_session_teacher ON attendance_session
USING      (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY attendance_session_portal ON attendance_session
USING (classroom_id IN (SELECT classroom_id FROM enrollment WHERE student_id IN (SELECT app_linked_student_ids())));
ALTER TABLE attendance_record ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_record FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS attendance_record_teacher ON attendance_record;
DROP POLICY IF EXISTS attendance_record_portal ON attendance_record;
CREATE POLICY attendance_record_teacher ON attendance_record
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY attendance_record_portal ON attendance_record
USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE leave_reason ENABLE ROW LEVEL SECURITY;
ALTER TABLE leave_reason FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS leave_reason_teacher ON leave_reason;
DROP POLICY IF EXISTS leave_reason_app_read ON leave_reason;
DROP POLICY IF EXISTS leave_reason_app_insert ON leave_reason;
DROP POLICY IF EXISTS leave_reason_app_update ON leave_reason;
DROP POLICY IF EXISTS leave_reason_app_delete ON leave_reason;
CREATE POLICY leave_reason_app_read ON leave_reason
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
CREATE POLICY leave_reason_app_insert ON leave_reason
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
CREATE POLICY leave_reason_app_update ON leave_reason
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
CREATE POLICY leave_reason_app_delete ON leave_reason
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
ALTER TABLE signature_set ENABLE ROW LEVEL SECURITY;
ALTER TABLE signature_set FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS signature_set_teacher ON signature_set;
DROP POLICY IF EXISTS signature_set_app_read ON signature_set;
DROP POLICY IF EXISTS signature_set_app_insert ON signature_set;
DROP POLICY IF EXISTS signature_set_app_update ON signature_set;
DROP POLICY IF EXISTS signature_set_app_delete ON signature_set;
CREATE POLICY signature_set_app_read ON signature_set
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
CREATE POLICY signature_set_app_insert ON signature_set
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
CREATE POLICY signature_set_app_update ON signature_set
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
CREATE POLICY signature_set_app_delete ON signature_set
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
ALTER TABLE no_class_day ENABLE ROW LEVEL SECURITY;
ALTER TABLE no_class_day FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS no_class_day_teacher ON no_class_day;
DROP POLICY IF EXISTS no_class_day_app_read ON no_class_day;
DROP POLICY IF EXISTS no_class_day_app_insert ON no_class_day;
DROP POLICY IF EXISTS no_class_day_app_update ON no_class_day;
DROP POLICY IF EXISTS no_class_day_app_delete ON no_class_day;
CREATE POLICY no_class_day_app_read ON no_class_day
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
CREATE POLICY no_class_day_app_insert ON no_class_day
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
CREATE POLICY no_class_day_app_update ON no_class_day
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
CREATE POLICY no_class_day_app_delete ON no_class_day
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
ALTER TABLE cohort_classroom ENABLE ROW LEVEL SECURITY;
ALTER TABLE cohort_classroom FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS cohort_classroom_teacher ON cohort_classroom;
DROP POLICY IF EXISTS cohort_classroom_class_fund_manager_read ON cohort_classroom;
CREATE POLICY cohort_classroom_teacher ON cohort_classroom
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE cohort_member ENABLE ROW LEVEL SECURITY;
ALTER TABLE cohort_member FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS cohort_member_teacher ON cohort_member;
DROP POLICY IF EXISTS cohort_member_class_fund_manager_read ON cohort_member;
CREATE POLICY cohort_member_teacher ON cohort_member
USING      (cohort_id IN (SELECT id FROM cohort_classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (cohort_id IN (SELECT id FROM cohort_classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY cohort_member_class_fund_manager_read ON cohort_member FOR SELECT
USING (cohort_id IN (SELECT cohort_id FROM class_fund WHERE id IN (SELECT app_managed_class_fund_ids())));
DROP POLICY IF EXISTS cohort_classroom_registrar ON cohort_classroom;
DROP POLICY IF EXISTS cohort_classroom_school_teacher_read ON cohort_classroom;
CREATE POLICY cohort_classroom_registrar ON cohort_classroom
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY cohort_classroom_school_teacher_read ON cohort_classroom FOR SELECT
USING (id IN (SELECT c.cohort_id FROM classroom c WHERE c.cohort_id IS NOT NULL AND c.id IN (SELECT app_school_classroom_ids())));
DROP POLICY IF EXISTS cohort_member_registrar ON cohort_member;
DROP POLICY IF EXISTS cohort_member_school_teacher_read ON cohort_member;
CREATE POLICY cohort_member_registrar ON cohort_member
USING      (cohort_id IN (SELECT id FROM cohort_classroom WHERE school_id IN (SELECT app_registrar_school_ids())))
WITH CHECK (cohort_id IN (SELECT id FROM cohort_classroom WHERE school_id IN (SELECT app_registrar_school_ids())));
CREATE POLICY cohort_member_school_teacher_read ON cohort_member FOR SELECT
USING (cohort_id IN (SELECT c.cohort_id FROM classroom c WHERE c.cohort_id IS NOT NULL AND c.id IN (SELECT app_school_classroom_ids())));
ALTER TABLE score_policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE score_policy FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS score_policy_teacher ON score_policy;
DROP POLICY IF EXISTS score_policy_school_teacher ON score_policy;
CREATE POLICY score_policy_teacher ON score_policy
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))));
CREATE POLICY score_policy_school_teacher ON score_policy
USING      (teaching_assignment_id IN (SELECT ta.id FROM teaching_assignment ta WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids()) AND ta.classroom_id IN (SELECT app_school_classroom_ids())))
WITH CHECK (teaching_assignment_id IN (SELECT ta.id FROM teaching_assignment ta WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids()) AND ta.classroom_id IN (SELECT app_school_classroom_ids())));
ALTER TABLE grade_finalization ENABLE ROW LEVEL SECURITY;
ALTER TABLE grade_finalization FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS grade_finalization_teacher ON grade_finalization;
DROP POLICY IF EXISTS grade_finalization_school_teacher ON grade_finalization;
CREATE POLICY grade_finalization_teacher ON grade_finalization
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))));
CREATE POLICY grade_finalization_school_teacher ON grade_finalization
FOR ALL TO app_rls
USING      (teaching_assignment_id IN (SELECT ta.id FROM teaching_assignment ta WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids()) AND ta.classroom_id IN (SELECT app_school_classroom_ids())))
WITH CHECK (teaching_assignment_id IN (SELECT ta.id FROM teaching_assignment ta WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids()) AND ta.classroom_id IN (SELECT app_school_classroom_ids())));
ALTER TABLE grade_finalization_result ENABLE ROW LEVEL SECURITY;
ALTER TABLE grade_finalization_result FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS grade_finalization_result_teacher ON grade_finalization_result;
DROP POLICY IF EXISTS grade_finalization_result_school_teacher ON grade_finalization_result;
CREATE POLICY grade_finalization_result_teacher ON grade_finalization_result
USING      (finalization_id IN (SELECT id FROM grade_finalization WHERE teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))))
WITH CHECK (finalization_id IN (SELECT id FROM grade_finalization WHERE teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))));
CREATE POLICY grade_finalization_result_school_teacher ON grade_finalization_result
FOR ALL TO app_rls
USING      (finalization_id IN (SELECT gf.id FROM grade_finalization gf JOIN teaching_assignment ta ON ta.id = gf.teaching_assignment_id WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids()) AND ta.classroom_id IN (SELECT app_school_classroom_ids())))
WITH CHECK (finalization_id IN (SELECT gf.id FROM grade_finalization gf JOIN teaching_assignment ta ON ta.id = gf.teaching_assignment_id WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids()) AND ta.classroom_id IN (SELECT app_school_classroom_ids())));
ALTER TABLE learning_unit ENABLE ROW LEVEL SECURITY;
ALTER TABLE learning_unit FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS learning_unit_teacher ON learning_unit;
DROP POLICY IF EXISTS learning_unit_app_read ON learning_unit;
DROP POLICY IF EXISTS learning_unit_app_insert ON learning_unit;
DROP POLICY IF EXISTS learning_unit_app_update ON learning_unit;
DROP POLICY IF EXISTS learning_unit_app_delete ON learning_unit;
CREATE POLICY learning_unit_app_read ON learning_unit
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
CREATE POLICY learning_unit_app_insert ON learning_unit
FOR INSERT TO app_rls
WITH CHECK (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = learning_unit.teacher_membership_id AND tm.school_id = learning_unit.school_id AND tm.account_id = app_current_account() AND tm.status = 'active')
);
CREATE POLICY learning_unit_app_update ON learning_unit
FOR UPDATE TO app_rls
USING (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = learning_unit.teacher_membership_id AND tm.school_id = learning_unit.school_id AND tm.account_id = app_current_account() AND tm.status = 'active')
)
WITH CHECK (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = learning_unit.teacher_membership_id AND tm.school_id = learning_unit.school_id AND tm.account_id = app_current_account() AND tm.status = 'active')
);
CREATE POLICY learning_unit_app_delete ON learning_unit
FOR DELETE TO app_rls
USING (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = learning_unit.teacher_membership_id AND tm.school_id = learning_unit.school_id AND tm.account_id = app_current_account() AND tm.status = 'active')
);
ALTER TABLE leave_request ENABLE ROW LEVEL SECURITY;
ALTER TABLE leave_request FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS leave_teacher ON leave_request;
DROP POLICY IF EXISTS leave_portal ON leave_request;
CREATE POLICY leave_teacher ON leave_request
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY leave_portal ON leave_request
USING (student_id IN (SELECT app_linked_student_ids()))
WITH CHECK (requested_by_account_id = app_current_account()
AND student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE subject_grade ENABLE ROW LEVEL SECURITY;
ALTER TABLE subject_grade FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS subject_grade_teacher ON subject_grade;
DROP POLICY IF EXISTS subject_grade_portal ON subject_grade;
CREATE POLICY subject_grade_teacher ON subject_grade
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY subject_grade_portal ON subject_grade
USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE subject_grade_cutoff ENABLE ROW LEVEL SECURITY;
ALTER TABLE subject_grade_cutoff FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS subject_grade_cutoff_teacher ON subject_grade_cutoff;
DROP POLICY IF EXISTS subject_grade_cutoff_portal ON subject_grade_cutoff;
CREATE POLICY subject_grade_cutoff_teacher ON subject_grade_cutoff
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))));
CREATE POLICY subject_grade_cutoff_portal ON subject_grade_cutoff
USING (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT classroom_id FROM enrollment WHERE student_id IN (SELECT app_linked_student_ids()))));
ALTER TABLE grading_scheme ENABLE ROW LEVEL SECURITY;
ALTER TABLE grading_scheme FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS grading_scheme_teacher ON grading_scheme;
DROP POLICY IF EXISTS grading_scheme_portal ON grading_scheme;
CREATE POLICY grading_scheme_teacher ON grading_scheme
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))));
CREATE POLICY grading_scheme_portal ON grading_scheme
USING (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE classroom_id IN (SELECT classroom_id FROM enrollment WHERE student_id IN (SELECT app_linked_student_ids()))));
ALTER TABLE certificate_template ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificate_template FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS certificate_template_teacher ON certificate_template;
CREATE POLICY certificate_template_teacher ON certificate_template
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE certificate_batch ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificate_batch FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS certificate_batch_teacher ON certificate_batch;
CREATE POLICY certificate_batch_teacher ON certificate_batch
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE certificate_counter ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificate_counter FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS certificate_counter_teacher ON certificate_counter;
CREATE POLICY certificate_counter_teacher ON certificate_counter
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE certificate_issuance ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificate_issuance FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS certificate_issuance_teacher ON certificate_issuance;
DROP POLICY IF EXISTS certificate_issuance_portal ON certificate_issuance;
CREATE POLICY certificate_issuance_teacher ON certificate_issuance
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY certificate_issuance_portal ON certificate_issuance
USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE classroom_advisor ENABLE ROW LEVEL SECURITY;
ALTER TABLE classroom_advisor FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS classroom_advisor_teacher ON classroom_advisor;
CREATE POLICY classroom_advisor_teacher ON classroom_advisor
USING      (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
ALTER TABLE home_visit_collection ENABLE ROW LEVEL SECURITY;
ALTER TABLE home_visit_collection FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS home_visit_collection_teacher ON home_visit_collection;
DROP POLICY IF EXISTS home_visit_collection_portal ON home_visit_collection;
CREATE POLICY home_visit_collection_teacher ON home_visit_collection
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY home_visit_collection_portal ON home_visit_collection
USING (classroom_id IN (SELECT classroom_id FROM enrollment WHERE student_id IN (SELECT app_linked_student_ids())));
ALTER TABLE home_location_submission ENABLE ROW LEVEL SECURITY;
ALTER TABLE home_location_submission FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS home_location_submission_teacher ON home_location_submission;
DROP POLICY IF EXISTS home_location_submission_portal ON home_location_submission;
CREATE POLICY home_location_submission_teacher ON home_location_submission
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY home_location_submission_portal ON home_location_submission
USING (student_id IN (SELECT app_linked_student_ids()))
WITH CHECK (submitted_by_account_id = app_current_account() AND student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE home_visit_form_template ENABLE ROW LEVEL SECURITY;
ALTER TABLE home_visit_form_template FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS home_visit_form_template_teacher ON home_visit_form_template;
CREATE POLICY home_visit_form_template_teacher ON home_visit_form_template
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE home_visit_form_response ENABLE ROW LEVEL SECURITY;
ALTER TABLE home_visit_form_response FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS home_visit_form_response_teacher ON home_visit_form_response;
CREATE POLICY home_visit_form_response_teacher ON home_visit_form_response
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE home_visit_plan_day ENABLE ROW LEVEL SECURITY;
ALTER TABLE home_visit_plan_day FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS home_visit_plan_day_teacher ON home_visit_plan_day;
CREATE POLICY home_visit_plan_day_teacher ON home_visit_plan_day
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE home_visit_assignment ENABLE ROW LEVEL SECURITY;
ALTER TABLE home_visit_assignment FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS home_visit_assignment_teacher ON home_visit_assignment;
CREATE POLICY home_visit_assignment_teacher ON home_visit_assignment
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE combined_group ENABLE ROW LEVEL SECURITY;
ALTER TABLE combined_group FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS combined_group_teacher ON combined_group;
DROP POLICY IF EXISTS combined_group_app_read ON combined_group;
DROP POLICY IF EXISTS combined_group_app_insert ON combined_group;
DROP POLICY IF EXISTS combined_group_app_update ON combined_group;
DROP POLICY IF EXISTS combined_group_app_delete ON combined_group;
CREATE POLICY combined_group_app_read ON combined_group
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
CREATE POLICY combined_group_app_insert ON combined_group
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
);
CREATE POLICY combined_group_app_update ON combined_group
FOR UPDATE TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
)
WITH CHECK (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
);
CREATE POLICY combined_group_app_delete ON combined_group
FOR DELETE TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
);
ALTER TABLE assessment_group ENABLE ROW LEVEL SECURITY;
ALTER TABLE assessment_group FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS assessment_group_teacher ON assessment_group;
CREATE POLICY assessment_group_teacher ON assessment_group
USING      (assessment_id IN (SELECT id FROM assessment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))))
WITH CHECK (assessment_id IN (SELECT id FROM assessment WHERE classroom_id IN (SELECT id FROM classroom WHERE workspace_id IN (SELECT app_owned_workspace_ids()))));
ALTER TABLE assessment_group_member ENABLE ROW LEVEL SECURITY;
ALTER TABLE assessment_group_member FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS assessment_group_member_teacher ON assessment_group_member;
CREATE POLICY assessment_group_member_teacher ON assessment_group_member
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
ALTER TABLE savings_classroom_setting ENABLE ROW LEVEL SECURITY;
ALTER TABLE savings_classroom_setting FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS savings_classroom_setting_teacher ON savings_classroom_setting;
CREATE POLICY savings_classroom_setting_teacher ON savings_classroom_setting
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE savings_account ENABLE ROW LEVEL SECURITY;
ALTER TABLE savings_account FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS savings_account_teacher ON savings_account;
DROP POLICY IF EXISTS savings_account_portal ON savings_account;
CREATE POLICY savings_account_teacher ON savings_account
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY savings_account_portal ON savings_account
FOR SELECT USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE savings_txn ENABLE ROW LEVEL SECURITY;
ALTER TABLE savings_txn FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS savings_txn_teacher ON savings_txn;
DROP POLICY IF EXISTS savings_txn_portal ON savings_txn;
CREATE POLICY savings_txn_teacher ON savings_txn
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY savings_txn_portal ON savings_txn
FOR SELECT USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE savings_interest_period ENABLE ROW LEVEL SECURITY;
ALTER TABLE savings_interest_period FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS savings_interest_period_teacher ON savings_interest_period;
CREATE POLICY savings_interest_period_teacher ON savings_interest_period
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY cohort_classroom_class_fund_manager_read ON cohort_classroom FOR SELECT
USING (id IN (SELECT cohort_id FROM class_fund WHERE id IN (SELECT app_managed_class_fund_ids())));
ALTER TABLE class_fund ENABLE ROW LEVEL SECURITY;
ALTER TABLE class_fund FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS class_fund_teacher ON class_fund;
DROP POLICY IF EXISTS class_fund_manager_read ON class_fund;
CREATE POLICY class_fund_teacher ON class_fund
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY class_fund_manager_read ON class_fund
FOR SELECT USING (id IN (SELECT app_managed_class_fund_ids()));
ALTER TABLE class_fund_collection ENABLE ROW LEVEL SECURITY;
ALTER TABLE class_fund_collection FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS class_fund_collection_teacher ON class_fund_collection;
DROP POLICY IF EXISTS class_fund_collection_manager_read ON class_fund_collection;
DROP POLICY IF EXISTS class_fund_collection_manager_insert ON class_fund_collection;
DROP POLICY IF EXISTS class_fund_collection_manager_update ON class_fund_collection;
CREATE POLICY class_fund_collection_teacher ON class_fund_collection
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY class_fund_collection_manager_read ON class_fund_collection
FOR SELECT USING (fund_id IN (SELECT app_managed_class_fund_ids()));
CREATE POLICY class_fund_collection_manager_insert ON class_fund_collection
FOR INSERT WITH CHECK (fund_id IN (SELECT app_managed_class_fund_ids()));
CREATE POLICY class_fund_collection_manager_update ON class_fund_collection
FOR UPDATE
USING      (fund_id IN (SELECT app_managed_class_fund_ids()))
WITH CHECK (fund_id IN (SELECT app_managed_class_fund_ids()));
ALTER TABLE class_fund_collection_member ENABLE ROW LEVEL SECURITY;
ALTER TABLE class_fund_collection_member FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS class_fund_collection_member_teacher ON class_fund_collection_member;
DROP POLICY IF EXISTS class_fund_collection_member_manager_read ON class_fund_collection_member;
DROP POLICY IF EXISTS class_fund_collection_member_manager_insert ON class_fund_collection_member;
DROP POLICY IF EXISTS class_fund_collection_member_manager_update ON class_fund_collection_member;
CREATE POLICY class_fund_collection_member_teacher ON class_fund_collection_member
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY class_fund_collection_member_manager_read ON class_fund_collection_member
FOR SELECT USING (fund_id IN (SELECT app_managed_class_fund_ids()));
CREATE POLICY class_fund_collection_member_manager_insert ON class_fund_collection_member
FOR INSERT WITH CHECK (fund_id IN (SELECT app_managed_class_fund_ids()));
CREATE POLICY class_fund_collection_member_manager_update ON class_fund_collection_member
FOR UPDATE
USING      (fund_id IN (SELECT app_managed_class_fund_ids()))
WITH CHECK (fund_id IN (SELECT app_managed_class_fund_ids()));
ALTER TABLE class_fund_manager ENABLE ROW LEVEL SECURITY;
ALTER TABLE class_fund_manager FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS class_fund_manager_teacher ON class_fund_manager;
DROP POLICY IF EXISTS class_fund_manager_student_read ON class_fund_manager;
DROP POLICY IF EXISTS class_fund_manager_student_update ON class_fund_manager;
CREATE POLICY class_fund_manager_teacher ON class_fund_manager
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY class_fund_manager_student_read ON class_fund_manager
FOR SELECT USING (student_id IN (SELECT student_id FROM student_account WHERE account_id = app_current_account()));
CREATE POLICY class_fund_manager_student_update ON class_fund_manager
FOR UPDATE
USING      (student_id IN (SELECT student_id FROM student_account WHERE account_id = app_current_account()))
WITH CHECK (student_id IN (SELECT student_id FROM student_account WHERE account_id = app_current_account()));
ALTER TABLE class_fund_transaction ENABLE ROW LEVEL SECURITY;
ALTER TABLE class_fund_transaction FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS class_fund_transaction_teacher_read ON class_fund_transaction;
DROP POLICY IF EXISTS class_fund_transaction_teacher_insert ON class_fund_transaction;
DROP POLICY IF EXISTS class_fund_transaction_manager_read ON class_fund_transaction;
DROP POLICY IF EXISTS class_fund_transaction_manager_insert ON class_fund_transaction;
CREATE POLICY class_fund_transaction_teacher_read ON class_fund_transaction
FOR SELECT USING (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY class_fund_transaction_teacher_insert ON class_fund_transaction
FOR INSERT WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
CREATE POLICY class_fund_transaction_manager_read ON class_fund_transaction
FOR SELECT USING (fund_id IN (SELECT app_managed_class_fund_ids()));
CREATE POLICY class_fund_transaction_manager_insert ON class_fund_transaction
FOR INSERT WITH CHECK (fund_id IN (SELECT app_managed_class_fund_ids()));
ALTER TABLE school_invite ENABLE ROW LEVEL SECURITY;
ALTER TABLE school_invite FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_invite_registrar ON school_invite;
CREATE POLICY school_invite_registrar ON school_invite
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE OR REPLACE FUNCTION app_teacher_membership_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT id FROM teacher_membership WHERE account_id = app_current_account() AND status = 'active'
$$;
DROP POLICY IF EXISTS assessment_school_teacher ON assessment;
CREATE POLICY assessment_school_teacher ON assessment
USING      (teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids()))
WITH CHECK (teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids()));
DROP POLICY IF EXISTS score_school_teacher ON score;
CREATE POLICY score_school_teacher ON score
USING      (assessment_id IN (SELECT id FROM assessment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (assessment_id IN (SELECT id FROM assessment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS assessment_group_school_teacher ON assessment_group;
CREATE POLICY assessment_group_school_teacher ON assessment_group
USING      (assessment_id IN (SELECT id FROM assessment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (assessment_id IN (SELECT id FROM assessment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS assessment_group_member_school_teacher ON assessment_group_member;
CREATE POLICY assessment_group_member_school_teacher ON assessment_group_member
USING      (assessment_id IN (SELECT id FROM assessment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (assessment_id IN (SELECT id FROM assessment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS attendance_session_school_teacher ON attendance_session;
CREATE POLICY attendance_session_school_teacher ON attendance_session
USING      (teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids()))
WITH CHECK (teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids()));
DROP POLICY IF EXISTS attendance_record_school_teacher ON attendance_record;
CREATE POLICY attendance_record_school_teacher ON attendance_record
USING      (session_id IN (SELECT id FROM attendance_session WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (session_id IN (SELECT id FROM attendance_session WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS subject_grade_school_teacher ON subject_grade;
CREATE POLICY subject_grade_school_teacher ON subject_grade
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS subject_grade_cutoff_school_teacher ON subject_grade_cutoff;
CREATE POLICY subject_grade_cutoff_school_teacher ON subject_grade_cutoff
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS grading_scheme_school_teacher ON grading_scheme;
CREATE POLICY grading_scheme_school_teacher ON grading_scheme
USING      (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())))
WITH CHECK (teaching_assignment_id IN (SELECT id FROM teaching_assignment WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())));
DROP POLICY IF EXISTS leave_school_teacher ON leave_request;
CREATE POLICY leave_school_teacher ON leave_request
USING      (student_id IN (SELECT student_id FROM enrollment WHERE classroom_id IN (SELECT app_school_classroom_ids())))
WITH CHECK (student_id IN (SELECT student_id FROM enrollment WHERE classroom_id IN (SELECT app_school_classroom_ids())));
CREATE OR REPLACE FUNCTION app_homeroom_classroom_ids() RETURNS SETOF uuid
LANGUAGE sql STABLE AS $$
SELECT ha.classroom_id FROM homeroom_assignment ha
JOIN teacher_membership tm ON tm.id = ha.teacher_membership_id
WHERE tm.account_id = app_current_account() AND tm.status = 'active'
$$;
CREATE OR REPLACE FUNCTION app_homeroom_can_view(cid uuid, dt homeroom_data_type) RETURNS boolean
LANGUAGE sql STABLE AS $$
SELECT cid IN (SELECT app_homeroom_classroom_ids())
AND EXISTS (SELECT 1 FROM homeroom_permission hp WHERE hp.classroom_id = cid AND hp.data_type = dt AND hp.can_view)
$$;
DROP POLICY IF EXISTS attendance_session_homeroom ON attendance_session;
CREATE POLICY attendance_session_homeroom ON attendance_session FOR SELECT
USING (app_homeroom_can_view(classroom_id, 'attendance'));
DROP POLICY IF EXISTS attendance_record_homeroom ON attendance_record;
CREATE POLICY attendance_record_homeroom ON attendance_record FOR SELECT
USING (session_id IN (SELECT s.id FROM attendance_session s WHERE app_homeroom_can_view(s.classroom_id, 'attendance')));
DROP POLICY IF EXISTS assessment_homeroom ON assessment;
CREATE POLICY assessment_homeroom ON assessment FOR SELECT
USING (app_homeroom_can_view(classroom_id, 'grade'));
DROP POLICY IF EXISTS score_homeroom ON score;
CREATE POLICY score_homeroom ON score FOR SELECT
USING (assessment_id IN (SELECT a.id FROM assessment a WHERE app_homeroom_can_view(a.classroom_id, 'grade')));
DROP POLICY IF EXISTS subject_grade_homeroom ON subject_grade;
CREATE POLICY subject_grade_homeroom ON subject_grade FOR SELECT
USING (teaching_assignment_id IN (SELECT ta.id FROM teaching_assignment ta WHERE app_homeroom_can_view(ta.classroom_id, 'grade')));
ALTER TABLE submission ENABLE ROW LEVEL SECURITY;
ALTER TABLE submission FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS submission_teacher_read ON submission;
DROP POLICY IF EXISTS submission_teacher_insert ON submission;
DROP POLICY IF EXISTS submission_registrar_read ON submission;
DROP POLICY IF EXISTS submission_registrar_update ON submission;
CREATE POLICY submission_teacher_read ON submission FOR SELECT
USING (teacher_membership_id IN (SELECT app_teacher_membership_ids()));
CREATE POLICY submission_teacher_insert ON submission FOR INSERT
WITH CHECK (teacher_membership_id IN (SELECT app_teacher_membership_ids()));
CREATE POLICY submission_registrar_read ON submission FOR SELECT
USING (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY submission_registrar_update ON submission FOR UPDATE
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
ALTER TABLE custom_form ENABLE ROW LEVEL SECURITY;
ALTER TABLE custom_form FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS custom_form_registrar ON custom_form;
DROP POLICY IF EXISTS custom_form_teacher_read ON custom_form;
CREATE POLICY custom_form_registrar ON custom_form
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY custom_form_teacher_read ON custom_form FOR SELECT
USING (status <> 'draft' AND school_id IN (SELECT app_teacher_school_ids()));
ALTER TABLE custom_form_field ENABLE ROW LEVEL SECURITY;
ALTER TABLE custom_form_field FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS custom_form_field_registrar ON custom_form_field;
DROP POLICY IF EXISTS custom_form_field_teacher_read ON custom_form_field;
CREATE POLICY custom_form_field_registrar ON custom_form_field
USING      (form_id IN (SELECT id FROM custom_form WHERE school_id IN (SELECT app_registrar_school_ids())))
WITH CHECK (form_id IN (SELECT id FROM custom_form WHERE school_id IN (SELECT app_registrar_school_ids())));
CREATE POLICY custom_form_field_teacher_read ON custom_form_field FOR SELECT
USING (form_id IN (SELECT id FROM custom_form WHERE status <> 'draft' AND school_id IN (SELECT app_teacher_school_ids())));
ALTER TABLE custom_form_entry ENABLE ROW LEVEL SECURITY;
ALTER TABLE custom_form_entry FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS custom_form_entry_teacher ON custom_form_entry;
DROP POLICY IF EXISTS custom_form_entry_registrar_read ON custom_form_entry;
CREATE POLICY custom_form_entry_teacher ON custom_form_entry
USING      (teacher_membership_id IN (SELECT app_teacher_membership_ids()))
WITH CHECK (teacher_membership_id IN (SELECT app_teacher_membership_ids()));
CREATE POLICY custom_form_entry_registrar_read ON custom_form_entry FOR SELECT
USING (status = 'submitted' AND form_id IN (SELECT id FROM custom_form WHERE school_id IN (SELECT app_registrar_school_ids())));
ALTER TABLE grading_window ENABLE ROW LEVEL SECURITY;
ALTER TABLE grading_window FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS grading_window_registrar ON grading_window;
DROP POLICY IF EXISTS grading_window_teacher_read ON grading_window;
CREATE POLICY grading_window_registrar ON grading_window
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY grading_window_teacher_read ON grading_window FOR SELECT
USING (school_id IN (SELECT app_teacher_school_ids()));
ALTER TABLE grading_window_exception ENABLE ROW LEVEL SECURITY;
ALTER TABLE grading_window_exception FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS grading_window_exception_registrar ON grading_window_exception;
DROP POLICY IF EXISTS grading_window_exception_teacher_read ON grading_window_exception;
CREATE POLICY grading_window_exception_registrar ON grading_window_exception
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY grading_window_exception_teacher_read ON grading_window_exception FOR SELECT
USING (teacher_membership_id IN (SELECT app_teacher_membership_ids()));
ALTER TABLE promotion_run ENABLE ROW LEVEL SECURITY;
ALTER TABLE promotion_run FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS promotion_run_registrar ON promotion_run;
DROP POLICY IF EXISTS promotion_run_owner ON promotion_run;
CREATE POLICY promotion_run_registrar ON promotion_run
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY promotion_run_owner ON promotion_run
USING      (workspace_id IN (SELECT app_owned_workspace_ids()))
WITH CHECK (workspace_id IN (SELECT app_owned_workspace_ids()));
ALTER TABLE enrollment_change_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollment_change_log FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS enrollment_change_log_registrar ON enrollment_change_log;
DROP POLICY IF EXISTS enrollment_change_log_owner ON enrollment_change_log;
CREATE POLICY enrollment_change_log_registrar ON enrollment_change_log
USING      (student_id IN (SELECT id FROM student WHERE school_id IN (SELECT app_registrar_school_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE school_id IN (SELECT app_registrar_school_ids())));
CREATE POLICY enrollment_change_log_owner ON enrollment_change_log
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
ALTER TABLE study_suspension ENABLE ROW LEVEL SECURITY;
ALTER TABLE study_suspension FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS study_suspension_registrar ON study_suspension;
DROP POLICY IF EXISTS study_suspension_owner ON study_suspension;
DROP POLICY IF EXISTS study_suspension_school_teacher ON study_suspension;
DROP POLICY IF EXISTS study_suspension_portal ON study_suspension;
CREATE POLICY study_suspension_registrar ON study_suspension
USING      (student_id IN (SELECT id FROM student WHERE school_id IN (SELECT app_registrar_school_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE school_id IN (SELECT app_registrar_school_ids())));
CREATE POLICY study_suspension_owner ON study_suspension
USING      (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())))
WITH CHECK (student_id IN (SELECT id FROM student WHERE workspace_id IN (SELECT app_owned_workspace_ids())));
CREATE POLICY study_suspension_school_teacher ON study_suspension
FOR SELECT USING (student_id IN (SELECT student_id FROM enrollment WHERE classroom_id IN (SELECT app_school_classroom_ids())));
CREATE POLICY study_suspension_portal ON study_suspension
FOR SELECT USING (student_id IN (SELECT app_linked_student_ids()));
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS audit_log_registrar ON audit_log;
DROP POLICY IF EXISTS audit_log_self_insert ON audit_log;
CREATE POLICY audit_log_registrar ON audit_log
FOR SELECT USING (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY audit_log_self_insert ON audit_log
FOR INSERT WITH CHECK (actor_account_id = app_current_account());
ALTER TABLE teaching_assignment_request ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_assignment_request FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS teaching_assignment_request_teacher_read ON teaching_assignment_request;
DROP POLICY IF EXISTS teaching_assignment_request_teacher_insert ON teaching_assignment_request;
DROP POLICY IF EXISTS teaching_assignment_request_teacher_update ON teaching_assignment_request;
DROP POLICY IF EXISTS teaching_assignment_request_registrar_read ON teaching_assignment_request;
DROP POLICY IF EXISTS teaching_assignment_request_registrar_update ON teaching_assignment_request;
CREATE POLICY teaching_assignment_request_teacher_read ON teaching_assignment_request
FOR SELECT TO app_rls
USING (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND school_id IN (SELECT app_teacher_school_ids())
);
CREATE POLICY teaching_assignment_request_teacher_insert ON teaching_assignment_request
FOR INSERT TO app_rls
WITH CHECK (
status = 'pending'
AND reviewed_by IS NULL
AND reviewed_at IS NULL
AND approved_teaching_assignment_id IS NULL
AND teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND school_id IN (SELECT app_teacher_school_ids())
AND school_id IN (SELECT id FROM school WHERE allow_teacher_self_assign)
AND subject_id IN (SELECT id FROM subject WHERE school_id = teaching_assignment_request.school_id)
AND classroom_id IN (
SELECT id FROM classroom
WHERE school_id = teaching_assignment_request.school_id
AND academic_term_id = teaching_assignment_request.academic_term_id
)
);
CREATE POLICY teaching_assignment_request_teacher_update ON teaching_assignment_request
FOR UPDATE TO app_rls
USING (
status = 'pending'
AND teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND school_id IN (SELECT app_teacher_school_ids())
)
WITH CHECK (
status IN ('pending', 'cancelled')
AND reviewed_by IS NULL
AND reviewed_at IS NULL
AND approved_teaching_assignment_id IS NULL
AND teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND school_id IN (SELECT app_teacher_school_ids())
AND subject_id IN (SELECT id FROM subject WHERE school_id = teaching_assignment_request.school_id)
AND classroom_id IN (
SELECT id FROM classroom
WHERE school_id = teaching_assignment_request.school_id
AND academic_term_id = teaching_assignment_request.academic_term_id
)
);
CREATE POLICY teaching_assignment_request_registrar_read ON teaching_assignment_request
FOR SELECT TO app_rls
USING (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY teaching_assignment_request_registrar_update ON teaching_assignment_request
FOR UPDATE TO app_rls
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
ALTER TABLE board_category ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_category FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_category_read ON board_category;
CREATE POLICY board_category_read ON board_category FOR SELECT USING (is_active);
ALTER TABLE board_profile ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_profile FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_profile_read ON board_profile;
DROP POLICY IF EXISTS board_profile_self ON board_profile;
CREATE POLICY board_profile_read ON board_profile FOR SELECT USING (true);
CREATE POLICY board_profile_self ON board_profile
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE board_post ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_post FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_post_public_read ON board_post;
DROP POLICY IF EXISTS board_post_author ON board_post;
CREATE POLICY board_post_public_read ON board_post FOR SELECT USING (status = 'published');
CREATE POLICY board_post_author ON board_post
USING      (author_account_id = app_current_account())
WITH CHECK (author_account_id = app_current_account());
ALTER TABLE board_comment ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_comment FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_comment_public_read ON board_comment;
DROP POLICY IF EXISTS board_comment_author ON board_comment;
CREATE POLICY board_comment_public_read ON board_comment FOR SELECT USING (state = 'visible');
CREATE POLICY board_comment_author ON board_comment
USING      (author_account_id = app_current_account())
WITH CHECK (author_account_id = app_current_account());
ALTER TABLE board_reaction ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_reaction FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_reaction_read ON board_reaction;
DROP POLICY IF EXISTS board_reaction_self ON board_reaction;
CREATE POLICY board_reaction_read ON board_reaction FOR SELECT USING (true);
CREATE POLICY board_reaction_self ON board_reaction
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE board_report ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_report FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_report_self ON board_report;
CREATE POLICY board_report_self ON board_report
USING      (reporter_account_id = app_current_account())
WITH CHECK (reporter_account_id = app_current_account());
ALTER TABLE board_image ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_image FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_image_self ON board_image;
CREATE POLICY board_image_self ON board_image
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE board_badge ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_badge FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_badge_read ON board_badge;
CREATE POLICY board_badge_read ON board_badge FOR SELECT USING (is_active);
ALTER TABLE board_badge_grant ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_badge_grant FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_badge_grant_read ON board_badge_grant;
CREATE POLICY board_badge_grant_read ON board_badge_grant FOR SELECT USING (true);
ALTER TABLE board_notification ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_notification FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_notification_self ON board_notification;
CREATE POLICY board_notification_self ON board_notification
USING      (recipient_account_id = app_current_account())
WITH CHECK (recipient_account_id = app_current_account());
ALTER TABLE board_bookmark ENABLE ROW LEVEL SECURITY;
ALTER TABLE board_bookmark FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS board_bookmark_self ON board_bookmark;
CREATE POLICY board_bookmark_self ON board_bookmark
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE school_announcement ENABLE ROW LEVEL SECURITY;
ALTER TABLE school_announcement FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_announcement_registrar ON school_announcement;
DROP POLICY IF EXISTS school_announcement_teacher_read ON school_announcement;
DROP POLICY IF EXISTS school_announcement_student_read ON school_announcement;
DROP POLICY IF EXISTS school_announcement_parent_read ON school_announcement;
CREATE POLICY school_announcement_registrar ON school_announcement
USING      (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY school_announcement_teacher_read ON school_announcement FOR SELECT
USING (status = 'published' AND audience_teachers AND school_id IN (SELECT app_teacher_school_ids()));
CREATE POLICY school_announcement_student_read ON school_announcement FOR SELECT
USING (status = 'published' AND audience_students AND school_id IN (SELECT app_student_school_ids()));
CREATE POLICY school_announcement_parent_read ON school_announcement FOR SELECT
USING (status = 'published' AND audience_parents AND school_id IN (SELECT app_parent_school_ids()));
ALTER TABLE integration_connection ENABLE ROW LEVEL SECURITY;
ALTER TABLE integration_connection FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS integration_connection_self ON integration_connection;
CREATE POLICY integration_connection_self ON integration_connection
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE integration_preference ENABLE ROW LEVEL SECURITY;
ALTER TABLE integration_preference FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS integration_preference_self ON integration_preference;
CREATE POLICY integration_preference_self ON integration_preference
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE integration_operation ENABLE ROW LEVEL SECURITY;
ALTER TABLE integration_operation FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS integration_operation_self ON integration_operation;
CREATE POLICY integration_operation_self ON integration_operation
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_conversation ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_conversation FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_conversation_self ON ai_conversation;
CREATE POLICY ai_conversation_self ON ai_conversation
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_message ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_message FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_message_self ON ai_message;
CREATE POLICY ai_message_self ON ai_message
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_attachment ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_attachment FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_attachment_self ON ai_attachment;
CREATE POLICY ai_attachment_self ON ai_attachment
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_run ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_run FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_run_self ON ai_run;
CREATE POLICY ai_run_self ON ai_run
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_analysis_snapshot ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_analysis_snapshot FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_analysis_snapshot_self ON ai_analysis_snapshot;
CREATE POLICY ai_analysis_snapshot_self ON ai_analysis_snapshot
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_analysis_learner_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_analysis_learner_ref FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_analysis_learner_ref_self ON ai_analysis_learner_ref;
CREATE POLICY ai_analysis_learner_ref_self ON ai_analysis_learner_ref
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_tool_execution ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_tool_execution FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_tool_execution_self ON ai_tool_execution;
CREATE POLICY ai_tool_execution_self ON ai_tool_execution
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_approval ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_approval FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_approval_self ON ai_approval;
CREATE POLICY ai_approval_self ON ai_approval
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_usage_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_usage_event FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_usage_event_self_select ON ai_usage_event;
CREATE POLICY ai_usage_event_self_select ON ai_usage_event FOR SELECT
USING (account_id = app_current_account());
DROP POLICY IF EXISTS ai_usage_event_self_insert ON ai_usage_event;
CREATE POLICY ai_usage_event_self_insert ON ai_usage_event FOR INSERT
WITH CHECK (account_id = app_current_account());
REVOKE UPDATE, DELETE ON ai_usage_event FROM app_rls;
GRANT SELECT, INSERT, UPDATE, DELETE ON
ai_conversation, ai_message, ai_attachment, ai_run, ai_analysis_snapshot, ai_analysis_learner_ref,
ai_tool_execution, ai_approval, ai_credit_period
TO app_rls;
GRANT SELECT, INSERT ON ai_usage_event TO app_rls;
ALTER TABLE ai_credit_period ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_period FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_credit_period_self ON ai_credit_period;
CREATE POLICY ai_credit_period_self ON ai_credit_period
USING      (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
ALTER TABLE ai_model_catalog ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_model_catalog FORCE ROW LEVEL SECURITY;
ALTER TABLE ai_model_price ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_model_price FORCE ROW LEVEL SECURITY;
ALTER TABLE ai_tool_price ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_tool_price FORCE ROW LEVEL SECURITY;
ALTER TABLE ai_tier_routing ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_tier_routing FORCE ROW LEVEL SECURITY;
ALTER TABLE ai_provider_state ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_provider_state FORCE ROW LEVEL SECURITY;
REVOKE ALL ON ai_model_catalog, ai_model_price, ai_tool_price, ai_tier_routing, ai_provider_state FROM app_rls;
ALTER TABLE ai_account_restriction ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_account_restriction FORCE ROW LEVEL SECURITY;
REVOKE ALL ON ai_account_restriction FROM app_rls;
ALTER TABLE material_preset ENABLE ROW LEVEL SECURITY;
ALTER TABLE material_preset FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS material_preset_owner ON material_preset;
CREATE POLICY material_preset_owner ON material_preset
USING      (owner_account_id = app_current_account())
WITH CHECK (owner_account_id = app_current_account());
GRANT SELECT, INSERT, UPDATE, DELETE ON material_preset TO app_rls;
ALTER TABLE school_operation_job ENABLE ROW LEVEL SECURITY;
ALTER TABLE school_operation_job FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_operation_job_registrar_scope ON school_operation_job;
CREATE POLICY school_operation_job_registrar_scope ON school_operation_job
USING (EXISTS (
SELECT 1 FROM registrar_membership rm
WHERE rm.school_id = school_operation_job.school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
))
WITH CHECK (EXISTS (
SELECT 1 FROM registrar_membership rm
WHERE rm.school_id = school_operation_job.school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
));
ALTER TABLE school_operation_job_item ENABLE ROW LEVEL SECURITY;
ALTER TABLE school_operation_job_item FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_operation_job_item_registrar_scope ON school_operation_job_item;
CREATE POLICY school_operation_job_item_registrar_scope ON school_operation_job_item
USING (EXISTS (
SELECT 1 FROM school_operation_job j
JOIN registrar_membership rm ON rm.school_id = j.school_id
WHERE j.id = school_operation_job_item.job_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
))
WITH CHECK (EXISTS (
SELECT 1 FROM school_operation_job j
JOIN registrar_membership rm ON rm.school_id = j.school_id
WHERE j.id = school_operation_job_item.job_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
));
GRANT SELECT, INSERT, UPDATE, DELETE ON school_operation_job, school_operation_job_item TO app_rls;
ALTER TABLE ai_credit_grant ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_grant FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_credit_grant_self_select ON ai_credit_grant;
CREATE POLICY ai_credit_grant_self_select ON ai_credit_grant FOR SELECT
USING (account_id = app_current_account());
ALTER TABLE ai_credit_transaction ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_transaction FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_credit_transaction_self_select ON ai_credit_transaction;
CREATE POLICY ai_credit_transaction_self_select ON ai_credit_transaction FOR SELECT
USING (account_id = app_current_account());
ALTER TABLE ai_credit_purchase ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_purchase FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_credit_purchase_self_select ON ai_credit_purchase;
CREATE POLICY ai_credit_purchase_self_select ON ai_credit_purchase FOR SELECT
USING (account_id = app_current_account());
REVOKE ALL ON ai_credit_grant, ai_credit_transaction, ai_credit_purchase FROM app_rls;
GRANT SELECT ON ai_credit_grant, ai_credit_transaction, ai_credit_purchase TO app_rls;
ALTER TABLE ai_credit_offer ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_offer FORCE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_admin_campaign ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_admin_campaign FORCE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_admin_campaign_recipient ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_credit_admin_campaign_recipient FORCE ROW LEVEL SECURITY;
REVOKE ALL ON ai_credit_offer, ai_credit_admin_campaign, ai_credit_admin_campaign_recipient FROM app_rls;

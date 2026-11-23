CREATE INDEX IF NOT EXISTS attendance_session_classroom_idx ON attendance_session (classroom_id);
--> statement-breakpoint
ALTER POLICY assessment_offering_portal ON public.assessment
USING (((offering_id IS NOT NULL) AND is_published AND (EXISTS ( SELECT 1
FROM offering_member m
WHERE ((m.offering_id = assessment.offering_id) AND (m.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (m.status <> 'waitlisted'::offering_member_status))))));
--> statement-breakpoint
ALTER POLICY assessment_portal ON public.assessment
USING ((is_published AND (EXISTS ( SELECT 1
FROM enrollment e
WHERE ((e.classroom_id = assessment.classroom_id) AND (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (app_portal_visibility_allowed(e.student_id, assessment.teacher_membership_id, assessment.subject_id,
CASE
WHEN (assessment.type = ANY (ARRAY['exam'::assessment_type, 'midterm'::assessment_type, 'final'::assessment_type])) THEN 'exam_score'::visibility_data_type
ELSE 'work_score'::visibility_data_type
END) OR app_portal_visibility_allowed(e.student_id, assessment.teacher_membership_id, assessment.subject_id, 'submission_status'::visibility_data_type)))))));
--> statement-breakpoint
ALTER POLICY assessment_school_teacher ON public.assessment
USING (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))) AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)))
WITH CHECK (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))) AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)));
--> statement-breakpoint
ALTER POLICY assessment_teacher ON public.assessment
USING (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))) AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)))
WITH CHECK (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))) AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)));
--> statement-breakpoint
ALTER POLICY attendance_record_homeroom ON public.attendance_record
USING ((session_id IN ( SELECT s.id
FROM attendance_session s
WHERE ((s.classroom_id = ANY (ARRAY( SELECT app_homeroom_classroom_ids() AS app_homeroom_classroom_ids))) AND app_homeroom_can_view(s.classroom_id, 'attendance'::homeroom_data_type)))));
--> statement-breakpoint
ALTER POLICY attendance_record_offering_portal ON public.attendance_record
USING (((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND app_offering_session_member(session_id, student_id)));
--> statement-breakpoint
ALTER POLICY attendance_record_portal ON public.attendance_record
USING (((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (EXISTS ( SELECT 1
FROM (attendance_session sess
JOIN enrollment e ON (((e.classroom_id = sess.classroom_id) AND (e.student_id = attendance_record.student_id))))
WHERE ((sess.id = attendance_record.session_id) AND app_portal_visibility_allowed(attendance_record.student_id, sess.teacher_membership_id, sess.subject_id, 'attendance'::visibility_data_type))))));
--> statement-breakpoint
ALTER POLICY attendance_record_school_teacher ON public.attendance_record
USING ((app_valid_attendance_record_scope(session_id, student_id) AND (session_id IN ( SELECT sess.id
FROM attendance_session sess
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (sess.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))))))
WITH CHECK ((app_valid_attendance_record_scope(session_id, student_id) AND (session_id IN ( SELECT sess.id
FROM attendance_session sess
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (sess.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))))));
--> statement-breakpoint
ALTER POLICY attendance_record_teacher ON public.attendance_record
USING ((app_valid_attendance_record_scope(session_id, student_id) AND (session_id IN ( SELECT sess.id
FROM (attendance_session sess
JOIN classroom c ON ((c.id = sess.classroom_id)))
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))
WITH CHECK ((app_valid_attendance_record_scope(session_id, student_id) AND (session_id IN ( SELECT sess.id
FROM (attendance_session sess
JOIN classroom c ON ((c.id = sess.classroom_id)))
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))));
--> statement-breakpoint
ALTER POLICY attendance_session_offering_portal ON public.attendance_session
USING (((offering_id IS NOT NULL) AND (EXISTS ( SELECT 1
FROM offering_member m
WHERE ((m.offering_id = attendance_session.offering_id) AND (m.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (m.status <> 'waitlisted'::offering_member_status))))));
--> statement-breakpoint
ALTER POLICY attendance_session_portal ON public.attendance_session
USING ((EXISTS ( SELECT 1
FROM enrollment e
WHERE ((e.classroom_id = attendance_session.classroom_id) AND (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND app_portal_visibility_allowed(e.student_id, attendance_session.teacher_membership_id, attendance_session.subject_id, 'attendance'::visibility_data_type)))));
--> statement-breakpoint
ALTER POLICY attendance_session_school_teacher ON public.attendance_session
USING (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))) AND app_valid_attendance_session_scope(teacher_membership_id, subject_id, classroom_id, session_kind)))
WITH CHECK (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))) AND app_valid_attendance_session_scope(teacher_membership_id, subject_id, classroom_id, session_kind)));
--> statement-breakpoint
ALTER POLICY attendance_session_teacher ON public.attendance_session
USING (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))) AND app_valid_attendance_session_scope(teacher_membership_id, subject_id, classroom_id, session_kind)))
WITH CHECK (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))) AND app_valid_attendance_session_scope(teacher_membership_id, subject_id, classroom_id, session_kind)));
--> statement-breakpoint
ALTER POLICY enrollment_portal ON public.enrollment
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY enrollment_registrar ON public.enrollment
USING ((classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))))
WITH CHECK ((classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))));
--> statement-breakpoint
ALTER POLICY enrollment_school_teacher ON public.enrollment
USING ((classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))));
--> statement-breakpoint
ALTER POLICY enrollment_teacher ON public.enrollment
USING ((classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))
WITH CHECK ((classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))));
--> statement-breakpoint
ALTER POLICY leave_portal_delete ON public.leave_request
USING (((requested_by_account_id = app_current_account()) AND (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (status = 'submitted'::leave_request_status)));
--> statement-breakpoint
ALTER POLICY leave_portal_insert ON public.leave_request
WITH CHECK (((requested_by_account_id = app_current_account()) AND (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (status = 'submitted'::leave_request_status) AND (reviewed_by IS NULL) AND (reviewed_at IS NULL)));
--> statement-breakpoint
ALTER POLICY leave_portal_select ON public.leave_request
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY leave_school_teacher ON public.leave_request
USING ((student_id IN ( SELECT enrollment.student_id
FROM enrollment
WHERE (enrollment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))))
WITH CHECK ((student_id IN ( SELECT enrollment.student_id
FROM enrollment
WHERE (enrollment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))));
--> statement-breakpoint
ALTER POLICY leave_teacher ON public.leave_request
USING ((student_id IN ( SELECT student.id
FROM student
WHERE (student.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))
WITH CHECK ((student_id IN ( SELECT student.id
FROM student
WHERE (student.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))));
--> statement-breakpoint
ALTER POLICY score_homeroom ON public.score
USING ((assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.classroom_id = ANY (ARRAY( SELECT app_homeroom_classroom_ids() AS app_homeroom_classroom_ids))) AND app_homeroom_can_view(a.classroom_id, 'grade'::homeroom_data_type)))));
--> statement-breakpoint
ALTER POLICY score_offering_portal ON public.score
USING (((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (EXISTS ( SELECT 1
FROM assessment a
WHERE ((a.id = score.assessment_id) AND (a.offering_id IS NOT NULL) AND a.is_published)))));
--> statement-breakpoint
ALTER POLICY score_portal ON public.score
USING (((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (EXISTS ( SELECT 1
FROM (assessment a
JOIN enrollment e ON (((e.classroom_id = a.classroom_id) AND (e.student_id = score.student_id))))
WHERE ((a.id = score.assessment_id) AND a.is_published AND app_portal_visibility_allowed(score.student_id, a.teacher_membership_id, a.subject_id,
CASE
WHEN (a.type = ANY (ARRAY['exam'::assessment_type, 'midterm'::assessment_type, 'final'::assessment_type])) THEN 'exam_score'::visibility_data_type
ELSE 'work_score'::visibility_data_type
END))))));
--> statement-breakpoint
ALTER POLICY score_school_teacher ON public.score
USING ((app_valid_assessment_student_scope(assessment_id, student_id) AND (assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (a.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))))))
WITH CHECK ((app_valid_assessment_student_scope(assessment_id, student_id) AND (assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (a.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))))));
--> statement-breakpoint
ALTER POLICY score_teacher ON public.score
USING ((app_valid_assessment_student_scope(assessment_id, student_id) AND (assessment_id IN ( SELECT a.id
FROM (assessment a
JOIN classroom c ON ((c.id = a.classroom_id)))
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))
WITH CHECK ((app_valid_assessment_student_scope(assessment_id, student_id) AND (assessment_id IN ( SELECT a.id
FROM (assessment a
JOIN classroom c ON ((c.id = a.classroom_id)))
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))));
--> statement-breakpoint
ALTER POLICY student_class_fund_manager_read ON public.student
USING ((id IN ( SELECT cm.student_id
FROM (cohort_member cm
JOIN class_fund f ON ((f.cohort_id = cm.cohort_id)))
WHERE (f.id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))))));
--> statement-breakpoint
ALTER POLICY student_portal ON public.student
USING ((id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY student_registrar ON public.student
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY student_school_teacher ON public.student
USING ((id IN ( SELECT enrollment.student_id
FROM enrollment
WHERE (enrollment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))));
--> statement-breakpoint
ALTER POLICY student_teacher ON public.student
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));

CREATE OR REPLACE FUNCTION public.app_is_any_offering_staff()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_staff s
WHERE s.removed_at IS NULL
AND s.teacher_membership_id IN (SELECT app_teacher_membership_ids())
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_is_any_offering_staff() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_is_any_offering_staff() TO app_rls, neon_service;
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.academic_term
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.account
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_account(id, managed_by_school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_account(id, managed_by_school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.activity_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.activity_event_asset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.activity_participant
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('activity_event'::text, event_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('activity_event'::text, event_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.activity_target_rule
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('activity_event'::text, event_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('activity_event'::text, event_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_account_restriction
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_analysis_learner_ref
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_analysis_snapshot'::text, snapshot_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_analysis_snapshot'::text, snapshot_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_analysis_snapshot
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_approval
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_attachment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_chat_search_document
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_chat_search_setting
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_conversation
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_conversation_model_preference
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_admin_campaign
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_admin_campaign_recipient
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_grant
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_offer
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_period
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_purchase
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_credit_transaction
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_document
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_document_revision
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_document'::text, document_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_document'::text, document_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_memory
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_memory_setting
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_message
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_message_feedback
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_message'::text, assistant_message_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_message'::text, assistant_message_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_model_catalog
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_model_price
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_provider_state
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_run
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_run_segment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_run'::text, run_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_run'::text, run_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_task
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_tier_definition
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_tier_routing
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_tool_execution
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('ai_conversation'::text, conversation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_tool_price
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_usage_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_user_model_option
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_user_profile
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.ai_write_setting
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY assessment_homeroom ON public.assessment
USING (((classroom_id = ANY (ARRAY( SELECT app_homeroom_classroom_ids() AS app_homeroom_classroom_ids))) AND app_homeroom_can_view(classroom_id, 'grade'::homeroom_data_type)));
--> statement-breakpoint
ALTER POLICY assessment_portal ON public.assessment
USING (((EXISTS ( SELECT 1 FROM app_linked_student_ids() linked(student_id))) AND (is_published AND (EXISTS ( SELECT 1
FROM enrollment e
WHERE ((e.classroom_id = assessment.classroom_id) AND (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (app_portal_visibility_allowed(e.student_id, assessment.teacher_membership_id, assessment.subject_id,
CASE
WHEN (assessment.type = ANY (ARRAY['exam'::assessment_type, 'midterm'::assessment_type, 'final'::assessment_type])) THEN 'exam_score'::visibility_data_type
ELSE 'work_score'::visibility_data_type
END) OR app_portal_visibility_allowed(e.student_id, assessment.teacher_membership_id, assessment.subject_id, 'submission_status'::visibility_data_type))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.assessment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('classroom'::text, classroom_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('classroom'::text, classroom_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY assessment_group_school_teacher ON public.assessment_group
USING ((assessment_id IN ( SELECT assessment.id
FROM assessment
WHERE (assessment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))))))
WITH CHECK ((assessment_id IN ( SELECT assessment.id
FROM assessment
WHERE (assessment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))))));
--> statement-breakpoint
ALTER POLICY assessment_group_teacher ON public.assessment_group
USING ((assessment_id IN ( SELECT assessment.id
FROM assessment
WHERE (assessment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))
WITH CHECK ((assessment_id IN ( SELECT assessment.id
FROM assessment
WHERE (assessment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.assessment_group
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('assessment'::text, assessment_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('assessment'::text, assessment_id))));
--> statement-breakpoint
ALTER POLICY assessment_group_member_school_teacher ON public.assessment_group_member
USING (((assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (a.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)))
WITH CHECK (((assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (a.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)));
--> statement-breakpoint
ALTER POLICY assessment_group_member_teacher ON public.assessment_group_member
USING (((assessment_id IN ( SELECT a.id
FROM (assessment a
JOIN classroom c ON ((c.id = a.classroom_id)))
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)))
WITH CHECK (((assessment_id IN ( SELECT a.id
FROM (assessment a
JOIN classroom c ON ((c.id = a.classroom_id)))
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.assessment_group_member
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('assessment'::text, assessment_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('assessment'::text, assessment_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.assignment_assistant
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY attendance_record_offering_staff ON public.attendance_record
USING ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND (app_offering_session_access(session_id, 'read'::text))))
WITH CHECK ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND (app_offering_session_access(session_id, 'attendance'::text) AND app_valid_offering_record_scope(session_id, student_id))));
--> statement-breakpoint
ALTER POLICY attendance_record_school_teacher ON public.attendance_record
USING (((session_id IN ( SELECT sess.id
FROM attendance_session sess
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (sess.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_attendance_record_scope(session_id, student_id)))
WITH CHECK (((session_id IN ( SELECT sess.id
FROM attendance_session sess
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (sess.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_attendance_record_scope(session_id, student_id)));
--> statement-breakpoint
ALTER POLICY attendance_record_teacher ON public.attendance_record
USING (((session_id IN ( SELECT sess.id
FROM (attendance_session sess
JOIN classroom c ON ((c.id = sess.classroom_id)))
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_attendance_record_scope(session_id, student_id)))
WITH CHECK (((session_id IN ( SELECT sess.id
FROM (attendance_session sess
JOIN classroom c ON ((c.id = sess.classroom_id)))
WHERE ((sess.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_attendance_record_scope(session_id, student_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.attendance_record
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('attendance_session'::text, session_id) OR app_offering_session_host_ok(session_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('attendance_session'::text, session_id) OR app_offering_session_host_ok(session_id))));
--> statement-breakpoint
ALTER POLICY attendance_session_homeroom ON public.attendance_session
USING (((classroom_id = ANY (ARRAY( SELECT app_homeroom_classroom_ids() AS app_homeroom_classroom_ids))) AND app_homeroom_can_view(classroom_id, 'attendance'::homeroom_data_type)));
--> statement-breakpoint
ALTER POLICY attendance_session_portal ON public.attendance_session
USING (((EXISTS ( SELECT 1 FROM app_linked_student_ids() linked(student_id))) AND (EXISTS ( SELECT 1
FROM enrollment e
WHERE ((e.classroom_id = attendance_session.classroom_id) AND (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND app_portal_visibility_allowed(e.student_id, attendance_session.teacher_membership_id, attendance_session.subject_id, 'attendance'::visibility_data_type))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.attendance_session
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('classroom'::text, classroom_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('classroom'::text, classroom_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY audit_log_registrar ON public.audit_log
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.audit_log
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.auth_oauth_access_token
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.auth_oauth_consent
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.auth_oauth_refresh_token
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.auth_school_session
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.bell_period
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('bell_template'::text, bell_template_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('bell_template'::text, bell_template_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.bell_template
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.billing_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_badge
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_badge_grant
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_bookmark
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_category
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_comment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_image
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_notification
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_post
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_profile
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_reaction
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.board_report
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.building
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY certificate_batch_teacher ON public.certificate_batch
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.certificate_batch
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY certificate_counter_teacher ON public.certificate_counter
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.certificate_counter
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY certificate_issuance_portal ON public.certificate_issuance
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY certificate_issuance_teacher ON public.certificate_issuance
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.certificate_issuance
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY certificate_template_teacher ON public.certificate_template
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.certificate_template
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY class_fund_manager_read ON public.class_fund
USING ((id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_teacher ON public.class_fund
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_fund
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_manager_insert ON public.class_fund_collection
WITH CHECK ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_manager_read ON public.class_fund_collection
USING ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_manager_update ON public.class_fund_collection
USING ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))))
WITH CHECK ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_teacher ON public.class_fund_collection
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_fund_collection
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_fund'::text, fund_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_fund'::text, fund_id))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_member_manager_insert ON public.class_fund_collection_member
WITH CHECK ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_member_manager_read ON public.class_fund_collection_member
USING ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_member_manager_update ON public.class_fund_collection_member
USING ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))))
WITH CHECK ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_collection_member_teacher ON public.class_fund_collection_member
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_fund_collection_member
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_fund'::text, fund_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_fund'::text, fund_id))));
--> statement-breakpoint
ALTER POLICY class_fund_manager_teacher ON public.class_fund_manager
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_fund_manager
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_fund'::text, fund_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_fund'::text, fund_id))));
--> statement-breakpoint
ALTER POLICY class_fund_transaction_manager_insert ON public.class_fund_transaction
WITH CHECK ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_transaction_manager_read ON public.class_fund_transaction
USING ((fund_id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_transaction_teacher_insert ON public.class_fund_transaction
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY class_fund_transaction_teacher_read ON public.class_fund_transaction
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_fund_transaction
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_join_code
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.class_tree
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.classroom
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY classroom_advisor_teacher ON public.classroom_advisor
USING ((classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))
WITH CHECK ((classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.classroom_advisor
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))));
--> statement-breakpoint
ALTER POLICY cohort_classroom_class_fund_manager_read ON public.cohort_classroom
USING ((id IN ( SELECT class_fund.cohort_id
FROM class_fund
WHERE (class_fund.id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))))));
--> statement-breakpoint
ALTER POLICY cohort_classroom_registrar ON public.cohort_classroom
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY cohort_classroom_school_teacher_read ON public.cohort_classroom
USING ((id IN ( SELECT c.cohort_id
FROM classroom c
WHERE ((c.cohort_id IS NOT NULL) AND (c.id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))));
--> statement-breakpoint
ALTER POLICY cohort_classroom_teacher ON public.cohort_classroom
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.cohort_classroom
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY cohort_member_class_fund_manager_read ON public.cohort_member
USING ((cohort_id IN ( SELECT class_fund.cohort_id
FROM class_fund
WHERE (class_fund.id = ANY (ARRAY( SELECT app_managed_class_fund_ids() AS app_managed_class_fund_ids))))));
--> statement-breakpoint
ALTER POLICY cohort_member_registrar ON public.cohort_member
USING ((cohort_id IN ( SELECT cohort_classroom.id
FROM cohort_classroom
WHERE (cohort_classroom.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))))
WITH CHECK ((cohort_id IN ( SELECT cohort_classroom.id
FROM cohort_classroom
WHERE (cohort_classroom.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))));
--> statement-breakpoint
ALTER POLICY cohort_member_school_teacher_read ON public.cohort_member
USING ((cohort_id IN ( SELECT c.cohort_id
FROM classroom c
WHERE ((c.cohort_id IS NOT NULL) AND (c.id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))));
--> statement-breakpoint
ALTER POLICY cohort_member_teacher ON public.cohort_member
USING ((cohort_id IN ( SELECT cohort_classroom.id
FROM cohort_classroom
WHERE (cohort_classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))
WITH CHECK ((cohort_id IN ( SELECT cohort_classroom.id
FROM cohort_classroom
WHERE (cohort_classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.cohort_member
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('cohort_classroom'::text, cohort_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('cohort_classroom'::text, cohort_id))));
--> statement-breakpoint
ALTER POLICY coin_ledger_app_insert ON public.coin_ledger
WITH CHECK ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY coin_ledger_app_read ON public.coin_ledger
USING ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.coin_ledger
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY coin_wallet_app_read ON public.coin_wallet
USING ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY coin_wallet_app_update ON public.coin_wallet
USING ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))))
WITH CHECK ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.coin_wallet
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY combined_group_app_read ON public.combined_group
USING (((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))) OR ((school_id IS NOT NULL) AND app_can_read_school_catalog(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.combined_group
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.combined_lesson_member
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.combined_lesson_plan
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.course_evaluation
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.course_evaluation_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('course_evaluation'::text, course_evaluation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('course_evaluation'::text, course_evaluation_id))));
--> statement-breakpoint
ALTER POLICY course_evaluation_rating_teacher ON public.course_evaluation_rating
WITH CHECK (((evaluator_account_id = app_current_account()) AND app_valid_course_evaluation_rating(course_evaluation_id, item_id, student_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.course_evaluation_rating
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('course_evaluation'::text, course_evaluation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('course_evaluation'::text, course_evaluation_id))));
--> statement-breakpoint
ALTER POLICY course_evaluation_summary_override_teacher ON public.course_evaluation_summary_override
WITH CHECK (((evaluator_account_id = app_current_account()) AND app_valid_course_evaluation_student(course_evaluation_id, student_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.course_evaluation_summary_override
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('course_evaluation'::text, course_evaluation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('course_evaluation'::text, course_evaluation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.curriculum_classroom_exception
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.curriculum_expectation
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.custom_field_def
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical() OR (((owner_scope)::text = 'school'::text) AND app_host_allows_school(owner_id)))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical() OR (((owner_scope)::text = 'school'::text) AND app_host_allows_school(owner_id)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.custom_field_value
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('custom_field_def'::text, field_def_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('custom_field_def'::text, field_def_id))));
--> statement-breakpoint
ALTER POLICY custom_form_registrar ON public.custom_form
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY custom_form_teacher_read ON public.custom_form
USING (((status <> 'draft'::custom_form_status) AND (school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.custom_form
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY custom_form_entry_registrar_read ON public.custom_form_entry
USING (((status = 'submitted'::custom_entry_status) AND (form_id IN ( SELECT custom_form.id
FROM custom_form
WHERE (custom_form.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids)))))));
--> statement-breakpoint
ALTER POLICY custom_form_entry_teacher ON public.custom_form_entry
USING ((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))))
WITH CHECK ((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.custom_form_entry
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('custom_form'::text, form_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('custom_form'::text, form_id))));
--> statement-breakpoint
ALTER POLICY custom_form_field_registrar ON public.custom_form_field
USING ((form_id IN ( SELECT custom_form.id
FROM custom_form
WHERE (custom_form.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))))
WITH CHECK ((form_id IN ( SELECT custom_form.id
FROM custom_form
WHERE (custom_form.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))));
--> statement-breakpoint
ALTER POLICY custom_form_field_teacher_read ON public.custom_form_field
USING ((form_id IN ( SELECT custom_form.id
FROM custom_form
WHERE ((custom_form.status <> 'draft'::custom_form_status) AND (custom_form.school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids)))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.custom_form_field
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('custom_form'::text, form_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('custom_form'::text, form_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.document_export_job
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.document_template
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.draft_combined_block
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.draft_slot
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('timetable_draft'::text, draft_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('timetable_draft'::text, draft_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.email_change_log
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.enrollment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY enrollment_change_log_owner ON public.enrollment_change_log
USING ((student_id IN ( SELECT student.id
FROM student
WHERE (student.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))
WITH CHECK ((student_id IN ( SELECT student.id
FROM student
WHERE (student.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))));
--> statement-breakpoint
ALTER POLICY enrollment_change_log_registrar ON public.enrollment_change_log
USING ((student_id IN ( SELECT student.id
FROM student
WHERE (student.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))))
WITH CHECK ((student_id IN ( SELECT student.id
FROM student
WHERE (student.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.enrollment_change_log
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.enrollment_token
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.evaluation_profile
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.evaluation_template
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.evaluation_template_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('evaluation_template'::text, template_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('evaluation_template'::text, template_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_asset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_attempt
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_attempt_recovery
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_check_case
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_delivery
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_draft_question
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_draft_section
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_draft_trash
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_grade_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_grade_run
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_grade_work_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_grading_design
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_grading_route
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_grading_trial
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_import_batch
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_integrity_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_omr_link
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_response
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_revision
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_revision_key
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.exam_score_sync
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.gamification_config
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.gift_code_redemption
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_band
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('grade_scale'::text, grade_scale_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('grade_scale'::text, grade_scale_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_change_log
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('score'::text, score_id) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('score'::text, score_id) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY grade_finalization_school_teacher ON public.grade_finalization
USING ((teaching_assignment_id IN ( SELECT ta.id
FROM teaching_assignment ta
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (ta.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))))
WITH CHECK ((teaching_assignment_id IN ( SELECT ta.id
FROM teaching_assignment ta
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (ta.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))));
--> statement-breakpoint
ALTER POLICY grade_finalization_teacher ON public.grade_finalization
USING ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))
WITH CHECK ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_finalization
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY grade_finalization_result_offering_staff_read ON public.grade_finalization_result
USING ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND ((app_finalization_offering(finalization_id) IS NOT NULL) AND app_is_offering_staff(app_finalization_offering(finalization_id), 'read'::text))));
--> statement-breakpoint
ALTER POLICY grade_finalization_result_offering_staff_write ON public.grade_finalization_result
USING ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND ((app_finalization_offering(finalization_id) IS NOT NULL) AND app_is_offering_staff(app_finalization_offering(finalization_id), 'grade'::text))))
WITH CHECK ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND ((app_finalization_offering(finalization_id) IS NOT NULL) AND app_is_offering_staff(app_finalization_offering(finalization_id), 'grade'::text) AND app_offering_member_on(app_finalization_offering(finalization_id), student_id))));
--> statement-breakpoint
ALTER POLICY grade_finalization_result_school_teacher ON public.grade_finalization_result
USING ((finalization_id IN ( SELECT gf.id
FROM (grade_finalization gf
JOIN teaching_assignment ta ON ((ta.id = gf.teaching_assignment_id)))
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (ta.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))))
WITH CHECK ((finalization_id IN ( SELECT gf.id
FROM (grade_finalization gf
JOIN teaching_assignment ta ON ((ta.id = gf.teaching_assignment_id)))
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (ta.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))));
--> statement-breakpoint
ALTER POLICY grade_finalization_result_teacher ON public.grade_finalization_result
USING ((finalization_id IN ( SELECT grade_finalization.id
FROM grade_finalization
WHERE (grade_finalization.teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))))
WITH CHECK ((finalization_id IN ( SELECT grade_finalization.id
FROM grade_finalization
WHERE (grade_finalization.teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_finalization_result
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('grade_finalization'::text, finalization_id) OR ((app_finalization_offering(finalization_id) IS NOT NULL) AND app_host_allows_school(app_offering_school(app_finalization_offering(finalization_id)))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('grade_finalization'::text, finalization_id) OR ((app_finalization_offering(finalization_id) IS NOT NULL) AND app_host_allows_school(app_offering_school(app_finalization_offering(finalization_id)))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_scale
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical() OR (((owner_scope)::text = 'school'::text) AND app_host_allows_school(owner_id)))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical() OR (((owner_scope)::text = 'school'::text) AND app_host_allows_school(owner_id)))));
--> statement-breakpoint
ALTER POLICY grading_scheme_portal ON public.grading_scheme
USING (((EXISTS ( SELECT 1 FROM app_linked_student_ids() linked(student_id))) AND (EXISTS ( SELECT 1
FROM ((teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
JOIN enrollment e ON ((e.classroom_id = c.id)))
WHERE ((ta.id = grading_scheme.teaching_assignment_id) AND (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (c.workspace_id IS NOT NULL) AND (c.school_id IS NULL) AND app_portal_visibility_allowed(e.student_id, ta.teacher_membership_id, ta.subject_id, 'grade'::visibility_data_type))))));
--> statement-breakpoint
ALTER POLICY grading_scheme_school_teacher ON public.grading_scheme
USING ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))))))
WITH CHECK ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))))));
--> statement-breakpoint
ALTER POLICY grading_scheme_teacher ON public.grading_scheme
USING ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))
WITH CHECK ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grading_scheme
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grading_template
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY grading_window_registrar ON public.grading_window
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY grading_window_teacher_read ON public.grading_window
USING ((school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grading_window
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY grading_window_exception_registrar ON public.grading_window_exception
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY grading_window_exception_teacher_read ON public.grading_window_exception
USING ((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grading_window_exception
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY home_location_submission_portal_insert ON public.home_location_submission
WITH CHECK (((submitted_by_account_id = app_current_account()) AND (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (EXISTS ( SELECT 1
FROM student s
WHERE ((s.id = home_location_submission.student_id) AND (s.workspace_id = home_location_submission.workspace_id) AND (s.school_id IS NULL))))));
--> statement-breakpoint
ALTER POLICY home_location_submission_portal_select ON public.home_location_submission
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY home_location_submission_portal_update ON public.home_location_submission
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))))
WITH CHECK (((submitted_by_account_id = app_current_account()) AND (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (EXISTS ( SELECT 1
FROM student s
WHERE ((s.id = home_location_submission.student_id) AND (s.workspace_id = home_location_submission.workspace_id) AND (s.school_id IS NULL))))));
--> statement-breakpoint
ALTER POLICY home_location_submission_teacher ON public.home_location_submission
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.home_location_submission
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY home_visit_assignment_teacher ON public.home_visit_assignment
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.home_visit_assignment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('home_visit_collection'::text, collection_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('home_visit_collection'::text, collection_id))));
--> statement-breakpoint
ALTER POLICY home_visit_collection_portal ON public.home_visit_collection
USING ((classroom_id IN ( SELECT e.classroom_id
FROM enrollment e
WHERE (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))))));
--> statement-breakpoint
ALTER POLICY home_visit_collection_teacher ON public.home_visit_collection
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.home_visit_collection
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY home_visit_form_response_teacher ON public.home_visit_form_response
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.home_visit_form_response
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('home_visit_collection'::text, collection_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('home_visit_collection'::text, collection_id))));
--> statement-breakpoint
ALTER POLICY home_visit_form_template_teacher ON public.home_visit_form_template
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.home_visit_form_template
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY home_visit_plan_day_teacher ON public.home_visit_plan_day
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.home_visit_plan_day
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('home_visit_collection'::text, collection_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('home_visit_collection'::text, collection_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.homeroom_assignment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.homeroom_permission
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_connection
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_operation
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_operation_compensation
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('integration_operation'::text, operation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('integration_operation'::text, operation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_operation_verification
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('integration_operation'::text, operation_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('integration_operation'::text, operation_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_preference
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_privacy_custom_field
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.integration_privacy_policy
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.island
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.island_decoration
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('island'::text, island_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('island'::text, island_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.island_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('island'::text, island_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('island'::text, island_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.island_plot
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('island'::text, island_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('island'::text, island_id))));
--> statement-breakpoint
ALTER POLICY learning_unit_app_read ON public.learning_unit
USING (((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))) OR ((school_id IS NOT NULL) AND app_can_read_school_catalog(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.learning_unit
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY leave_reason_app_read ON public.leave_reason
USING (((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))) OR ((school_id IS NOT NULL) AND app_can_read_school_catalog(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.leave_reason
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.leave_request
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.legal_account_action_history
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.legal_account_state
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.legal_document_content
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.legal_document_current
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.legal_document_version
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.legal_manifest_state
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.material_preset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.mcp_export
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY no_class_day_app_read ON public.no_class_day
USING (((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))) OR ((school_id IS NOT NULL) AND app_can_read_school_catalog(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.no_class_day
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.notification
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.notification_setting
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_valid())));
--> statement-breakpoint
ALTER POLICY offering_read ON public.offering
USING ((app_host_allows_school(school_id) AND (app_has_school_capability(school_id, 'offering.manage'::text, (kind)::text) OR app_has_school_capability(school_id, 'offering.review'::text, (kind)::text) OR app_is_offering_staff(id, 'read'::text) OR ((status = ANY (ARRAY['published'::offering_status, 'active'::offering_status, 'completed'::offering_status])) AND ((school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids))) OR app_is_school_linked_student(school_id))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_attachment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_block
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_block_classroom
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_cycle_read ON public.offering_cycle
USING ((app_has_school_capability(school_id, 'offering.manage'::text, (kind)::text) OR app_has_school_capability(school_id, 'offering.review'::text, (kind)::text) OR ((status = ANY (ARRAY['published'::offering_cycle_status, 'closed'::offering_cycle_status])) AND ((school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids))) OR ((proposer_policy <> 'teacher'::offering_proposer_policy) AND app_is_school_student_self(school_id))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_cycle
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_eligibility_rule_read ON public.offering_eligibility_rule
USING ((app_can_read_offering(offering_id) AND ((student_id IS NULL) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) OR app_can_manage_offering(offering_id) OR app_is_offering_staff(offering_id, 'read'::text) OR (EXISTS ( SELECT 1
FROM offering o
WHERE ((o.id = offering_eligibility_rule.offering_id) AND app_has_school_capability(o.school_id, 'offering.review'::text, (o.kind)::text)))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_eligibility_rule
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_grade_override_staff ON public.offering_grade_override
USING ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND (app_is_offering_staff(offering_id, 'read'::text))))
WITH CHECK ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND (app_is_offering_staff(offering_id, 'grade'::text) AND (actor_account_id = app_current_account()) AND app_offering_member_on(offering_id, student_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_grade_override
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_grade_result_portal ON public.offering_grade_result
USING (((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND app_offering_grades_released(offering_id)));
--> statement-breakpoint
ALTER POLICY offering_grade_result_staff ON public.offering_grade_result
USING ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND (app_is_offering_staff(offering_id, 'read'::text))))
WITH CHECK ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND (app_is_offering_staff(offering_id, 'grade'::text) AND (actor_account_id = app_current_account()) AND app_offering_member_on(offering_id, student_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_grade_result
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_grading
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_meeting
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_member_read ON public.offering_member
USING ((app_can_manage_offering(offering_id) OR app_is_offering_staff(offering_id, 'read'::text) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_member
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_member_event_read ON public.offering_member_event
USING ((app_can_manage_offering(offering_id) OR app_is_offering_staff(offering_id, 'read'::text) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_member_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_proposal_insert ON public.offering_proposal
WITH CHECK (((proposer_account_id = app_current_account()) AND (status = 'draft'::offering_proposal_status) AND (((proposer_kind = 'teacher'::offering_proposer_kind) AND (proposer_teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND app_teacher_membership_in_school(proposer_teacher_membership_id, school_id) AND app_offering_cycle_allows_proposer(cycle_id, (kind)::text, 'teacher'::text)) OR ((proposer_kind = 'student'::offering_proposer_kind) AND (proposer_student_id = ANY (ARRAY( SELECT app_student_self_ids() AS app_student_self_ids))) AND app_is_school_student_self(school_id) AND app_offering_cycle_allows_proposer(cycle_id, (kind)::text, 'student'::text)) OR ((proposer_kind = 'school'::offering_proposer_kind) AND app_has_school_capability(school_id, 'offering.manage'::text, (kind)::text)))));
--> statement-breakpoint
ALTER POLICY offering_proposal_read ON public.offering_proposal
USING ((app_host_allows_school(school_id) AND ((proposer_account_id = app_current_account()) OR app_is_offering_proposal_staff(id) OR (proposer_student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) OR ((status <> ALL (ARRAY['draft'::offering_proposal_status, 'awaiting_advisor'::offering_proposal_status])) AND (app_has_school_capability(school_id, 'offering.review'::text, (kind)::text) OR app_has_school_capability(school_id, 'offering.manage'::text, (kind)::text))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_proposal
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_proposal_event
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_proposal_revision
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY offering_proposal_staff_read ON public.offering_proposal_staff
USING ((app_can_read_offering_proposal(proposal_id) OR (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids)))));
--> statement-breakpoint
ALTER POLICY offering_proposal_staff_update ON public.offering_proposal_staff
USING ((app_can_edit_offering_proposal(proposal_id) OR (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids)))))
WITH CHECK ((app_can_edit_offering_proposal(proposal_id) OR (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_proposal_staff
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_registration_policy
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_registration_window
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.offering_staff
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.omr_scan
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.omr_sheet
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.parent_link
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.payment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.period_definition
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.platform_communication
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.platform_communication_asset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.platform_communication_recipient
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY promotion_run_owner ON public.promotion_run
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY promotion_run_registrar ON public.promotion_run
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.promotion_run
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.registrar_membership
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.room
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY savings_account_portal ON public.savings_account
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY savings_account_teacher ON public.savings_account
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.savings_account
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY savings_classroom_setting_teacher ON public.savings_classroom_setting
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.savings_classroom_setting
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY savings_interest_period_teacher ON public.savings_interest_period
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.savings_interest_period
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))));
--> statement-breakpoint
ALTER POLICY savings_txn_portal ON public.savings_txn
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY savings_txn_teacher ON public.savings_txn
USING ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))
WITH CHECK ((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.savings_txn
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('savings_account'::text, account_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('savings_account'::text, account_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.schedule_claim
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('timetable_draft'::text, draft_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('timetable_draft'::text, draft_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.schedule_job
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.scheduling_requirement
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(id))));
--> statement-breakpoint
ALTER POLICY school_announcement_parent_read ON public.school_announcement
USING (((status = 'published'::school_announcement_status) AND audience_parents AND (school_id = ANY (ARRAY( SELECT app_parent_school_ids() AS app_parent_school_ids)))));
--> statement-breakpoint
ALTER POLICY school_announcement_registrar ON public.school_announcement
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY school_announcement_student_read ON public.school_announcement
USING (((status = 'published'::school_announcement_status) AND audience_students AND (school_id = ANY (ARRAY( SELECT app_student_school_ids() AS app_student_school_ids)))));
--> statement-breakpoint
ALTER POLICY school_announcement_teacher_read ON public.school_announcement
USING (((status = 'published'::school_announcement_status) AND audience_teachers AND (school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_announcement
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_auth_handoff
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_capability_grant_read ON public.school_capability_grant
USING ((app_can_manage_school(school_id) OR (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_capability_grant
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_curriculum_version
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_domain
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_inquiry
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_invite
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_invite_registrar ON public.school_invite
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_operation_job
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_operation_job_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('school_operation_job'::text, job_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('school_operation_job'::text, job_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.school_payment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.score
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('assessment'::text, assessment_id) OR ((app_assessment_offering(assessment_id) IS NOT NULL) AND app_host_allows_school(app_offering_school(app_assessment_offering(assessment_id)))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('assessment'::text, assessment_id) OR ((app_assessment_offering(assessment_id) IS NOT NULL) AND app_host_allows_school(app_offering_school(app_assessment_offering(assessment_id)))))));
--> statement-breakpoint
ALTER POLICY score_offering_staff ON public.score
USING ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND ((app_assessment_offering(assessment_id) IS NOT NULL) AND app_is_offering_staff(app_assessment_offering(assessment_id), 'read'::text))))
WITH CHECK ((( SELECT app_is_any_offering_staff() AS app_is_any_offering_staff) AND ((app_assessment_offering(assessment_id) IS NOT NULL) AND app_is_offering_staff(app_assessment_offering(assessment_id), 'grade'::text) AND app_offering_member_on(app_assessment_offering(assessment_id), student_id))));
--> statement-breakpoint
ALTER POLICY score_school_teacher ON public.score
USING (((assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (a.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_assessment_student_scope(assessment_id, student_id)))
WITH CHECK (((assessment_id IN ( SELECT a.id
FROM assessment a
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (a.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_assessment_student_scope(assessment_id, student_id)));
--> statement-breakpoint
ALTER POLICY score_teacher ON public.score
USING (((assessment_id IN ( SELECT a.id
FROM (assessment a
JOIN classroom c ON ((c.id = a.classroom_id)))
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_assessment_student_scope(assessment_id, student_id)))
WITH CHECK (((assessment_id IN ( SELECT a.id
FROM (assessment a
JOIN classroom c ON ((c.id = a.classroom_id)))
WHERE ((a.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_assessment_student_scope(assessment_id, student_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.score_policy
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY score_policy_school_teacher ON public.score_policy
USING ((teaching_assignment_id IN ( SELECT ta.id
FROM teaching_assignment ta
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (ta.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))))
WITH CHECK ((teaching_assignment_id IN ( SELECT ta.id
FROM teaching_assignment ta
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (ta.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))));
--> statement-breakpoint
ALTER POLICY score_policy_teacher ON public.score_policy
USING ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))))
WITH CHECK ((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE (teaching_assignment.classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE (classroom.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.signature_set
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY signature_set_app_read ON public.signature_set
USING (((workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))) OR ((school_id IS NOT NULL) AND app_can_read_school_catalog(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.student
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.student_account
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY student_account_app_read ON public.student_account
USING (((account_id = app_current_account()) OR app_can_manage_student_scope(student_id) OR (EXISTS ( SELECT 1
FROM student s
WHERE ((s.id = student_account.student_id) AND (EXISTS ( SELECT 1
FROM student mine
WHERE ((mine.id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (NOT (mine.workspace_id IS DISTINCT FROM s.workspace_id)) AND (NOT (mine.school_id IS DISTINCT FROM s.school_id))))))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.student_badge
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY student_badge_app_insert ON public.student_badge
WITH CHECK ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY student_badge_app_read ON public.student_badge
USING ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.student_points_ledger
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY student_points_ledger_app_read ON public.student_points_ledger
USING ((app_can_manage_subject_rewards(subject_id) OR (student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids)))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.student_points_wallet
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.study_suspension
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY study_suspension_owner ON public.study_suspension
USING ((student_id IN ( SELECT student.id
FROM student
WHERE (student.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))))
WITH CHECK ((student_id IN ( SELECT student.id
FROM student
WHERE (student.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids))))));
--> statement-breakpoint
ALTER POLICY study_suspension_portal ON public.study_suspension
USING ((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))));
--> statement-breakpoint
ALTER POLICY study_suspension_registrar ON public.study_suspension
USING ((student_id IN ( SELECT student.id
FROM student
WHERE (student.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))))
WITH CHECK ((student_id IN ( SELECT student.id
FROM student
WHERE (student.school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))));
--> statement-breakpoint
ALTER POLICY study_suspension_school_teacher ON public.study_suspension
USING ((student_id IN ( SELECT enrollment.student_id
FROM enrollment
WHERE (enrollment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.subject
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.subject_grade
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('student'::text, student_id))));
--> statement-breakpoint
ALTER POLICY subject_grade_portal ON public.subject_grade
USING (((student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (EXISTS ( SELECT 1
FROM ((teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
JOIN enrollment e ON (((e.classroom_id = c.id) AND (e.student_id = subject_grade.student_id))))
WHERE ((ta.id = subject_grade.teaching_assignment_id) AND (c.workspace_id IS NOT NULL) AND (c.school_id IS NULL) AND app_portal_visibility_allowed(subject_grade.student_id, ta.teacher_membership_id, ta.subject_id, 'grade'::visibility_data_type))))));
--> statement-breakpoint
ALTER POLICY subject_grade_school_teacher ON public.subject_grade
USING (((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE ((teaching_assignment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (teaching_assignment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_assignment_student_scope(teaching_assignment_id, student_id)))
WITH CHECK (((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE ((teaching_assignment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (teaching_assignment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_assignment_student_scope(teaching_assignment_id, student_id)));
--> statement-breakpoint
ALTER POLICY subject_grade_teacher ON public.subject_grade
USING (((teaching_assignment_id IN ( SELECT ta.id
FROM (teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_assignment_student_scope(teaching_assignment_id, student_id)))
WITH CHECK (((teaching_assignment_id IN ( SELECT ta.id
FROM (teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_assignment_student_scope(teaching_assignment_id, student_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.subject_grade_cutoff
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('subject'::text, subject_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (((offering_id IS NULL) AND app_host_allows_reference('subject'::text, subject_id)) OR ((offering_id IS NOT NULL) AND app_host_allows_school(app_offering_school(offering_id))))));
--> statement-breakpoint
ALTER POLICY subject_grade_cutoff_portal ON public.subject_grade_cutoff
USING (((EXISTS ( SELECT 1 FROM app_linked_student_ids() linked(student_id))) AND (EXISTS ( SELECT 1
FROM ((teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
JOIN enrollment e ON ((e.classroom_id = c.id)))
WHERE ((ta.id = subject_grade_cutoff.teaching_assignment_id) AND (e.student_id = ANY (ARRAY( SELECT app_linked_student_ids() AS app_linked_student_ids))) AND (c.workspace_id IS NOT NULL) AND (c.school_id IS NULL) AND app_portal_visibility_allowed(e.student_id, ta.teacher_membership_id, ta.subject_id, 'grade'::visibility_data_type))))));
--> statement-breakpoint
ALTER POLICY subject_grade_cutoff_school_teacher ON public.subject_grade_cutoff
USING (((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE ((teaching_assignment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (teaching_assignment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)))
WITH CHECK (((teaching_assignment_id IN ( SELECT teaching_assignment.id
FROM teaching_assignment
WHERE ((teaching_assignment.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (teaching_assignment.classroom_id = ANY (ARRAY( SELECT app_school_classroom_ids() AS app_school_classroom_ids)))))) AND app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)));
--> statement-breakpoint
ALTER POLICY subject_grade_cutoff_teacher ON public.subject_grade_cutoff
USING (((teaching_assignment_id IN ( SELECT ta.id
FROM (teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)))
WITH CHECK (((teaching_assignment_id IN ( SELECT ta.id
FROM (teaching_assignment ta
JOIN classroom c ON ((c.id = ta.classroom_id)))
WHERE ((ta.teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (c.workspace_id = ANY (ARRAY( SELECT app_owned_workspace_ids() AS app_owned_workspace_ids)))))) AND app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.submission
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY submission_registrar_read ON public.submission
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY submission_registrar_update ON public.submission
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY submission_teacher_insert ON public.submission
WITH CHECK ((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))));
--> statement-breakpoint
ALTER POLICY submission_teacher_read ON public.submission
USING ((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.subscription
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.support_ticket
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.support_ticket_message
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_asset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_asset_variant
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teacher_asset'::text, asset_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teacher_asset'::text, asset_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_assistant_item_state
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_availability
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_membership
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_block_asset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_entry
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_entry_resource
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_file
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_folder
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_section
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_portfolio_site
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_classroom
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_collection
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_collection_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_fact
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_metadata_state
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_resource
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_role_item
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teacher_work_subject
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teaching_assignment
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('classroom'::text, classroom_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teaching_assignment_request
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY teaching_assignment_request_registrar_read ON public.teaching_assignment_request
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY teaching_assignment_request_registrar_update ON public.teaching_assignment_request
USING ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))))
WITH CHECK ((school_id = ANY (ARRAY( SELECT app_registrar_school_ids() AS app_registrar_school_ids))));
--> statement-breakpoint
ALTER POLICY teaching_assignment_request_teacher_insert ON public.teaching_assignment_request
WITH CHECK (((status = 'pending'::text) AND (reviewed_by IS NULL) AND (reviewed_at IS NULL) AND (approved_teaching_assignment_id IS NULL) AND (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids))) AND (school_id IN ( SELECT school.id
FROM school
WHERE school.allow_teacher_self_assign)) AND (subject_id IN ( SELECT subject.id
FROM subject
WHERE (subject.school_id = teaching_assignment_request.school_id))) AND (classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE ((classroom.school_id = teaching_assignment_request.school_id) AND (classroom.academic_term_id = teaching_assignment_request.academic_term_id))))));
--> statement-breakpoint
ALTER POLICY teaching_assignment_request_teacher_read ON public.teaching_assignment_request
USING (((teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids)))));
--> statement-breakpoint
ALTER POLICY teaching_assignment_request_teacher_update ON public.teaching_assignment_request
USING (((status = 'pending'::text) AND (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids)))))
WITH CHECK (((status = ANY (ARRAY['pending'::text, 'cancelled'::text])) AND (reviewed_by IS NULL) AND (reviewed_at IS NULL) AND (approved_teaching_assignment_id IS NULL) AND (teacher_membership_id = ANY (ARRAY( SELECT app_teacher_membership_ids() AS app_teacher_membership_ids))) AND (school_id = ANY (ARRAY( SELECT app_teacher_school_ids() AS app_teacher_school_ids))) AND (subject_id IN ( SELECT subject.id
FROM subject
WHERE (subject.school_id = teaching_assignment_request.school_id))) AND (classroom_id IN ( SELECT classroom.id
FROM classroom
WHERE ((classroom.school_id = teaching_assignment_request.school_id) AND (classroom.academic_term_id = teaching_assignment_request.academic_term_id))))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teaching_handover
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teaching_log
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.teaching_log_asset
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.template_lock
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.term_period_override
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('academic_term'::text, academic_term_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('academic_term'::text, academic_term_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.timetable_draft
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.timetable_slot
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teaching_assignment'::text, teaching_assignment_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.timetable_slot_history
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.timetable_work_view
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_school(school_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.tree_water
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_tree'::text, tree_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('class_tree'::text, tree_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.visibility_rule
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teacher_membership'::text, owner_membership_id))))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_allows_reference('teacher_membership'::text, owner_membership_id))));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.workspace
USING ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())))
WITH CHECK ((( SELECT app_host_is_canonical() AS app_host_is_canonical) OR (app_host_is_canonical())));

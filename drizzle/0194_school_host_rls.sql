CREATE OR REPLACE FUNCTION public.app_host_is_canonical()
RETURNS boolean LANGUAGE sql STABLE SET search_path = public, pg_temp AS $$
SELECT COALESCE(NULLIF(current_setting('app.host_context', true), ''), 'canonical') = 'canonical'
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_host_school_id()
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT d.school_id FROM public.school_domain d
JOIN public.platform_setting s ON s.key = 'school.experience.rollout'
WHERE current_setting('app.host_context', true) = 'school'
AND jsonb_typeof(s.value->'revision') = 'number'
AND (s.value->>'revision') ~ '^[1-9][0-9]{0,15}$'
AND CASE WHEN (s.value->>'revision') ~ '^[1-9][0-9]{0,15}$'
THEN (s.value->>'revision')::numeric <= 9007199254740991 ELSE false END
AND jsonb_typeof(s.value->'brandingEnabled') = 'boolean'
AND s.value->'customDomainsEnabled' = 'true'::jsonb
AND d.id::text = current_setting('app.current_domain_id', true)
AND d.school_id::text = current_setting('app.host_school_id', true)
AND d.revision::text = current_setting('app.current_domain_revision', true)
AND d.project_id = current_setting('app.domain_project_id', true)
AND d.environment = current_setting('app.domain_environment', true)
AND 'https://' || d.hostname = current_setting('app.domain_origin', true)
AND d.status = 'active' AND d.is_primary
AND d.verified_at IS NOT NULL AND d.provider_verified AND d.dns_ready AND d.tls_ready
LIMIT 1
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_host_allows_school(p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SET search_path = public, pg_temp AS $$
SELECT app_host_is_canonical() OR COALESCE(p_school_id = app_host_school_id(), false)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_host_is_valid()
RETURNS boolean LANGUAGE sql STABLE SET search_path = public, pg_temp AS $$
SELECT app_host_is_canonical() OR app_host_school_id() IS NOT NULL
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_host_allows_account(p_account_id uuid, p_managed_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT app_host_is_canonical() OR (app_host_is_valid() AND (
p_account_id = app_current_account()
OR app_host_allows_school(p_managed_school_id)
OR EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.account_id = p_account_id AND tm.status = 'active'
AND tm.school_id = app_host_school_id())
OR EXISTS (SELECT 1 FROM registrar_membership rm
WHERE rm.account_id = p_account_id AND rm.status = 'active'
AND rm.school_id = app_host_school_id())
OR EXISTS (SELECT 1 FROM student_account sa JOIN student st ON st.id = sa.student_id
WHERE sa.account_id = p_account_id AND st.school_id = app_host_school_id())
))
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_manage_school(p_school_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
SELECT app_host_allows_school(p_school_id) AND p_school_id IS NOT NULL AND EXISTS (
SELECT 1
FROM registrar_membership rm
WHERE rm.school_id = p_school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
)
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_manage_workspace(p_workspace_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
SELECT app_host_is_canonical() AND p_workspace_id IS NOT NULL AND EXISTS (
SELECT 1
FROM workspace w
WHERE w.id = p_workspace_id
AND w.owner_account_id = app_current_account()
)
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_read_school_catalog(p_school_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
SELECT app_host_allows_school(p_school_id) AND p_school_id IS NOT NULL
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
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_read_workspace_catalog(p_workspace_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
SELECT app_host_is_canonical() AND p_workspace_id IS NOT NULL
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
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_linked_student_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
SELECT linked.student_id FROM (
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
) linked
JOIN student st ON st.id = linked.student_id
WHERE app_host_allows_school(st.school_id)
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_owned_workspace_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
AS $function$ SELECT id FROM workspace WHERE app_host_is_canonical() AND owner_account_id = app_current_account() $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_registrar_school_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
AS $function$
SELECT school_id FROM registrar_membership
WHERE account_id = app_current_account() AND status = 'active' AND app_host_allows_school(school_id)
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_teacher_membership_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
AS $function$
SELECT id FROM teacher_membership WHERE account_id = app_current_account() AND status = 'active' AND app_host_allows_school(school_id)
$function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_teacher_school_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
AS $function$
SELECT school_id FROM teacher_membership
WHERE account_id = app_current_account() AND status = 'active' AND app_host_allows_school(school_id) AND school_id IS NOT NULL
$function$;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.academic_term
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(academic_term.school_id))
WITH CHECK (app_host_allows_school(academic_term.school_id));
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_host_allows_reference(p_kind text, p_id uuid)
RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_school_id uuid;
BEGIN
IF app_host_is_canonical() THEN RETURN true; END IF;
v_school_id := app_host_school_id();
IF v_school_id IS NULL OR p_id IS NULL THEN RETURN false; END IF;
CASE p_kind
WHEN 'academic_term' THEN RETURN EXISTS (SELECT 1 FROM public.academic_term host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'activity_event' THEN RETURN EXISTS (SELECT 1 FROM public.activity_event host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'ai_analysis_snapshot' THEN RETURN EXISTS (SELECT 1 FROM public.ai_analysis_snapshot host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'ai_conversation' THEN RETURN EXISTS (SELECT 1 FROM public.ai_conversation host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'ai_document' THEN RETURN EXISTS (SELECT 1 FROM public.ai_document host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'ai_message' THEN RETURN EXISTS (SELECT 1 FROM public.ai_message host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('ai_conversation', host_parent.conversation_id));
WHEN 'ai_run' THEN RETURN EXISTS (SELECT 1 FROM public.ai_run host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('ai_conversation', host_parent.conversation_id));
WHEN 'assessment' THEN RETURN EXISTS (SELECT 1 FROM public.assessment host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('classroom', host_parent.classroom_id));
WHEN 'attendance_session' THEN RETURN EXISTS (SELECT 1 FROM public.attendance_session host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('classroom', host_parent.classroom_id));
WHEN 'bell_template' THEN RETURN EXISTS (SELECT 1 FROM public.bell_template host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'class_fund' THEN RETURN EXISTS (SELECT 1 FROM public.class_fund host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'class_tree' THEN RETURN EXISTS (SELECT 1 FROM public.class_tree host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'classroom' THEN RETURN EXISTS (SELECT 1 FROM public.classroom host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'cohort_classroom' THEN RETURN EXISTS (SELECT 1 FROM public.cohort_classroom host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'course_evaluation' THEN RETURN EXISTS (SELECT 1 FROM public.course_evaluation host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('teaching_assignment', host_parent.teaching_assignment_id));
WHEN 'custom_field_def' THEN RETURN EXISTS (SELECT 1 FROM public.custom_field_def host_parent WHERE host_parent.id = p_id AND host_parent.owner_scope::text = 'school' AND host_parent.owner_id = v_school_id);
WHEN 'custom_form' THEN RETURN EXISTS (SELECT 1 FROM public.custom_form host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'evaluation_template' THEN RETURN EXISTS (SELECT 1 FROM public.evaluation_template host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'grade_finalization' THEN RETURN EXISTS (SELECT 1 FROM public.grade_finalization host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('teaching_assignment', host_parent.teaching_assignment_id));
WHEN 'grade_scale' THEN RETURN EXISTS (SELECT 1 FROM public.grade_scale host_parent WHERE host_parent.id = p_id AND host_parent.owner_scope::text = 'school' AND host_parent.owner_id = v_school_id);
WHEN 'home_visit_collection' THEN RETURN EXISTS (SELECT 1 FROM public.home_visit_collection host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'integration_operation' THEN RETURN EXISTS (SELECT 1 FROM public.integration_operation host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'island' THEN RETURN EXISTS (SELECT 1 FROM public.island host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'savings_account' THEN RETURN EXISTS (SELECT 1 FROM public.savings_account host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'school_operation_job' THEN RETURN EXISTS (SELECT 1 FROM public.school_operation_job host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'score' THEN RETURN EXISTS (SELECT 1 FROM public.score host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('assessment', host_parent.assessment_id));
WHEN 'student' THEN RETURN EXISTS (SELECT 1 FROM public.student host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'subject' THEN RETURN EXISTS (SELECT 1 FROM public.subject host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'teacher_asset' THEN RETURN EXISTS (SELECT 1 FROM public.teacher_asset host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'teacher_membership' THEN RETURN EXISTS (SELECT 1 FROM public.teacher_membership host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
WHEN 'teaching_assignment' THEN RETURN EXISTS (SELECT 1 FROM public.teaching_assignment host_parent WHERE host_parent.id = p_id AND app_host_allows_reference('classroom', host_parent.classroom_id));
WHEN 'timetable_draft' THEN RETURN EXISTS (SELECT 1 FROM public.timetable_draft host_parent WHERE host_parent.id = p_id AND host_parent.school_id = v_school_id);
ELSE RETURN false;
END CASE;
END
$$;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.account
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_account(account.id, account.managed_by_school_id))
WITH CHECK (app_host_allows_account(account.id, account.managed_by_school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.activity_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(activity_event.school_id))
WITH CHECK (app_host_allows_school(activity_event.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.activity_event_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(activity_event_asset.school_id))
WITH CHECK (app_host_allows_school(activity_event_asset.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.activity_participant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('activity_event', activity_participant.event_id))
WITH CHECK (app_host_allows_reference('activity_event', activity_participant.event_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.activity_target_rule
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('activity_event', activity_target_rule.event_id))
WITH CHECK (app_host_allows_reference('activity_event', activity_target_rule.event_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_account_restriction
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_analysis_learner_ref
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_analysis_snapshot', ai_analysis_learner_ref.snapshot_id))
WITH CHECK (app_host_allows_reference('ai_analysis_snapshot', ai_analysis_learner_ref.snapshot_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_analysis_snapshot
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(ai_analysis_snapshot.school_id))
WITH CHECK (app_host_allows_school(ai_analysis_snapshot.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_approval
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_approval.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_approval.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_attachment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_attachment.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_attachment.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_chat_search_document
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_chat_search_document.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_chat_search_document.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_chat_search_setting
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_conversation
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(ai_conversation.school_id))
WITH CHECK (app_host_allows_school(ai_conversation.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_conversation_model_preference
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_conversation_model_preference.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_conversation_model_preference.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_admin_campaign
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_admin_campaign_recipient
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_grant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_offer
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_period
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_purchase
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_credit_transaction
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_document
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(ai_document.school_id))
WITH CHECK (app_host_allows_school(ai_document.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_document_revision
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_document', ai_document_revision.document_id))
WITH CHECK (app_host_allows_reference('ai_document', ai_document_revision.document_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_memory
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_memory_setting
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_message
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_message.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_message.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_message_feedback
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_message', ai_message_feedback.assistant_message_id))
WITH CHECK (app_host_allows_reference('ai_message', ai_message_feedback.assistant_message_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_model_catalog
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_model_price
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_provider_state
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_run
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_run.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_run.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_run_segment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_run', ai_run_segment.run_id))
WITH CHECK (app_host_allows_reference('ai_run', ai_run_segment.run_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_task
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_task.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_task.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_tier_definition
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_tier_routing
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_tool_execution
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('ai_conversation', ai_tool_execution.conversation_id))
WITH CHECK (app_host_allows_reference('ai_conversation', ai_tool_execution.conversation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_tool_price
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_usage_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_user_model_option
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_user_profile
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.ai_write_setting
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.assessment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', assessment.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', assessment.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.assessment_group
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('assessment', assessment_group.assessment_id))
WITH CHECK (app_host_allows_reference('assessment', assessment_group.assessment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.assessment_group_member
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('assessment', assessment_group_member.assessment_id))
WITH CHECK (app_host_allows_reference('assessment', assessment_group_member.assessment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.assignment_assistant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(assignment_assistant.school_id))
WITH CHECK (app_host_allows_school(assignment_assistant.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.attendance_record
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('attendance_session', attendance_record.session_id))
WITH CHECK (app_host_allows_reference('attendance_session', attendance_record.session_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.attendance_session
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', attendance_session.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', attendance_session.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.audit_log
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(audit_log.school_id))
WITH CHECK (app_host_allows_school(audit_log.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.auth_oauth_access_token
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.auth_oauth_consent
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.auth_oauth_refresh_token
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.auth_school_session
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(auth_school_session.school_id))
WITH CHECK (app_host_allows_school(auth_school_session.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.bell_period
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('bell_template', bell_period.bell_template_id))
WITH CHECK (app_host_allows_reference('bell_template', bell_period.bell_template_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.bell_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(bell_template.school_id))
WITH CHECK (app_host_allows_school(bell_template.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.billing_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_badge
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_badge_grant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_bookmark
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_category
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_comment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_image
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_notification
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_post
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_profile
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_reaction
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.board_report
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.building
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(building.school_id))
WITH CHECK (app_host_allows_school(building.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.certificate_batch
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(certificate_batch.school_id))
WITH CHECK (app_host_allows_school(certificate_batch.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.certificate_counter
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.certificate_issuance
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(certificate_issuance.school_id))
WITH CHECK (app_host_allows_school(certificate_issuance.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.certificate_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(certificate_template.school_id))
WITH CHECK (app_host_allows_school(certificate_template.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_fund
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(class_fund.school_id))
WITH CHECK (app_host_allows_school(class_fund.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_fund_collection
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('class_fund', class_fund_collection.fund_id))
WITH CHECK (app_host_allows_reference('class_fund', class_fund_collection.fund_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_fund_collection_member
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('class_fund', class_fund_collection_member.fund_id))
WITH CHECK (app_host_allows_reference('class_fund', class_fund_collection_member.fund_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_fund_manager
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('class_fund', class_fund_manager.fund_id))
WITH CHECK (app_host_allows_reference('class_fund', class_fund_manager.fund_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_fund_transaction
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(class_fund_transaction.school_id))
WITH CHECK (app_host_allows_school(class_fund_transaction.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_join_code
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', class_join_code.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', class_join_code.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.class_tree
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(class_tree.school_id))
WITH CHECK (app_host_allows_school(class_tree.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classroom
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classroom.school_id))
WITH CHECK (app_host_allows_school(classroom.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classroom_advisor
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', classroom_advisor.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', classroom_advisor.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.cohort_classroom
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(cohort_classroom.school_id))
WITH CHECK (app_host_allows_school(cohort_classroom.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.cohort_member
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('cohort_classroom', cohort_member.cohort_id))
WITH CHECK (app_host_allows_reference('cohort_classroom', cohort_member.cohort_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.coin_ledger
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(coin_ledger.school_id))
WITH CHECK (app_host_allows_school(coin_ledger.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.coin_wallet
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(coin_wallet.school_id))
WITH CHECK (app_host_allows_school(coin_wallet.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.combined_group
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(combined_group.school_id))
WITH CHECK (app_host_allows_school(combined_group.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.combined_lesson_member
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(combined_lesson_member.school_id))
WITH CHECK (app_host_allows_school(combined_lesson_member.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.combined_lesson_plan
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(combined_lesson_plan.school_id))
WITH CHECK (app_host_allows_school(combined_lesson_plan.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.course_evaluation
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teaching_assignment', course_evaluation.teaching_assignment_id))
WITH CHECK (app_host_allows_reference('teaching_assignment', course_evaluation.teaching_assignment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.course_evaluation_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('course_evaluation', course_evaluation_item.course_evaluation_id))
WITH CHECK (app_host_allows_reference('course_evaluation', course_evaluation_item.course_evaluation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.course_evaluation_rating
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('course_evaluation', course_evaluation_rating.course_evaluation_id))
WITH CHECK (app_host_allows_reference('course_evaluation', course_evaluation_rating.course_evaluation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.course_evaluation_summary_override
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('course_evaluation', course_evaluation_summary_override.course_evaluation_id))
WITH CHECK (app_host_allows_reference('course_evaluation', course_evaluation_summary_override.course_evaluation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.curriculum_classroom_exception
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(curriculum_classroom_exception.school_id))
WITH CHECK (app_host_allows_school(curriculum_classroom_exception.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.curriculum_expectation
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(curriculum_expectation.school_id))
WITH CHECK (app_host_allows_school(curriculum_expectation.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.custom_field_def
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical() OR (custom_field_def.owner_scope::text = 'school' AND app_host_allows_school(custom_field_def.owner_id)))
WITH CHECK (app_host_is_canonical() OR (custom_field_def.owner_scope::text = 'school' AND app_host_allows_school(custom_field_def.owner_id)));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.custom_field_value
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('custom_field_def', custom_field_value.field_def_id))
WITH CHECK (app_host_allows_reference('custom_field_def', custom_field_value.field_def_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.custom_form
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(custom_form.school_id))
WITH CHECK (app_host_allows_school(custom_form.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.custom_form_entry
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('custom_form', custom_form_entry.form_id))
WITH CHECK (app_host_allows_reference('custom_form', custom_form_entry.form_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.custom_form_field
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('custom_form', custom_form_field.form_id))
WITH CHECK (app_host_allows_reference('custom_form', custom_form_field.form_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.document_export_job
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(document_export_job.school_id))
WITH CHECK (app_host_allows_school(document_export_job.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.document_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(document_template.school_id))
WITH CHECK (app_host_allows_school(document_template.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.draft_combined_block
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(draft_combined_block.school_id))
WITH CHECK (app_host_allows_school(draft_combined_block.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.draft_slot
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('timetable_draft', draft_slot.draft_id))
WITH CHECK (app_host_allows_reference('timetable_draft', draft_slot.draft_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.email_change_log
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.enrollment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', enrollment.student_id))
WITH CHECK (app_host_allows_reference('student', enrollment.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.enrollment_change_log
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', enrollment_change_log.student_id))
WITH CHECK (app_host_allows_reference('student', enrollment_change_log.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.enrollment_token
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', enrollment_token.student_id))
WITH CHECK (app_host_allows_reference('student', enrollment_token.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.evaluation_profile
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(evaluation_profile.school_id))
WITH CHECK (app_host_allows_school(evaluation_profile.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.evaluation_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(evaluation_template.school_id))
WITH CHECK (app_host_allows_school(evaluation_template.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.evaluation_template_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('evaluation_template', evaluation_template_item.template_id))
WITH CHECK (app_host_allows_reference('evaluation_template', evaluation_template_item.template_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam.school_id))
WITH CHECK (app_host_allows_school(exam.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_asset.school_id))
WITH CHECK (app_host_allows_school(exam_asset.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_attempt
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_attempt.school_id))
WITH CHECK (app_host_allows_school(exam_attempt.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_attempt_recovery
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_attempt_recovery.school_id))
WITH CHECK (app_host_allows_school(exam_attempt_recovery.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_check_case
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_check_case.school_id))
WITH CHECK (app_host_allows_school(exam_check_case.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_delivery
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_delivery.school_id))
WITH CHECK (app_host_allows_school(exam_delivery.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_draft_question
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_draft_question.school_id))
WITH CHECK (app_host_allows_school(exam_draft_question.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_draft_section
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_draft_section.school_id))
WITH CHECK (app_host_allows_school(exam_draft_section.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_draft_trash
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_draft_trash.school_id))
WITH CHECK (app_host_allows_school(exam_draft_trash.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_grade_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_grade_item.school_id))
WITH CHECK (app_host_allows_school(exam_grade_item.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_grade_run
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_grade_run.school_id))
WITH CHECK (app_host_allows_school(exam_grade_run.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_grade_work_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_grade_work_item.school_id))
WITH CHECK (app_host_allows_school(exam_grade_work_item.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_grading_design
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_grading_design.school_id))
WITH CHECK (app_host_allows_school(exam_grading_design.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_grading_route
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_grading_trial
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_grading_trial.school_id))
WITH CHECK (app_host_allows_school(exam_grading_trial.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_import_batch
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_import_batch.school_id))
WITH CHECK (app_host_allows_school(exam_import_batch.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_integrity_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_integrity_event.school_id))
WITH CHECK (app_host_allows_school(exam_integrity_event.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_omr_link
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_omr_link.school_id))
WITH CHECK (app_host_allows_school(exam_omr_link.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_response
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_response.school_id))
WITH CHECK (app_host_allows_school(exam_response.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_revision
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_revision.school_id))
WITH CHECK (app_host_allows_school(exam_revision.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_revision_key
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_revision_key.school_id))
WITH CHECK (app_host_allows_school(exam_revision_key.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_score_sync
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_score_sync.school_id))
WITH CHECK (app_host_allows_school(exam_score_sync.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.gamification_config
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(gamification_config.school_id))
WITH CHECK (app_host_allows_school(gamification_config.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.gift_code_redemption
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grade_band
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('grade_scale', grade_band.grade_scale_id))
WITH CHECK (app_host_allows_reference('grade_scale', grade_band.grade_scale_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grade_change_log
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('score', grade_change_log.score_id))
WITH CHECK (app_host_allows_reference('score', grade_change_log.score_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grade_finalization
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teaching_assignment', grade_finalization.teaching_assignment_id))
WITH CHECK (app_host_allows_reference('teaching_assignment', grade_finalization.teaching_assignment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grade_finalization_result
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('grade_finalization', grade_finalization_result.finalization_id))
WITH CHECK (app_host_allows_reference('grade_finalization', grade_finalization_result.finalization_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grade_scale
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical() OR (grade_scale.owner_scope::text = 'school' AND app_host_allows_school(grade_scale.owner_id)))
WITH CHECK (app_host_is_canonical() OR (grade_scale.owner_scope::text = 'school' AND app_host_allows_school(grade_scale.owner_id)));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grading_scheme
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teaching_assignment', grading_scheme.teaching_assignment_id))
WITH CHECK (app_host_allows_reference('teaching_assignment', grading_scheme.teaching_assignment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grading_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(grading_template.school_id))
WITH CHECK (app_host_allows_school(grading_template.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grading_window
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(grading_window.school_id))
WITH CHECK (app_host_allows_school(grading_window.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.grading_window_exception
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(grading_window_exception.school_id))
WITH CHECK (app_host_allows_school(grading_window_exception.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.home_location_submission
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', home_location_submission.student_id))
WITH CHECK (app_host_allows_reference('student', home_location_submission.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.home_visit_assignment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('home_visit_collection', home_visit_assignment.collection_id))
WITH CHECK (app_host_allows_reference('home_visit_collection', home_visit_assignment.collection_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.home_visit_collection
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(home_visit_collection.school_id))
WITH CHECK (app_host_allows_school(home_visit_collection.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.home_visit_form_response
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('home_visit_collection', home_visit_form_response.collection_id))
WITH CHECK (app_host_allows_reference('home_visit_collection', home_visit_form_response.collection_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.home_visit_form_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(home_visit_form_template.school_id))
WITH CHECK (app_host_allows_school(home_visit_form_template.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.home_visit_plan_day
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('home_visit_collection', home_visit_plan_day.collection_id))
WITH CHECK (app_host_allows_reference('home_visit_collection', home_visit_plan_day.collection_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.homeroom_assignment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', homeroom_assignment.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', homeroom_assignment.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.homeroom_permission
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', homeroom_permission.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', homeroom_permission.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_connection
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_operation
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(integration_operation.school_id))
WITH CHECK (app_host_allows_school(integration_operation.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_operation_compensation
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('integration_operation', integration_operation_compensation.operation_id))
WITH CHECK (app_host_allows_reference('integration_operation', integration_operation_compensation.operation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_operation_verification
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('integration_operation', integration_operation_verification.operation_id))
WITH CHECK (app_host_allows_reference('integration_operation', integration_operation_verification.operation_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_preference
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_privacy_custom_field
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.integration_privacy_policy
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.island
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(island.school_id))
WITH CHECK (app_host_allows_school(island.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.island_decoration
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('island', island_decoration.island_id))
WITH CHECK (app_host_allows_reference('island', island_decoration.island_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.island_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('island', island_event.island_id))
WITH CHECK (app_host_allows_reference('island', island_event.island_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.island_plot
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('island', island_plot.island_id))
WITH CHECK (app_host_allows_reference('island', island_plot.island_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.learning_unit
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(learning_unit.school_id))
WITH CHECK (app_host_allows_school(learning_unit.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.leave_reason
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(leave_reason.school_id))
WITH CHECK (app_host_allows_school(leave_reason.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.leave_request
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', leave_request.student_id))
WITH CHECK (app_host_allows_reference('student', leave_request.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.legal_account_action_history
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.legal_account_state
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.legal_document_content
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.legal_document_current
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.legal_document_version
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.legal_manifest_state
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.material_preset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.mcp_export
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.no_class_day
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(no_class_day.school_id))
WITH CHECK (app_host_allows_school(no_class_day.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.notification
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.notification_setting
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_valid())
WITH CHECK (app_host_is_valid());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.omr_scan
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.omr_sheet
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.parent_link
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', parent_link.student_id))
WITH CHECK (app_host_allows_reference('student', parent_link.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.payment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.period_definition
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(period_definition.school_id))
WITH CHECK (app_host_allows_school(period_definition.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.platform_communication
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.platform_communication_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.platform_communication_recipient
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.promotion_run
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(promotion_run.school_id))
WITH CHECK (app_host_allows_school(promotion_run.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.registrar_membership
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(registrar_membership.school_id))
WITH CHECK (app_host_allows_school(registrar_membership.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.room
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(room.school_id))
WITH CHECK (app_host_allows_school(room.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.savings_account
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(savings_account.school_id))
WITH CHECK (app_host_allows_school(savings_account.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.savings_classroom_setting
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(savings_classroom_setting.school_id))
WITH CHECK (app_host_allows_school(savings_classroom_setting.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.savings_interest_period
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', savings_interest_period.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', savings_interest_period.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.savings_txn
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('savings_account', savings_txn.account_id))
WITH CHECK (app_host_allows_reference('savings_account', savings_txn.account_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.schedule_claim
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('timetable_draft', schedule_claim.draft_id))
WITH CHECK (app_host_allows_reference('timetable_draft', schedule_claim.draft_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.schedule_job
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(schedule_job.school_id))
WITH CHECK (app_host_allows_school(schedule_job.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.scheduling_requirement
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(scheduling_requirement.school_id))
WITH CHECK (app_host_allows_school(scheduling_requirement.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school.id))
WITH CHECK (app_host_allows_school(school.id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_announcement
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_announcement.school_id))
WITH CHECK (app_host_allows_school(school_announcement.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_auth_handoff
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_auth_handoff.school_id))
WITH CHECK (app_host_allows_school(school_auth_handoff.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_curriculum_version
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_curriculum_version.school_id))
WITH CHECK (app_host_allows_school(school_curriculum_version.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_domain
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_domain.school_id))
WITH CHECK (app_host_allows_school(school_domain.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_inquiry
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_invite
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_invite.school_id))
WITH CHECK (app_host_allows_school(school_invite.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_operation_job
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_operation_job.school_id))
WITH CHECK (app_host_allows_school(school_operation_job.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_operation_job_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('school_operation_job', school_operation_job_item.job_id))
WITH CHECK (app_host_allows_reference('school_operation_job', school_operation_job_item.job_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_payment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_payment.school_id))
WITH CHECK (app_host_allows_school(school_payment.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.score
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('assessment', score.assessment_id))
WITH CHECK (app_host_allows_reference('assessment', score.assessment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.score_policy
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teaching_assignment', score_policy.teaching_assignment_id))
WITH CHECK (app_host_allows_reference('teaching_assignment', score_policy.teaching_assignment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.signature_set
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(signature_set.school_id))
WITH CHECK (app_host_allows_school(signature_set.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(student.school_id))
WITH CHECK (app_host_allows_school(student.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student_account
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', student_account.student_id))
WITH CHECK (app_host_allows_reference('student', student_account.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student_badge
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(student_badge.school_id))
WITH CHECK (app_host_allows_school(student_badge.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student_points_ledger
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(student_points_ledger.school_id))
WITH CHECK (app_host_allows_school(student_points_ledger.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student_points_wallet
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(student_points_wallet.school_id))
WITH CHECK (app_host_allows_school(student_points_wallet.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.study_suspension
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', study_suspension.student_id))
WITH CHECK (app_host_allows_reference('student', study_suspension.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.subject
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(subject.school_id))
WITH CHECK (app_host_allows_school(subject.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.subject_grade
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('student', subject_grade.student_id))
WITH CHECK (app_host_allows_reference('student', subject_grade.student_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.subject_grade_cutoff
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('subject', subject_grade_cutoff.subject_id))
WITH CHECK (app_host_allows_reference('subject', subject_grade_cutoff.subject_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.submission
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(submission.school_id))
WITH CHECK (app_host_allows_school(submission.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.subscription
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(subscription.school_id))
WITH CHECK (app_host_allows_school(subscription.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.support_ticket
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.support_ticket_message
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_asset.school_id))
WITH CHECK (app_host_allows_school(teacher_asset.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_asset_variant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teacher_asset', teacher_asset_variant.asset_id))
WITH CHECK (app_host_allows_reference('teacher_asset', teacher_asset_variant.asset_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_assistant_item_state
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_assistant_item_state.school_id))
WITH CHECK (app_host_allows_school(teacher_assistant_item_state.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_availability
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_availability.school_id))
WITH CHECK (app_host_allows_school(teacher_availability.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_membership
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_membership.school_id))
WITH CHECK (app_host_allows_school(teacher_membership.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_block_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_block_asset.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_block_asset.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_entry
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_entry.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_entry.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_entry_resource
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_entry_resource.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_entry_resource.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_file
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_file.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_file.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_folder
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_folder.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_folder.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_section
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_section.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_section.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_portfolio_site
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_portfolio_site.school_id))
WITH CHECK (app_host_allows_school(teacher_portfolio_site.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work.school_id))
WITH CHECK (app_host_allows_school(teacher_work.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_classroom
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_classroom.school_id))
WITH CHECK (app_host_allows_school(teacher_work_classroom.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_collection
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_collection.school_id))
WITH CHECK (app_host_allows_school(teacher_work_collection.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_collection_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_collection_item.school_id))
WITH CHECK (app_host_allows_school(teacher_work_collection_item.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_fact
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_fact.school_id))
WITH CHECK (app_host_allows_school(teacher_work_fact.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_metadata_state
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_metadata_state.school_id))
WITH CHECK (app_host_allows_school(teacher_work_metadata_state.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_resource
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_resource.school_id))
WITH CHECK (app_host_allows_school(teacher_work_resource.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_role_item
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_role_item.school_id))
WITH CHECK (app_host_allows_school(teacher_work_role_item.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_work_subject
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_work_subject.school_id))
WITH CHECK (app_host_allows_school(teacher_work_subject.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_assignment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('classroom', teaching_assignment.classroom_id))
WITH CHECK (app_host_allows_reference('classroom', teaching_assignment.classroom_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_assignment_request
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teaching_assignment_request.school_id))
WITH CHECK (app_host_allows_school(teaching_assignment_request.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_handover
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teaching_handover.school_id))
WITH CHECK (app_host_allows_school(teaching_handover.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_log
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teaching_log.school_id))
WITH CHECK (app_host_allows_school(teaching_log.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_log_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teaching_log_asset.school_id))
WITH CHECK (app_host_allows_school(teaching_log_asset.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.template_lock
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(template_lock.school_id))
WITH CHECK (app_host_allows_school(template_lock.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.term_period_override
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('academic_term', term_period_override.academic_term_id))
WITH CHECK (app_host_allows_reference('academic_term', term_period_override.academic_term_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.timetable_draft
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(timetable_draft.school_id))
WITH CHECK (app_host_allows_school(timetable_draft.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.timetable_slot
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teaching_assignment', timetable_slot.teaching_assignment_id))
WITH CHECK (app_host_allows_reference('teaching_assignment', timetable_slot.teaching_assignment_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.timetable_slot_history
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(timetable_slot_history.school_id))
WITH CHECK (app_host_allows_school(timetable_slot_history.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.timetable_work_view
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(timetable_work_view.school_id))
WITH CHECK (app_host_allows_school(timetable_work_view.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.tree_water
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('class_tree', tree_water.tree_id))
WITH CHECK (app_host_allows_reference('class_tree', tree_water.tree_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.visibility_rule
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_reference('teacher_membership', visibility_rule.owner_membership_id))
WITH CHECK (app_host_allows_reference('teacher_membership', visibility_rule.owner_membership_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.workspace
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_is_canonical())
WITH CHECK (app_host_is_canonical());
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_host_is_canonical() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_host_is_canonical() TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_host_school_id() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_host_school_id() TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_host_allows_school(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_host_allows_school(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_host_is_valid() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_host_is_valid() TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_host_allows_account(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_host_allows_account(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_host_allows_reference(text, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_host_allows_reference(text, uuid) TO app_rls, neon_service;

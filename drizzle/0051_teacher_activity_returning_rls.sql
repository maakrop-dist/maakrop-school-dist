DROP POLICY IF EXISTS activity_event_teacher_select ON activity_event;
CREATE POLICY activity_event_teacher_select ON activity_event
FOR SELECT TO app_rls
USING (app_can_create_activity_event(
workspace_id,
school_id,
academic_term_id,
creator_teacher_membership_id
));
DROP POLICY IF EXISTS activity_event_teacher_update ON activity_event;
CREATE POLICY activity_event_teacher_update ON activity_event
FOR UPDATE TO app_rls
USING (app_can_create_activity_event(
workspace_id,
school_id,
academic_term_id,
creator_teacher_membership_id
))
WITH CHECK (app_can_create_activity_event(
workspace_id,
school_id,
academic_term_id,
creator_teacher_membership_id
));
DROP POLICY IF EXISTS activity_event_teacher_delete ON activity_event;
CREATE POLICY activity_event_teacher_delete ON activity_event
FOR DELETE TO app_rls
USING (
app_can_create_activity_event(
workspace_id,
school_id,
academic_term_id,
creator_teacher_membership_id
)
AND status IN ('draft', 'cancelled')
);

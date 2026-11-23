DROP POLICY IF EXISTS score_policy_school_teacher ON score_policy;
--> statement-breakpoint
CREATE POLICY score_policy_school_teacher ON score_policy
FOR ALL TO app_rls
USING (
teaching_assignment_id IN (
SELECT ta.id FROM teaching_assignment ta
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND ta.classroom_id IN (SELECT id FROM classroom WHERE school_id IN (SELECT app_school_classroom_ids()))
)
)
WITH CHECK (
teaching_assignment_id IN (
SELECT ta.id FROM teaching_assignment ta
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND ta.classroom_id IN (SELECT id FROM classroom WHERE school_id IN (SELECT app_school_classroom_ids()))
)
);

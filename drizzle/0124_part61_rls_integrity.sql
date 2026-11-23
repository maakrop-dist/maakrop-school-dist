DROP POLICY IF EXISTS score_policy_school_teacher ON score_policy;
--> statement-breakpoint
CREATE POLICY score_policy_school_teacher ON score_policy
FOR ALL TO app_rls
USING (
teaching_assignment_id IN (
SELECT ta.id
FROM teaching_assignment ta
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND ta.classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
teaching_assignment_id IN (
SELECT ta.id
FROM teaching_assignment ta
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND ta.classroom_id IN (SELECT app_school_classroom_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_insert ON learning_unit;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_update ON learning_unit;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_delete ON learning_unit;
--> statement-breakpoint
CREATE POLICY learning_unit_app_insert ON learning_unit
FOR INSERT TO app_rls
WITH CHECK (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = learning_unit.teacher_membership_id
AND tm.school_id = learning_unit.school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
);
--> statement-breakpoint
CREATE POLICY learning_unit_app_update ON learning_unit
FOR UPDATE TO app_rls
USING (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = learning_unit.teacher_membership_id
AND tm.school_id = learning_unit.school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
)
WITH CHECK (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = learning_unit.teacher_membership_id
AND tm.school_id = learning_unit.school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
);
--> statement-breakpoint
CREATE POLICY learning_unit_app_delete ON learning_unit
FOR DELETE TO app_rls
USING (
(teacher_membership_id IS NULL AND app_can_manage_owner_scope(workspace_id, school_id))
OR EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = learning_unit.teacher_membership_id
AND tm.school_id = learning_unit.school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
);

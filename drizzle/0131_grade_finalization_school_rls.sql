DROP POLICY IF EXISTS grade_finalization_school_teacher ON grade_finalization;
--> statement-breakpoint
CREATE POLICY grade_finalization_school_teacher ON grade_finalization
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
DROP POLICY IF EXISTS grade_finalization_result_school_teacher ON grade_finalization_result;
--> statement-breakpoint
CREATE POLICY grade_finalization_result_school_teacher ON grade_finalization_result
FOR ALL TO app_rls
USING (
finalization_id IN (
SELECT gf.id
FROM grade_finalization gf
JOIN teaching_assignment ta ON ta.id = gf.teaching_assignment_id
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND ta.classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
finalization_id IN (
SELECT gf.id
FROM grade_finalization gf
JOIN teaching_assignment ta ON ta.id = gf.teaching_assignment_id
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND ta.classroom_id IN (SELECT app_school_classroom_ids())
)
);

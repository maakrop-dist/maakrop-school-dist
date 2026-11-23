DO $$
BEGIN
IF EXISTS (
SELECT 1 FROM teaching_assignment
GROUP BY teacher_membership_id, subject_id, classroom_id
HAVING count(*) > 1
) THEN
RAISE EXCEPTION 'teaching_assignment contains duplicate teacher/subject/classroom tuples; resolve references before migration 0133';
END IF;
END $$;
--> statement-breakpoint
CREATE UNIQUE INDEX "teaching_assignment_teacher_subject_classroom_uq"
ON "teaching_assignment" ("teacher_membership_id", "subject_id", "classroom_id");

CREATE TABLE course_evaluation_summary_override (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
course_evaluation_id uuid NOT NULL REFERENCES course_evaluation(id) ON DELETE CASCADE,
student_id uuid NOT NULL REFERENCES student(id),
level_value integer NOT NULL,
reason text NOT NULL,
evaluator_account_id uuid NOT NULL REFERENCES account(id),
created_at timestamptz DEFAULT now() NOT NULL,
updated_at timestamptz DEFAULT now() NOT NULL,
CONSTRAINT course_evaluation_summary_override_student_uq UNIQUE(course_evaluation_id, student_id),
CONSTRAINT course_evaluation_summary_override_level_ck CHECK (level_value BETWEEN 0 AND 100),
CONSTRAINT course_evaluation_summary_override_reason_ck CHECK (length(btrim(reason)) > 0)
);
--> statement-breakpoint
CREATE INDEX course_evaluation_summary_override_evaluation_idx ON course_evaluation_summary_override(course_evaluation_id);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_course_evaluation_student(p_evaluation_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT app_can_manage_course_evaluation(p_evaluation_id) AND EXISTS (
SELECT 1 FROM course_evaluation ce
JOIN teaching_assignment ta ON ta.id = ce.teaching_assignment_id
JOIN enrollment e ON e.classroom_id = ta.classroom_id AND e.student_id = p_student_id AND e.status = 'active'
WHERE ce.id = p_evaluation_id
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_course_evaluation_student(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_course_evaluation_student(uuid, uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE course_evaluation_summary_override ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE course_evaluation_summary_override FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY course_evaluation_summary_override_teacher ON course_evaluation_summary_override FOR ALL TO app_rls
USING (app_can_manage_course_evaluation(course_evaluation_id))
WITH CHECK (
app_valid_course_evaluation_student(course_evaluation_id, student_id)
AND evaluator_account_id = app_current_account()
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON course_evaluation_summary_override TO app_rls;

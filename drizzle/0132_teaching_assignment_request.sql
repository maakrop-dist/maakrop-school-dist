CREATE TABLE teaching_assignment_request (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
subject_id uuid NOT NULL REFERENCES subject(id),
classroom_id uuid NOT NULL REFERENCES classroom(id),
periods_per_week integer NOT NULL,
block_pattern jsonb,
max_per_day integer NOT NULL DEFAULT 1,
min_days_between integer,
required_room_id uuid REFERENCES room(id),
required_room_type room_type,
allowed_days integer[],
status text NOT NULL DEFAULT 'pending',
reviewed_by uuid REFERENCES account(id),
reviewed_at timestamptz,
rejection_reason text,
approved_teaching_assignment_id uuid REFERENCES teaching_assignment(id) ON DELETE SET NULL,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_assignment_request_ppw_ck CHECK (periods_per_week BETWEEN 1 AND 40),
CONSTRAINT teaching_assignment_request_mpd_ck CHECK (max_per_day >= 1),
CONSTRAINT teaching_assignment_request_status_ck CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
CONSTRAINT teaching_assignment_request_review_ck CHECK (
(status IN ('pending', 'cancelled') AND reviewed_by IS NULL AND reviewed_at IS NULL AND approved_teaching_assignment_id IS NULL)
OR (status = 'approved' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)
OR (status = 'rejected' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL AND approved_teaching_assignment_id IS NULL)
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX teaching_assignment_request_pending_uq
ON teaching_assignment_request (teacher_membership_id, subject_id, classroom_id)
WHERE status = 'pending';
--> statement-breakpoint
CREATE INDEX teaching_assignment_request_school_term_status_idx
ON teaching_assignment_request (school_id, academic_term_id, status);
--> statement-breakpoint
CREATE INDEX teaching_assignment_request_teacher_idx
ON teaching_assignment_request (teacher_membership_id, status);
--> statement-breakpoint
INSERT INTO teaching_assignment_request (
school_id,
academic_term_id,
teacher_membership_id,
subject_id,
classroom_id,
periods_per_week,
block_pattern,
max_per_day,
min_days_between,
required_room_id,
required_room_type,
allowed_days,
status,
created_at,
updated_at
)
SELECT
sr.school_id,
sr.academic_term_id,
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
sr.periods_per_week,
sr.block_pattern,
sr.max_per_day,
sr.min_days_between,
sr.required_room_id,
sr.required_room_type,
sr.allowed_days,
'pending',
sr.created_at,
sr.updated_at
FROM scheduling_requirement sr
JOIN teaching_assignment ta ON ta.id = sr.teaching_assignment_id
WHERE sr.source = 'teacher' AND sr.confirmed_at IS NULL
ON CONFLICT (teacher_membership_id, subject_id, classroom_id) WHERE status = 'pending'
DO NOTHING;
--> statement-breakpoint
DO $$
BEGIN
IF EXISTS (
SELECT 1
FROM scheduling_requirement sr
WHERE sr.source = 'teacher'
AND sr.confirmed_at IS NULL
AND (
EXISTS (SELECT 1 FROM assignment_assistant x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM course_evaluation x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM draft_slot x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM grade_change_log x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM grade_finalization x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM grading_scheme x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM score_policy x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM subject_grade x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM subject_grade_cutoff x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM teaching_handover x WHERE x.from_ta_id = sr.teaching_assignment_id OR x.to_ta_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM teaching_log x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
OR EXISTS (SELECT 1 FROM timetable_slot x WHERE x.teaching_assignment_id = sr.teaching_assignment_id)
)
) THEN
RAISE EXCEPTION 'legacy pending teaching assignment has dependent data; review before migration';
END IF;
END $$;
--> statement-breakpoint
DELETE FROM teaching_assignment ta
USING scheduling_requirement sr
WHERE sr.teaching_assignment_id = ta.id
AND sr.source = 'teacher'
AND sr.confirmed_at IS NULL;
--> statement-breakpoint
ALTER TABLE teaching_assignment_request ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teaching_assignment_request FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON teaching_assignment_request TO app_rls;
--> statement-breakpoint
CREATE POLICY teaching_assignment_request_teacher_read ON teaching_assignment_request
FOR SELECT TO app_rls
USING (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND school_id IN (SELECT app_teacher_school_ids())
);
--> statement-breakpoint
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
--> statement-breakpoint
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
--> statement-breakpoint
CREATE POLICY teaching_assignment_request_registrar_read ON teaching_assignment_request
FOR SELECT TO app_rls
USING (school_id IN (SELECT app_registrar_school_ids()));
--> statement-breakpoint
CREATE POLICY teaching_assignment_request_registrar_update ON teaching_assignment_request
FOR UPDATE TO app_rls
USING (school_id IN (SELECT app_registrar_school_ids()))
WITH CHECK (school_id IN (SELECT app_registrar_school_ids()));

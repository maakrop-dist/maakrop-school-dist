CREATE TABLE IF NOT EXISTS timetable_slot_history (
id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
source_slot_id uuid NOT NULL,
teaching_assignment_id uuid NOT NULL,
teacher_membership_id uuid NOT NULL,
subject_id uuid NOT NULL,
classroom_id uuid NOT NULL,
workspace_id uuid,
school_id uuid,
academic_term_id uuid NOT NULL,
day_of_week integer NOT NULL,
period_no integer NOT NULL,
combined_group_id uuid,
room_id uuid,
valid_from date NOT NULL,
valid_to date,
captured_at timestamp with time zone NOT NULL DEFAULT now(),
CONSTRAINT timetable_slot_history_scope_ck CHECK (num_nonnulls(workspace_id, school_id) = 1),
CONSTRAINT timetable_slot_history_day_ck CHECK (day_of_week BETWEEN 1 AND 5),
CONSTRAINT timetable_slot_history_range_ck CHECK (valid_to IS NULL OR valid_to >= valid_from)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS timetable_slot_history_term_date_idx
ON timetable_slot_history (academic_term_id, day_of_week, valid_from, valid_to);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS timetable_slot_history_teacher_date_idx
ON timetable_slot_history (teacher_membership_id, academic_term_id, day_of_week, valid_from, valid_to);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS timetable_slot_history_target_date_idx
ON timetable_slot_history (subject_id, classroom_id, academic_term_id, day_of_week, valid_from, valid_to);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS timetable_slot_history_combined_date_idx
ON timetable_slot_history (combined_group_id, academic_term_id, day_of_week, valid_from, valid_to)
WHERE combined_group_id IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS timetable_slot_history_one_open_source_uq
ON timetable_slot_history (source_slot_id)
WHERE valid_to IS NULL;
--> statement-breakpoint
INSERT INTO timetable_slot_history (
source_slot_id,
teaching_assignment_id,
teacher_membership_id,
subject_id,
classroom_id,
workspace_id,
school_id,
academic_term_id,
day_of_week,
period_no,
combined_group_id,
room_id,
valid_from,
valid_to,
captured_at
)
SELECT
ts.id,
ta.id,
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id,
ts.day_of_week,
ts.period_no,
ts.combined_group_id,
ts.room_id,
COALESCE(t.start_date, ts.created_at::date),
NULL,
now()
FROM timetable_slot ts
JOIN teaching_assignment ta ON ta.id = ts.teaching_assignment_id
JOIN classroom c ON c.id = ta.classroom_id
JOIN academic_term t ON t.id = c.academic_term_id
WHERE NOT EXISTS (
SELECT 1
FROM timetable_slot_history h
WHERE h.source_slot_id = ts.id
AND h.valid_to IS NULL
);
--> statement-breakpoint
ALTER TABLE timetable_slot_history ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_history_app_read ON timetable_slot_history;
--> statement-breakpoint
CREATE POLICY timetable_slot_history_app_read ON timetable_slot_history
FOR SELECT TO app_rls
USING (app_can_read_classroom(classroom_id, workspace_id, school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_history_app_insert ON timetable_slot_history;
--> statement-breakpoint
CREATE POLICY timetable_slot_history_app_insert ON timetable_slot_history
FOR INSERT TO app_rls
WITH CHECK (app_can_schedule_teaching_assignment(teaching_assignment_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_history_app_update ON timetable_slot_history;
--> statement-breakpoint
CREATE POLICY timetable_slot_history_app_update ON timetable_slot_history
FOR UPDATE TO app_rls
USING (valid_to IS NULL AND app_can_schedule_teaching_assignment(teaching_assignment_id))
WITH CHECK (app_can_schedule_teaching_assignment(teaching_assignment_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_history_app_delete ON timetable_slot_history;
--> statement-breakpoint
CREATE POLICY timetable_slot_history_app_delete ON timetable_slot_history
FOR DELETE TO app_rls
USING (
valid_to IS NULL
AND valid_from >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
AND app_can_schedule_teaching_assignment(teaching_assignment_id)
);
--> statement-breakpoint
GRANT SELECT, INSERT, DELETE ON timetable_slot_history TO app_rls;
--> statement-breakpoint
GRANT UPDATE (valid_to) ON timetable_slot_history TO app_rls;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_insert ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_10_insert AS
ON INSERT TO timetable_slot
DO ALSO
INSERT INTO timetable_slot_history (
source_slot_id,
teaching_assignment_id,
teacher_membership_id,
subject_id,
classroom_id,
workspace_id,
school_id,
academic_term_id,
day_of_week,
period_no,
combined_group_id,
room_id,
valid_from,
valid_to,
captured_at
)
SELECT
NEW.id,
ta.id,
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id,
NEW.day_of_week,
NEW.period_no,
NEW.combined_group_id,
NEW.room_id,
COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE),
NULL,
now()
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_update_trim ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_10_update_trim AS
ON UPDATE TO timetable_slot
DO ALSO
DELETE FROM timetable_slot_history
WHERE source_slot_id = OLD.id
AND valid_to IS NULL
AND valid_from >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE);
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_20_update_close ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_20_update_close AS
ON UPDATE TO timetable_slot
DO ALSO
UPDATE timetable_slot_history
SET valid_to = COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE) - 1
WHERE source_slot_id = OLD.id
AND valid_to IS NULL
AND valid_from < COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE);
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_30_update_insert ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_30_update_insert AS
ON UPDATE TO timetable_slot
DO ALSO
INSERT INTO timetable_slot_history (
source_slot_id,
teaching_assignment_id,
teacher_membership_id,
subject_id,
classroom_id,
workspace_id,
school_id,
academic_term_id,
day_of_week,
period_no,
combined_group_id,
room_id,
valid_from,
valid_to,
captured_at
)
SELECT
NEW.id,
ta.id,
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id,
NEW.day_of_week,
NEW.period_no,
NEW.combined_group_id,
NEW.room_id,
COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE),
NULL,
now()
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_delete_trim ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_10_delete_trim AS
ON DELETE TO timetable_slot
DO ALSO
DELETE FROM timetable_slot_history
WHERE source_slot_id = OLD.id
AND valid_to IS NULL
AND valid_from >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE);
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_20_delete_close ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_20_delete_close AS
ON DELETE TO timetable_slot
DO ALSO
UPDATE timetable_slot_history
SET valid_to = COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE) - 1
WHERE source_slot_id = OLD.id
AND valid_to IS NULL
AND valid_from < COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE);

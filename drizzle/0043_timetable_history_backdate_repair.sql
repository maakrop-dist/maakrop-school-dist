DROP POLICY IF EXISTS timetable_slot_history_app_update ON timetable_slot_history;
--> statement-breakpoint
CREATE POLICY timetable_slot_history_app_update ON timetable_slot_history
FOR UPDATE TO app_rls
USING (
valid_from < COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
AND (
valid_to IS NULL
OR valid_to >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
)
AND app_can_schedule_teaching_assignment(teaching_assignment_id)
)
WITH CHECK (app_can_schedule_teaching_assignment(teaching_assignment_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_history_app_delete ON timetable_slot_history;
--> statement-breakpoint
CREATE POLICY timetable_slot_history_app_delete ON timetable_slot_history
FOR DELETE TO app_rls
USING (
valid_from >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
AND app_can_schedule_teaching_assignment(teaching_assignment_id)
);
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_update_trim ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_10_update_trim AS
ON UPDATE TO timetable_slot
DO ALSO
DELETE FROM timetable_slot_history
WHERE source_slot_id = OLD.id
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
AND valid_from < COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
AND (
valid_to IS NULL
OR valid_to >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
);
--> statement-breakpoint
DROP RULE IF EXISTS timetable_slot_history_10_delete_trim ON timetable_slot;
--> statement-breakpoint
CREATE RULE timetable_slot_history_10_delete_trim AS
ON DELETE TO timetable_slot
DO ALSO
DELETE FROM timetable_slot_history
WHERE source_slot_id = OLD.id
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
AND valid_from < COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
AND (
valid_to IS NULL
OR valid_to >= COALESCE(NULLIF(current_setting('app.timetable_effective_date', true), '')::date, CURRENT_DATE)
);

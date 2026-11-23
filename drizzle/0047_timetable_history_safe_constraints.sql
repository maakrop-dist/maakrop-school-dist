CREATE EXTENSION IF NOT EXISTS btree_gist;
--> statement-breakpoint
DO $$
BEGIN
IF EXISTS (
SELECT 1
FROM timetable_slot_history a
JOIN timetable_slot_history b
ON a.id < b.id
AND a.source_slot_id = b.source_slot_id
AND daterange(a.valid_from, COALESCE(a.valid_to + 1, 'infinity'::date), '[)')
&& daterange(b.valid_from, COALESCE(b.valid_to + 1, 'infinity'::date), '[)')
) THEN
RAISE EXCEPTION 'Part 50 Wave E preflight: overlapping ranges exist for the same source slot';
END IF;
IF EXISTS (
SELECT 1
FROM timetable_slot_history a
JOIN timetable_slot_history b
ON a.id < b.id
AND a.academic_term_id = b.academic_term_id
AND a.classroom_id = b.classroom_id
AND a.day_of_week = b.day_of_week
AND a.period_no = b.period_no
AND daterange(a.valid_from, COALESCE(a.valid_to + 1, 'infinity'::date), '[)')
&& daterange(b.valid_from, COALESCE(b.valid_to + 1, 'infinity'::date), '[)')
) THEN
RAISE EXCEPTION 'Part 50 Wave E preflight: overlapping classroom timetable ranges exist';
END IF;
IF EXISTS (
SELECT 1
FROM timetable_slot_history a
JOIN timetable_slot_history b
ON a.id < b.id
AND a.academic_term_id = b.academic_term_id
AND a.teacher_membership_id = b.teacher_membership_id
AND a.day_of_week = b.day_of_week
AND a.period_no = b.period_no
AND COALESCE(a.combined_group_id, a.source_slot_id)
<> COALESCE(b.combined_group_id, b.source_slot_id)
AND daterange(a.valid_from, COALESCE(a.valid_to + 1, 'infinity'::date), '[)')
&& daterange(b.valid_from, COALESCE(b.valid_to + 1, 'infinity'::date), '[)')
) THEN
RAISE EXCEPTION 'Part 50 Wave E preflight: overlapping teacher timetable ranges exist';
END IF;
END
$$;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM pg_constraint
WHERE conname = 'timetable_slot_history_source_range_excl'
AND conrelid = 'timetable_slot_history'::regclass
) THEN
ALTER TABLE timetable_slot_history
ADD CONSTRAINT timetable_slot_history_source_range_excl
EXCLUDE USING gist (
source_slot_id WITH =,
daterange(valid_from, COALESCE(valid_to + 1, 'infinity'::date), '[)') WITH &&
)
DEFERRABLE INITIALLY DEFERRED;
END IF;
END
$$;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM pg_constraint
WHERE conname = 'timetable_slot_history_classroom_range_excl'
AND conrelid = 'timetable_slot_history'::regclass
) THEN
ALTER TABLE timetable_slot_history
ADD CONSTRAINT timetable_slot_history_classroom_range_excl
EXCLUDE USING gist (
academic_term_id WITH =,
classroom_id WITH =,
day_of_week WITH =,
period_no WITH =,
daterange(valid_from, COALESCE(valid_to + 1, 'infinity'::date), '[)') WITH &&
)
DEFERRABLE INITIALLY DEFERRED;
END IF;
END
$$;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM pg_constraint
WHERE conname = 'timetable_slot_history_teacher_range_excl'
AND conrelid = 'timetable_slot_history'::regclass
) THEN
ALTER TABLE timetable_slot_history
ADD CONSTRAINT timetable_slot_history_teacher_range_excl
EXCLUDE USING gist (
academic_term_id WITH =,
teacher_membership_id WITH =,
day_of_week WITH =,
period_no WITH =,
(COALESCE(combined_group_id, source_slot_id)) WITH <>,
daterange(valid_from, COALESCE(valid_to + 1, 'infinity'::date), '[)') WITH &&
)
DEFERRABLE INITIALLY DEFERRED;
END IF;
END
$$;
--> statement-breakpoint

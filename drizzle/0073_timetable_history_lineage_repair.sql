WITH candidate_mapping AS (
SELECT DISTINCT
ts.id AS current_source_id,
h.source_slot_id AS wrong_source_id
FROM timetable_slot ts
JOIN timetable_slot_history h
ON h.teaching_assignment_id = ts.teaching_assignment_id
AND h.day_of_week = ts.day_of_week
AND h.period_no = ts.period_no
AND h.combined_group_id IS NOT DISTINCT FROM ts.combined_group_id
AND h.room_id IS NOT DISTINCT FROM ts.room_id
AND h.valid_to IS NULL
WHERE h.source_slot_id <> ts.id
AND NOT EXISTS (
SELECT 1
FROM timetable_slot_history current_history
WHERE current_history.source_slot_id = ts.id
AND current_history.valid_to IS NULL
)
),
safe_mapping AS (
SELECT current_source_id, wrong_source_id
FROM (
SELECT
current_source_id,
wrong_source_id,
count(*) OVER (PARTITION BY current_source_id) AS current_matches,
count(*) OVER (PARTITION BY wrong_source_id) AS source_matches
FROM candidate_mapping
) candidates
WHERE current_matches = 1
AND source_matches = 1
)
UPDATE timetable_slot_history h
SET source_slot_id = safe.current_source_id
FROM safe_mapping safe
WHERE h.source_slot_id = safe.wrong_source_id;
--> statement-breakpoint
DELETE FROM timetable_slot_history
WHERE teaching_assignment_id = '019fd759-a2de-74f0-b8e4-66e94010dff5'::uuid
AND valid_from = DATE '2026-08-06'
AND valid_to IS NULL
AND (
(day_of_week = 3 AND period_no = 8 AND source_slot_id = '019fd759-a2fe-7729-9f1c-6cf36f7f839f'::uuid)
OR
(day_of_week = 4 AND period_no = 8 AND source_slot_id = '019fd759-a307-7702-9918-e1c718c612d7'::uuid)
);
--> statement-breakpoint
DO $$
BEGIN
IF EXISTS (
SELECT 1
FROM timetable_slot ts
WHERE NOT EXISTS (
SELECT 1
FROM timetable_slot_history h
WHERE h.source_slot_id = ts.id
AND h.valid_to IS NULL
AND h.teaching_assignment_id = ts.teaching_assignment_id
AND h.day_of_week = ts.day_of_week
AND h.period_no = ts.period_no
AND h.combined_group_id IS NOT DISTINCT FROM ts.combined_group_id
AND h.room_id IS NOT DISTINCT FROM ts.room_id
)
) THEN
RAISE EXCEPTION USING
ERRCODE = 'P0001',
MESSAGE = 'timetable_history_repair_incomplete_current_slot';
END IF;
IF EXISTS (
SELECT 1
FROM timetable_slot_history h
WHERE h.valid_to IS NULL
AND NOT EXISTS (
SELECT 1
FROM timetable_slot ts
WHERE ts.id = h.source_slot_id
)
) THEN
RAISE EXCEPTION USING
ERRCODE = 'P0001',
MESSAGE = 'timetable_history_repair_incomplete_open_history';
END IF;
END
$$;

CREATE OR REPLACE FUNCTION app_discard_timetable_history_range(p_history_ids uuid[])
RETURNS jsonb
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_actor uuid := app_current_account();
v_first timetable_slot_history%ROWTYPE;
v_row_count integer;
v_distinct_sources integer;
v_distinct_terms integer;
v_distinct_subjects integer;
v_distinct_classrooms integer;
v_distinct_days integer;
v_distinct_ranges integer;
v_open_rows integer;
v_combined_rows integer;
v_all_allowed boolean;
v_source_ids uuid[];
v_attendance_count integer;
v_source_id uuid;
v_selected timetable_slot_history%ROWTYPE;
v_next_id uuid;
BEGIN
IF v_actor IS NULL THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_actor_required';
END IF;
IF p_history_ids IS NULL OR cardinality(p_history_ids) < 1 OR cardinality(p_history_ids) > 32 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_history_selection';
END IF;
SELECT array_agg(DISTINCT source_slot_id ORDER BY source_slot_id)
INTO v_source_ids
FROM timetable_slot_history
WHERE id = ANY(p_history_ids);
IF v_source_ids IS NULL OR cardinality(v_source_ids) = 0 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_not_found';
END IF;
FOREACH v_source_id IN ARRAY v_source_ids
LOOP
PERFORM pg_advisory_xact_lock(hashtextextended(v_source_id::text, 50));
END LOOP;
PERFORM 1
FROM timetable_slot_history
WHERE source_slot_id = ANY(v_source_ids)
ORDER BY source_slot_id, valid_from, id
FOR UPDATE;
SELECT *
INTO v_first
FROM timetable_slot_history
WHERE id = ANY(p_history_ids)
ORDER BY id
LIMIT 1;
IF NOT FOUND THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_not_found';
END IF;
SELECT
count(*)::integer,
count(DISTINCT source_slot_id)::integer,
count(DISTINCT academic_term_id)::integer,
count(DISTINCT subject_id)::integer,
count(DISTINCT classroom_id)::integer,
count(DISTINCT day_of_week)::integer,
count(DISTINCT (valid_from, valid_to))::integer,
count(*) FILTER (WHERE valid_to IS NULL)::integer,
count(*) FILTER (WHERE combined_group_id IS NOT NULL)::integer,
bool_and(app_can_schedule_teaching_assignment(teaching_assignment_id))
INTO
v_row_count,
v_distinct_sources,
v_distinct_terms,
v_distinct_subjects,
v_distinct_classrooms,
v_distinct_days,
v_distinct_ranges,
v_open_rows,
v_combined_rows,
v_all_allowed
FROM timetable_slot_history
WHERE id = ANY(p_history_ids);
IF v_row_count <> cardinality(p_history_ids)
OR v_distinct_sources <> v_row_count
OR v_distinct_terms <> 1
OR v_distinct_subjects <> 1
OR v_distinct_classrooms <> 1
OR v_distinct_days <> 1
OR v_distinct_ranges <> 1 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_history_selection';
END IF;
IF NOT COALESCE(v_all_allowed, false) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_forbidden';
END IF;
IF v_combined_rows > 0 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'combined_history_edit_not_supported';
END IF;
IF v_open_rows > 0 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_range_kind_locked';
END IF;
IF v_first.school_id IS NOT NULL AND EXISTS (
SELECT 1 FROM timetable_draft td
WHERE td.school_id = v_first.school_id
AND td.academic_term_id = v_first.academic_term_id
AND td.status = 'published'
) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_school_managed';
END IF;
SELECT count(*)::integer
INTO v_attendance_count
FROM attendance_session s
WHERE s.subject_id = v_first.subject_id
AND s.classroom_id = v_first.classroom_id
AND extract(isodow FROM s.date)::integer = v_first.day_of_week
AND s.date BETWEEN v_first.valid_from AND v_first.valid_to;
IF v_attendance_count > 0 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_has_attendance';
END IF;
SET CONSTRAINTS
timetable_slot_history_source_range_excl,
timetable_slot_history_classroom_range_excl,
timetable_slot_history_teacher_range_excl
DEFERRED;
FOR v_selected IN
SELECT *
FROM timetable_slot_history
WHERE id = ANY(p_history_ids)
ORDER BY source_slot_id
LOOP
SELECT id
INTO v_next_id
FROM timetable_slot_history
WHERE source_slot_id = v_selected.source_slot_id
AND valid_from = v_selected.valid_to + 1
ORDER BY id
LIMIT 1;
DELETE FROM timetable_slot_history WHERE id = v_selected.id;
IF v_next_id IS NOT NULL THEN
UPDATE timetable_slot_history
SET valid_from = v_selected.valid_from
WHERE id = v_next_id;
END IF;
END LOOP;
SET CONSTRAINTS
timetable_slot_history_source_range_excl,
timetable_slot_history_classroom_range_excl,
timetable_slot_history_teacher_range_excl
IMMEDIATE;
INSERT INTO audit_log (
actor_account_id,
action,
target_type,
target_id,
school_id,
metadata
) VALUES (
v_actor,
'discard_timetable_history_range',
'academic_term',
v_first.academic_term_id,
v_first.school_id,
jsonb_build_object(
'historyIds', to_jsonb(p_history_ids),
'sourceSlotIds', to_jsonb(v_source_ids),
'subjectId', v_first.subject_id,
'classroomId', v_first.classroom_id,
'dayOfWeek', v_first.day_of_week,
'range', jsonb_build_object('validFrom', v_first.valid_from, 'validTo', v_first.valid_to)
)
);
RETURN jsonb_build_object(
'ok', true,
'termId', v_first.academic_term_id,
'removed', v_row_count
);
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_discard_timetable_history_range(uuid[]) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_discard_timetable_history_range(uuid[]) TO app_rls;

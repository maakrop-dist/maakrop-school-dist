CREATE OR REPLACE FUNCTION app_preview_timetable_history_change(
p_history_ids uuid[],
p_new_valid_from date,
p_new_valid_to date
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_actor uuid := app_current_account();
v_first timetable_slot_history%ROWTYPE;
v_row_count integer;
v_distinct_sources integer;
v_distinct_assignments integer;
v_distinct_terms integer;
v_distinct_subjects integer;
v_distinct_classrooms integer;
v_distinct_teachers integer;
v_distinct_days integer;
v_distinct_ranges integer;
v_distinct_combined integer;
v_all_allowed boolean;
v_source_ids uuid[];
v_periods integer[];
v_term_start date;
v_term_end date;
v_today date := (clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date;
v_max_date date;
v_previous timetable_slot_history%ROWTYPE;
v_next timetable_slot_history%ROWTYPE;
v_state jsonb;
v_neighbors jsonb;
v_token text;
v_scan_start date;
v_scan_end date;
v_affected_class_dates jsonb := '[]'::jsonb;
v_affected_class_day_count integer := 0;
v_attendance_dates jsonb := '[]'::jsonb;
v_attendance_count integer := 0;
BEGIN
IF v_actor IS NULL THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_actor_required';
END IF;
IF p_history_ids IS NULL OR cardinality(p_history_ids) < 1 OR cardinality(p_history_ids) > 32 THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_history_selection';
END IF;
IF p_new_valid_from IS NULL THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_history_range';
END IF;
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
count(DISTINCT teaching_assignment_id)::integer,
count(DISTINCT academic_term_id)::integer,
count(DISTINCT subject_id)::integer,
count(DISTINCT classroom_id)::integer,
count(DISTINCT teacher_membership_id)::integer,
count(DISTINCT day_of_week)::integer,
count(DISTINCT (valid_from, valid_to))::integer,
count(DISTINCT COALESCE(combined_group_id, '00000000-0000-0000-0000-000000000000'::uuid))::integer,
bool_and(app_can_schedule_teaching_assignment(teaching_assignment_id)),
array_agg(source_slot_id ORDER BY period_no, source_slot_id),
array_agg(period_no ORDER BY period_no, source_slot_id)
INTO
v_row_count,
v_distinct_sources,
v_distinct_assignments,
v_distinct_terms,
v_distinct_subjects,
v_distinct_classrooms,
v_distinct_teachers,
v_distinct_days,
v_distinct_ranges,
v_distinct_combined,
v_all_allowed,
v_source_ids,
v_periods
FROM timetable_slot_history
WHERE id = ANY(p_history_ids);
IF v_row_count <> cardinality(p_history_ids)
OR v_distinct_sources <> v_row_count
OR v_distinct_assignments <> 1
OR v_distinct_terms <> 1
OR v_distinct_subjects <> 1
OR v_distinct_classrooms <> 1
OR v_distinct_teachers <> 1
OR v_distinct_days <> 1
OR v_distinct_ranges <> 1
OR v_distinct_combined <> 1
OR v_periods[v_row_count] - v_periods[1] + 1 <> v_row_count THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_history_selection';
END IF;
IF NOT COALESCE(v_all_allowed, false) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_forbidden';
END IF;
IF v_first.combined_group_id IS NOT NULL THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'combined_history_edit_not_supported';
END IF;
IF (v_first.valid_to IS NULL) <> (p_new_valid_to IS NULL) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_range_kind_locked';
END IF;
IF p_new_valid_to IS NOT NULL AND p_new_valid_to < p_new_valid_from THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_history_range';
END IF;
IF p_new_valid_from = v_first.valid_from
AND p_new_valid_to IS NOT DISTINCT FROM v_first.valid_to THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_no_change';
END IF;
SELECT start_date, end_date
INTO v_term_start, v_term_end
FROM academic_term
WHERE id = v_first.academic_term_id;
IF NOT FOUND THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_term_not_found';
END IF;
v_max_date := CASE
WHEN v_term_start IS NOT NULL AND v_term_start > v_today THEN v_term_start
ELSE v_today
END;
IF (v_term_start IS NOT NULL AND p_new_valid_from < v_term_start)
OR (v_term_end IS NOT NULL AND p_new_valid_from > v_term_end)
OR (p_new_valid_to IS NOT NULL AND v_term_start IS NOT NULL AND p_new_valid_to < v_term_start)
OR (p_new_valid_to IS NOT NULL AND v_term_end IS NOT NULL AND p_new_valid_to > v_term_end) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_outside_term';
END IF;
IF p_new_valid_from > v_max_date
OR (p_new_valid_to IS NOT NULL AND p_new_valid_to > v_max_date) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_future_date';
END IF;
FOR v_first IN
SELECT *
FROM timetable_slot_history
WHERE id = ANY(p_history_ids)
ORDER BY source_slot_id
LOOP
SELECT *
INTO v_previous
FROM timetable_slot_history
WHERE source_slot_id = v_first.source_slot_id
AND valid_from < v_first.valid_from
ORDER BY valid_from DESC, id DESC
LIMIT 1;
IF FOUND AND p_new_valid_from <= v_previous.valid_from THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_previous_range_conflict';
END IF;
SELECT *
INTO v_next
FROM timetable_slot_history
WHERE source_slot_id = v_first.source_slot_id
AND valid_from > v_first.valid_from
ORDER BY valid_from, id
LIMIT 1;
IF v_first.valid_to IS NULL AND FOUND THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_open_range_conflict';
END IF;
IF FOUND THEN
IF p_new_valid_to IS NULL THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_next_range_conflict';
END IF;
IF v_next.valid_to IS NOT NULL AND p_new_valid_to >= v_next.valid_to THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_next_range_conflict';
END IF;
END IF;
END LOOP;
IF EXISTS (
SELECT 1
FROM timetable_slot_history selected
JOIN timetable_slot_history other
ON other.academic_term_id = selected.academic_term_id
AND other.id <> ALL(p_history_ids)
AND other.source_slot_id <> selected.source_slot_id
AND other.day_of_week = selected.day_of_week
AND other.period_no = selected.period_no
AND daterange(
p_new_valid_from,
COALESCE(p_new_valid_to + 1, 'infinity'::date),
'[)'
) && daterange(
other.valid_from,
COALESCE(other.valid_to + 1, 'infinity'::date),
'[)'
)
AND (
other.classroom_id = selected.classroom_id
OR (
other.teacher_membership_id = selected.teacher_membership_id
AND COALESCE(other.combined_group_id, other.source_slot_id)
<> COALESCE(selected.combined_group_id, selected.source_slot_id)
)
)
WHERE selected.id = ANY(p_history_ids)
) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_schedule_conflict';
END IF;
SELECT COALESCE(
jsonb_agg(
jsonb_build_object(
'id', h.id,
'sourceSlotId', h.source_slot_id,
'teachingAssignmentId', h.teaching_assignment_id,
'teacherMembershipId', h.teacher_membership_id,
'subjectId', h.subject_id,
'classroomId', h.classroom_id,
'dayOfWeek', h.day_of_week,
'periodNo', h.period_no,
'combinedGroupId', h.combined_group_id,
'roomId', h.room_id,
'validFrom', h.valid_from,
'validTo', h.valid_to
)
ORDER BY h.source_slot_id, h.valid_from, h.id
),
'[]'::jsonb
)
INTO v_state
FROM timetable_slot_history h
WHERE h.source_slot_id = ANY(v_source_ids);
SELECT COALESCE(
jsonb_agg(
jsonb_build_object(
'id', h.id,
'sourceSlotId', h.source_slot_id,
'periodNo', h.period_no,
'validFrom', h.valid_from,
'validTo', h.valid_to
)
ORDER BY h.source_slot_id, h.valid_from, h.id
),
'[]'::jsonb
)
INTO v_neighbors
FROM timetable_slot_history h
WHERE h.source_slot_id = ANY(v_source_ids)
AND NOT (h.id = ANY(p_history_ids));
v_token := md5(
v_actor::text
|| ':' || p_new_valid_from::text
|| ':' || COALESCE(p_new_valid_to::text, 'open')
|| ':' || v_state::text
);
v_scan_start := LEAST(v_first.valid_from, p_new_valid_from);
v_scan_end := LEAST(
v_max_date,
COALESCE(v_term_end, v_max_date),
GREATEST(
COALESCE(v_first.valid_to, v_max_date),
COALESCE(p_new_valid_to, v_max_date)
)
);
IF v_scan_start <= v_scan_end THEN
WITH affected AS (
SELECT d::date AS date
FROM generate_series(v_scan_start, v_scan_end, interval '1 day') AS d
WHERE extract(isodow FROM d)::integer = v_first.day_of_week
AND (
(d::date BETWEEN v_first.valid_from AND COALESCE(v_first.valid_to, v_max_date))
<>
(d::date BETWEEN p_new_valid_from AND COALESCE(p_new_valid_to, v_max_date))
)
AND NOT EXISTS (
SELECT 1
FROM platform_holiday ph
WHERE ph.date = d::date
AND ph.active = true
)
AND NOT EXISTS (
SELECT 1
FROM no_class_day ncd
WHERE v_first.workspace_id IS NOT NULL
AND ncd.workspace_id = v_first.workspace_id
AND ncd.date = d::date
AND (ncd.classroom_id IS NULL OR ncd.classroom_id = v_first.classroom_id)
)
)
SELECT
count(*)::integer,
COALESCE(jsonb_agg(date ORDER BY date), '[]'::jsonb)
INTO v_affected_class_day_count, v_affected_class_dates
FROM affected;
SELECT
count(*)::integer,
COALESCE(jsonb_agg(DISTINCT s.date ORDER BY s.date), '[]'::jsonb)
INTO v_attendance_count, v_attendance_dates
FROM attendance_session s
WHERE s.subject_id = v_first.subject_id
AND s.classroom_id = v_first.classroom_id
AND extract(isodow FROM s.date)::integer = v_first.day_of_week
AND (
(s.date BETWEEN v_first.valid_from AND COALESCE(v_first.valid_to, v_max_date))
<>
(s.date BETWEEN p_new_valid_from AND COALESCE(p_new_valid_to, v_max_date))
);
END IF;
RETURN jsonb_build_object(
'previewToken', v_token,
'historyIds', to_jsonb(p_history_ids),
'sourceSlotIds', to_jsonb(v_source_ids),
'termId', v_first.academic_term_id,
'teachingAssignmentId', v_first.teaching_assignment_id,
'subjectId', v_first.subject_id,
'classroomId', v_first.classroom_id,
'dayOfWeek', v_first.day_of_week,
'periodNos', to_jsonb(v_periods),
'before', jsonb_build_object(
'validFrom', v_first.valid_from,
'validTo', v_first.valid_to
),
'after', jsonb_build_object(
'validFrom', p_new_valid_from,
'validTo', p_new_valid_to
),
'neighboringRanges', v_neighbors,
'affectedClassDays', jsonb_build_object(
'count', v_affected_class_day_count,
'dates', v_affected_class_dates
),
'attendanceImpact', jsonb_build_object(
'count', v_attendance_count,
'dates', v_attendance_dates
)
);
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_preview_timetable_history_change(uuid[], date, date) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_preview_timetable_history_change(uuid[], date, date) TO app_rls;

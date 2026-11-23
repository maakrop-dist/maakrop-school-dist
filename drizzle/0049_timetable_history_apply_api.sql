CREATE OR REPLACE FUNCTION app_apply_timetable_history_change(
p_history_ids uuid[],
p_new_valid_from date,
p_new_valid_to date,
p_preview_token text,
p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_actor uuid := app_current_account();
v_preview jsonb;
v_source_ids uuid[];
v_source_id uuid;
v_selected timetable_slot_history%ROWTYPE;
v_previous timetable_slot_history%ROWTYPE;
v_next timetable_slot_history%ROWTYPE;
v_merge_left_id uuid;
v_merge_right_id uuid;
v_merge_right_valid_to date;
v_old_valid_from date;
v_old_valid_to date;
v_term_id uuid;
v_school_id uuid;
BEGIN
IF v_actor IS NULL THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_actor_required';
END IF;
IF p_preview_token IS NULL OR btrim(p_preview_token) = '' THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_preview_required';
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
v_preview := app_preview_timetable_history_change(
p_history_ids,
p_new_valid_from,
p_new_valid_to
);
IF v_preview->>'previewToken' <> p_preview_token THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'history_preview_stale';
END IF;
SELECT valid_from, valid_to, academic_term_id, school_id
INTO v_old_valid_from, v_old_valid_to, v_term_id, v_school_id
FROM timetable_slot_history
WHERE id = p_history_ids[1];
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
SELECT *
INTO v_previous
FROM timetable_slot_history
WHERE source_slot_id = v_selected.source_slot_id
AND valid_from < v_selected.valid_from
ORDER BY valid_from DESC, id DESC
LIMIT 1;
IF FOUND THEN
UPDATE timetable_slot_history
SET valid_to = p_new_valid_from - 1
WHERE id = v_previous.id;
END IF;
SELECT *
INTO v_next
FROM timetable_slot_history
WHERE source_slot_id = v_selected.source_slot_id
AND valid_from > v_selected.valid_from
ORDER BY valid_from, id
LIMIT 1;
IF FOUND THEN
UPDATE timetable_slot_history
SET valid_from = p_new_valid_to + 1
WHERE id = v_next.id;
END IF;
END LOOP;
UPDATE timetable_slot_history
SET valid_from = p_new_valid_from,
valid_to = p_new_valid_to
WHERE id = ANY(p_history_ids);
FOREACH v_source_id IN ARRAY v_source_ids
LOOP
LOOP
SELECT left_row.id, right_row.id, right_row.valid_to
INTO v_merge_left_id, v_merge_right_id, v_merge_right_valid_to
FROM timetable_slot_history left_row
JOIN timetable_slot_history right_row
ON right_row.source_slot_id = left_row.source_slot_id
AND left_row.valid_to IS NOT NULL
AND right_row.valid_from = left_row.valid_to + 1
AND right_row.teaching_assignment_id = left_row.teaching_assignment_id
AND right_row.teacher_membership_id = left_row.teacher_membership_id
AND right_row.subject_id = left_row.subject_id
AND right_row.classroom_id = left_row.classroom_id
AND right_row.workspace_id IS NOT DISTINCT FROM left_row.workspace_id
AND right_row.school_id IS NOT DISTINCT FROM left_row.school_id
AND right_row.academic_term_id = left_row.academic_term_id
AND right_row.day_of_week = left_row.day_of_week
AND right_row.period_no = left_row.period_no
AND right_row.combined_group_id IS NOT DISTINCT FROM left_row.combined_group_id
AND right_row.room_id IS NOT DISTINCT FROM left_row.room_id
WHERE left_row.source_slot_id = v_source_id
ORDER BY left_row.valid_from
LIMIT 1;
EXIT WHEN NOT FOUND;
DELETE FROM timetable_slot_history WHERE id = v_merge_right_id;
UPDATE timetable_slot_history
SET valid_to = v_merge_right_valid_to
WHERE id = v_merge_left_id;
END LOOP;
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
'edit_timetable_history_range',
'academic_term',
v_term_id,
v_school_id,
jsonb_build_object(
'historyIds', to_jsonb(p_history_ids),
'sourceSlotIds', to_jsonb(v_source_ids),
'before', jsonb_build_object(
'validFrom', v_old_valid_from,
'validTo', v_old_valid_to
),
'after', jsonb_build_object(
'validFrom', p_new_valid_from,
'validTo', p_new_valid_to
),
'attendanceImpact', v_preview->'attendanceImpact',
'affectedClassDays', v_preview->'affectedClassDays',
'reason', NULLIF(btrim(p_reason), '')
)
);
RETURN jsonb_build_object(
'ok', true,
'termId', v_term_id,
'historyIds', to_jsonb(p_history_ids),
'sourceSlotIds', to_jsonb(v_source_ids),
'before', jsonb_build_object(
'validFrom', v_old_valid_from,
'validTo', v_old_valid_to
),
'after', jsonb_build_object(
'validFrom', p_new_valid_from,
'validTo', p_new_valid_to
)
);
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_apply_timetable_history_change(uuid[], date, date, text, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_apply_timetable_history_change(uuid[], date, date, text, text) TO app_rls;

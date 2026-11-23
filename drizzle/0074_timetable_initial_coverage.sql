CREATE OR REPLACE FUNCTION app_timetable_default_change_effective(p_teaching_assignment_id uuid)
RETURNS date
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT CASE
WHEN term.start_date IS NOT NULL
AND term.start_date > (clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date
THEN term.start_date
ELSE (clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date
END
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
JOIN academic_term term ON term.id = c.academic_term_id
WHERE ta.id = p_teaching_assignment_id
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_timetable_default_change_effective(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_reuse_timetable_slot_source_on_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_intent text := COALESCE(
NULLIF(current_setting('app.timetable_mutation_intent', true), ''),
'initial'
);
v_change_effective date := COALESCE(
NULLIF(current_setting('app.timetable_effective_date', true), '')::date,
app_timetable_default_change_effective(NEW.teaching_assignment_id),
(clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date
);
v_classroom_id uuid;
v_term_id uuid;
v_candidate uuid;
v_candidate_count integer;
BEGIN
IF v_intent <> 'change' THEN
RETURN NEW;
END IF;
SELECT ta.classroom_id, c.academic_term_id
INTO v_classroom_id, v_term_id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
IF NOT FOUND THEN
RETURN NEW;
END IF;
SELECT min(h.source_slot_id::text)::uuid, count(DISTINCT h.source_slot_id)::integer
INTO v_candidate, v_candidate_count
FROM timetable_slot_history h
WHERE h.academic_term_id = v_term_id
AND h.classroom_id = v_classroom_id
AND h.day_of_week = NEW.day_of_week
AND h.period_no = NEW.period_no
AND h.valid_to = v_change_effective - 1
AND NOT EXISTS (
SELECT 1 FROM timetable_slot current
WHERE current.id = h.source_slot_id
);
IF v_candidate_count = 1 THEN
NEW.id := v_candidate;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_reuse_timetable_slot_source_on_change() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS timetable_slot_reuse_source_on_change ON timetable_slot;
--> statement-breakpoint
CREATE TRIGGER timetable_slot_reuse_source_on_change
BEFORE INSERT ON timetable_slot
FOR EACH ROW EXECUTE FUNCTION app_reuse_timetable_slot_source_on_change();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_capture_timetable_slot_history()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_explicit_change date := NULLIF(current_setting('app.timetable_effective_date', true), '')::date;
v_intent_explicit text := NULLIF(current_setting('app.timetable_mutation_intent', true), '');
v_change_effective date;
v_intent text;
v_insert_effective date;
v_teacher_membership_id uuid;
v_subject_id uuid;
v_classroom_id uuid;
v_workspace_id uuid;
v_school_id uuid;
v_academic_term_id uuid;
v_term_start date;
v_previous timetable_slot_history%ROWTYPE;
BEGIN
v_change_effective := COALESCE(
v_explicit_change,
app_timetable_default_change_effective(
CASE WHEN TG_OP = 'DELETE' THEN OLD.teaching_assignment_id ELSE NEW.teaching_assignment_id END
),
(clock_timestamp() AT TIME ZONE 'Asia/Bangkok')::date
);
v_intent := COALESCE(v_intent_explicit, 'initial');
IF TG_OP = 'INSERT' THEN
SELECT
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id,
term.start_date
INTO
v_teacher_membership_id,
v_subject_id,
v_classroom_id,
v_workspace_id,
v_school_id,
v_academic_term_id,
v_term_start
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
JOIN academic_term term ON term.id = c.academic_term_id
WHERE ta.id = NEW.teaching_assignment_id;
IF NOT FOUND THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'timetable_history_scope_not_found';
END IF;
IF v_intent_explicit IS NULL
AND v_school_id IS NOT NULL
AND EXISTS (
SELECT 1 FROM timetable_draft td
WHERE td.school_id = v_school_id
AND td.academic_term_id = v_academic_term_id
AND td.status = 'published'
) THEN
v_intent := 'change';
END IF;
IF v_intent NOT IN ('initial', 'change') THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'invalid_timetable_mutation_intent';
END IF;
v_insert_effective := CASE
WHEN v_intent = 'change' THEN v_change_effective
ELSE COALESCE(v_term_start, '-infinity'::date)
END;
IF v_intent = 'initial' AND EXISTS (
SELECT 1
FROM timetable_slot_history h
WHERE h.academic_term_id = v_academic_term_id
AND h.day_of_week = NEW.day_of_week
AND h.period_no = NEW.period_no
AND daterange(h.valid_from, COALESCE(h.valid_to + 1, 'infinity'::date), '[)')
&& daterange(v_insert_effective, 'infinity'::date, '[)')
AND (
h.classroom_id = v_classroom_id
OR (
h.teacher_membership_id = v_teacher_membership_id
AND (
NEW.combined_group_id IS NULL
OR h.combined_group_id IS DISTINCT FROM NEW.combined_group_id
)
)
)
) THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'timetable_initial_coverage_conflict';
END IF;
IF v_intent = 'change' THEN
SELECT *
INTO v_previous
FROM timetable_slot_history h
WHERE h.source_slot_id = NEW.id
AND h.valid_to = v_change_effective - 1
ORDER BY h.valid_from DESC, h.id DESC
LIMIT 1;
IF FOUND
AND v_previous.teaching_assignment_id = NEW.teaching_assignment_id
AND v_previous.teacher_membership_id = v_teacher_membership_id
AND v_previous.subject_id = v_subject_id
AND v_previous.classroom_id = v_classroom_id
AND v_previous.workspace_id IS NOT DISTINCT FROM v_workspace_id
AND v_previous.school_id IS NOT DISTINCT FROM v_school_id
AND v_previous.academic_term_id = v_academic_term_id
AND v_previous.day_of_week = NEW.day_of_week
AND v_previous.period_no = NEW.period_no
AND v_previous.combined_group_id IS NOT DISTINCT FROM NEW.combined_group_id
AND v_previous.room_id IS NOT DISTINCT FROM NEW.room_id THEN
UPDATE timetable_slot_history SET valid_to = NULL WHERE id = v_previous.id;
RETURN NEW;
END IF;
END IF;
INSERT INTO timetable_slot_history (
source_slot_id, teaching_assignment_id, teacher_membership_id,
subject_id, classroom_id, workspace_id, school_id, academic_term_id,
day_of_week, period_no, combined_group_id, room_id,
valid_from, valid_to, captured_at
) VALUES (
NEW.id, NEW.teaching_assignment_id, v_teacher_membership_id,
v_subject_id, v_classroom_id, v_workspace_id, v_school_id,
v_academic_term_id, NEW.day_of_week, NEW.period_no,
NEW.combined_group_id, NEW.room_id, v_insert_effective, NULL, now()
);
RETURN NEW;
END IF;
IF TG_OP = 'DELETE' THEN
PERFORM set_config('app.timetable_mutation_intent', 'change', true);
END IF;
DELETE FROM timetable_slot_history
WHERE source_slot_id = OLD.id
AND valid_from >= v_change_effective;
UPDATE timetable_slot_history
SET valid_to = v_change_effective - 1
WHERE source_slot_id = OLD.id
AND valid_from < v_change_effective
AND (valid_to IS NULL OR valid_to >= v_change_effective);
IF TG_OP = 'UPDATE' THEN
SELECT
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id,
c.workspace_id,
c.school_id,
c.academic_term_id
INTO
v_teacher_membership_id,
v_subject_id,
v_classroom_id,
v_workspace_id,
v_school_id,
v_academic_term_id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
IF NOT FOUND THEN
RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'timetable_history_scope_not_found';
END IF;
INSERT INTO timetable_slot_history (
source_slot_id, teaching_assignment_id, teacher_membership_id,
subject_id, classroom_id, workspace_id, school_id, academic_term_id,
day_of_week, period_no, combined_group_id, room_id,
valid_from, valid_to, captured_at
) VALUES (
NEW.id, NEW.teaching_assignment_id, v_teacher_membership_id,
v_subject_id, v_classroom_id, v_workspace_id, v_school_id,
v_academic_term_id, NEW.day_of_week, NEW.period_no,
NEW.combined_group_id, NEW.room_id, v_change_effective, NULL, now()
);
RETURN NEW;
END IF;
RETURN OLD;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_capture_timetable_slot_history() FROM PUBLIC;

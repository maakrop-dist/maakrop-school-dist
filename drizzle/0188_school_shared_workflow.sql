ALTER TABLE timetable_draft ADD COLUMN is_working boolean NOT NULL DEFAULT false;
--> statement-breakpoint
UPDATE timetable_draft d SET is_working=true WHERE status='draft' AND
(SELECT count(*) FROM timetable_draft x WHERE x.school_id=d.school_id AND x.academic_term_id=d.academic_term_id AND x.status='draft')=1;
--> statement-breakpoint
CREATE UNIQUE INDEX timetable_draft_one_working_uq ON timetable_draft(school_id,academic_term_id) WHERE is_working;
--> statement-breakpoint
CREATE TABLE timetable_work_view (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id), name text NOT NULL,
focus_kind text NOT NULL, classroom_id uuid REFERENCES classroom(id),
teacher_membership_id uuid REFERENCES teacher_membership(id), created_by uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT timetable_work_view_focus_ck CHECK(
(focus_kind='classroom' AND classroom_id IS NOT NULL AND teacher_membership_id IS NULL) OR
(focus_kind='teacher' AND teacher_membership_id IS NOT NULL AND classroom_id IS NULL))
);
--> statement-breakpoint
CREATE INDEX timetable_work_view_term_idx ON timetable_work_view(school_id,academic_term_id);
--> statement-breakpoint
ALTER TABLE timetable_work_view ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE timetable_work_view FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON timetable_work_view TO app_rls, neon_service;
--> statement-breakpoint
CREATE POLICY timetable_work_view_registrar ON timetable_work_view FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE FUNCTION app_guard_timetable_work_view() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
PERFORM app_lock_scheduling_term(NEW.school_id,NEW.academic_term_id);
IF NOT EXISTS(SELECT 1 FROM academic_term WHERE id=NEW.academic_term_id AND school_id=NEW.school_id)
OR (NEW.classroom_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM classroom WHERE id=NEW.classroom_id AND school_id=NEW.school_id AND academic_term_id=NEW.academic_term_id))
OR (NEW.teacher_membership_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM teacher_membership WHERE id=NEW.teacher_membership_id AND school_id=NEW.school_id AND status='active')) THEN
RAISE EXCEPTION 'work_view_scope_invalid' USING ERRCODE='23514';
END IF;
IF TG_OP='UPDATE' AND (NEW.school_id<>OLD.school_id OR NEW.academic_term_id<>OLD.academic_term_id) THEN
RAISE EXCEPTION 'work_view_scope_immutable' USING ERRCODE='23514';
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_timetable_work_view() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER timetable_work_view_guard BEFORE INSERT OR UPDATE ON timetable_work_view FOR EACH ROW EXECUTE FUNCTION app_guard_timetable_work_view();
--> statement-breakpoint
UPDATE draft_slot s SET room_id=coalesce(r.required_room_id,c.default_room_id)
FROM timetable_draft d, teaching_assignment ta, classroom c, scheduling_requirement r
WHERE s.draft_id=d.id AND d.status='draft' AND s.draft_combined_block_id IS NULL AND s.room_id IS NULL
AND ta.id=s.teaching_assignment_id AND c.id=ta.classroom_id AND r.teaching_assignment_id=ta.id
AND coalesce(r.required_room_id,c.default_room_id) IS NOT NULL;
--> statement-breakpoint
ALTER TABLE draft_combined_block ALTER COLUMN room_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE draft_combined_block ADD COLUMN location_status text GENERATED ALWAYS AS (CASE WHEN room_id IS NULL THEN 'pending' ELSE 'assigned' END) STORED;
--> statement-breakpoint
ALTER TABLE draft_slot ADD COLUMN location_status text GENERATED ALWAYS AS (CASE WHEN room_id IS NULL THEN 'pending' ELSE 'assigned' END) STORED;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_draft_combined_block() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF TG_OP<>'INSERT' THEN
IF EXISTS(SELECT 1 FROM timetable_draft WHERE id=OLD.draft_id AND status<>'draft') THEN
RAISE EXCEPTION 'combined_draft_not_editable' USING ERRCODE='23514';
END IF;
END IF;
IF TG_OP='DELETE' THEN RETURN OLD; END IF;
IF NOT EXISTS(SELECT 1 FROM timetable_draft d WHERE d.id=NEW.draft_id AND d.school_id=NEW.school_id
AND d.academic_term_id=NEW.academic_term_id AND d.status='draft')
OR (NEW.room_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM room WHERE id=NEW.room_id AND school_id=NEW.school_id))
OR (SELECT count(DISTINCT n) FROM unnest(NEW.period_nos) n)<>cardinality(NEW.period_nos)
OR (NEW.source_combined_group_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM combined_group g
WHERE g.id=NEW.source_combined_group_id AND g.school_id=NEW.school_id AND g.academic_term_id=NEW.academic_term_id
AND g.subject_id=(SELECT subject_id FROM combined_lesson_plan WHERE id=NEW.plan_id))) THEN
RAISE EXCEPTION 'combined_instance_scope_invalid' USING ERRCODE='23514';
END IF;
IF TG_OP='UPDATE' THEN
IF NEW.draft_id<>OLD.draft_id OR NEW.plan_id<>OLD.plan_id OR NEW.school_id<>OLD.school_id OR NEW.academic_term_id<>OLD.academic_term_id THEN
RAISE EXCEPTION 'combined_instance_scope_immutable' USING ERRCODE='23514';
END IF;
NEW.revision := OLD.revision+1;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE FUNCTION app_guard_shared_draft_write() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE d timetable_draft%ROWTYPE; target_id uuid;
BEGIN
target_id:=CASE WHEN TG_OP='DELETE' THEN OLD.draft_id ELSE NEW.draft_id END;
SELECT * INTO d FROM timetable_draft WHERE id=target_id;
PERFORM app_lock_scheduling_term(d.school_id,d.academic_term_id);
IF d.status='draft' AND NOT d.is_working AND EXISTS(
SELECT 1 FROM timetable_draft w WHERE w.school_id=d.school_id AND w.academic_term_id=d.academic_term_id AND w.is_working
) THEN RAISE EXCEPTION 'shared_timetable_required' USING ERRCODE='23514'; END IF;
IF TG_OP='DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_shared_draft_write() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER draft_slot_shared_guard BEFORE INSERT OR UPDATE OR DELETE ON draft_slot FOR EACH ROW EXECUTE FUNCTION app_guard_shared_draft_write();
--> statement-breakpoint
ALTER TABLE combined_lesson_plan ADD COLUMN supersedes_plan_id uuid REFERENCES combined_lesson_plan(id);
--> statement-breakpoint
ALTER TABLE combined_lesson_plan ADD COLUMN retired_at timestamptz;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_combined_plan(p_id uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
p combined_lesson_plan%ROWTYPE;
a record;
used_count integer;
expected_count integer;
size integer;
requirement_sum integer;
shared_days integer[] := ARRAY[1,2,3,4,5];
shared_room_id uuid := NULL;
shared_room_type text := NULL;
BEGIN
SELECT * INTO p FROM combined_lesson_plan WHERE id = p_id;
IF NOT FOUND OR p.retired_at IS NOT NULL THEN RETURN; END IF;
IF NOT EXISTS(SELECT 1 FROM academic_term WHERE id=p.academic_term_id AND school_id=p.school_id)
OR NOT EXISTS(SELECT 1 FROM subject WHERE id=p.subject_id AND school_id=p.school_id)
OR NOT EXISTS(SELECT 1 FROM teacher_membership WHERE id=p.teacher_membership_id AND school_id=p.school_id AND status='active') THEN
RAISE EXCEPTION 'combined_scope_invalid' USING ERRCODE='23514';
END IF;
IF (SELECT count(*) FROM combined_lesson_member WHERE plan_id=p.id) < 2 THEN
RAISE EXCEPTION 'combined_members_required' USING ERRCODE='23514';
END IF;
IF EXISTS(
SELECT 1 FROM combined_lesson_member m
JOIN teaching_assignment ta ON ta.id=m.teaching_assignment_id
JOIN classroom c ON c.id=ta.classroom_id
WHERE m.plan_id=p.id AND (
c.school_id IS DISTINCT FROM p.school_id
OR c.academic_term_id<>p.academic_term_id
OR ta.subject_id<>p.subject_id
OR ta.teacher_membership_id<>p.teacher_membership_id
)
) OR EXISTS(
SELECT ta.classroom_id
FROM combined_lesson_member m
JOIN teaching_assignment ta ON ta.id=m.teaching_assignment_id
WHERE m.plan_id=p.id
GROUP BY ta.classroom_id HAVING count(*)>1
) THEN
RAISE EXCEPTION 'combined_member_incompatible' USING ERRCODE='23514';
END IF;
FOR a IN
SELECT m.teaching_assignment_id, r.*
FROM combined_lesson_member m
LEFT JOIN scheduling_requirement r ON r.teaching_assignment_id=m.teaching_assignment_id
WHERE m.plan_id=p.id
ORDER BY m.teaching_assignment_id
LOOP
IF a.id IS NULL
OR a.confirmed_at IS NULL
OR a.school_id<>p.school_id
OR a.academic_term_id<>p.academic_term_id
OR a.periods_per_week NOT BETWEEN 1 AND 40
OR a.max_per_day NOT BETWEEN 1 AND 8 THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
IF a.required_room_id IS NOT NULL AND a.required_room_type IS NOT NULL THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
IF a.required_room_id IS NOT NULL AND NOT EXISTS(
SELECT 1 FROM room rr WHERE rr.id=a.required_room_id AND rr.school_id=p.school_id
) THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
IF a.block_pattern IS NOT NULL THEN
IF jsonb_typeof(a.block_pattern)<>'array' OR jsonb_array_length(a.block_pattern)=0 THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
IF EXISTS(
SELECT 1
FROM jsonb_array_elements(a.block_pattern) value
WHERE jsonb_typeof(value)<>'number'
OR value::text !~ '^[0-9]+$'
OR (value::text)::integer NOT BETWEEN 1 AND 8
OR (value::text)::integer>a.max_per_day
) THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
SELECT coalesce(sum((value::text)::integer),0)
INTO requirement_sum
FROM jsonb_array_elements(a.block_pattern) value;
IF requirement_sum<>a.periods_per_week THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
END IF;
IF a.allowed_days IS NOT NULL THEN
IF cardinality(a.allowed_days)=0
OR array_position(a.allowed_days,NULL) IS NOT NULL
OR NOT (1<=ALL(a.allowed_days) AND 5>=ALL(a.allowed_days))
OR (SELECT count(DISTINCT d) FROM unnest(a.allowed_days) d)<>cardinality(a.allowed_days) THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
SELECT coalesce(array_agg(d ORDER BY d),'{}'::integer[])
INTO shared_days
FROM unnest(shared_days) d
WHERE d=ANY(a.allowed_days);
END IF;
IF a.required_room_type IS NOT NULL THEN
IF shared_room_type IS NULL THEN shared_room_type:=a.required_room_type::text;
ELSIF shared_room_type<>a.required_room_type::text THEN
RAISE EXCEPTION 'combined_location_mismatch' USING ERRCODE='23514';
END IF;
END IF;
SELECT coalesce(sum(n),0)
INTO used_count
FROM combined_lesson_member m
JOIN combined_lesson_plan cp ON cp.id=m.plan_id AND cp.retired_at IS NULL
CROSS JOIN LATERAL unnest(cp.block_pattern) n
WHERE m.teaching_assignment_id=a.teaching_assignment_id;
IF used_count>a.periods_per_week THEN
RAISE EXCEPTION 'combined_target_exceeded' USING ERRCODE='23514';
END IF;
FOR size IN 1..8 LOOP
SELECT count(*)
INTO used_count
FROM combined_lesson_member m
JOIN combined_lesson_plan cp ON cp.id=m.plan_id AND cp.retired_at IS NULL
CROSS JOIN LATERAL unnest(cp.block_pattern) n
WHERE m.teaching_assignment_id=a.teaching_assignment_id AND n=size;
IF a.block_pattern IS NULL THEN
expected_count:=CASE WHEN size=1 THEN a.periods_per_week ELSE 0 END;
ELSE
SELECT count(*)
INTO expected_count
FROM jsonb_array_elements(a.block_pattern) value
WHERE (value::text)::integer=size;
END IF;
IF used_count>expected_count OR (used_count>0 AND size>a.max_per_day) THEN
RAISE EXCEPTION 'combined_pattern_mismatch' USING ERRCODE='23514';
END IF;
END LOOP;
END LOOP;
IF cardinality(shared_days)=0 THEN
RAISE EXCEPTION 'combined_no_shared_day' USING ERRCODE='23514';
END IF;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_combined_input() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE pid uuid;
BEGIN
IF TG_TABLE_NAME='combined_lesson_plan' AND TG_OP='UPDATE' THEN
IF OLD.retired_at IS NOT NULL THEN RAISE EXCEPTION 'combined_version_immutable' USING ERRCODE='23514'; END IF;
IF NEW.retired_at IS NOT NULL AND NEW.id=OLD.id AND NEW.school_id=OLD.school_id
AND NEW.academic_term_id=OLD.academic_term_id AND NEW.subject_id=OLD.subject_id
AND NEW.teacher_membership_id=OLD.teacher_membership_id AND NEW.version=OLD.version
AND NEW.block_pattern=OLD.block_pattern AND NEW.supersedes_plan_id IS NOT DISTINCT FROM OLD.supersedes_plan_id THEN RETURN NEW; END IF;
END IF;
IF TG_OP='UPDATE' THEN
IF NEW.school_id IS DISTINCT FROM OLD.school_id OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id THEN
RAISE EXCEPTION 'combined_scope_immutable' USING ERRCODE='23514';
END IF;
IF TG_TABLE_NAME='combined_lesson_member' THEN
IF NEW.plan_id<>OLD.plan_id THEN RAISE EXCEPTION 'combined_member_plan_immutable' USING ERRCODE='23514'; END IF;
END IF;
END IF;
IF TG_OP<>'INSERT' THEN
IF TG_TABLE_NAME='combined_lesson_plan' THEN pid := OLD.id; ELSE pid := OLD.plan_id; END IF;
IF EXISTS(SELECT 1 FROM draft_combined_block WHERE plan_id=pid) THEN
RAISE EXCEPTION 'combined_instances_require_reconfigure' USING ERRCODE='23514';
END IF;
ELSE
IF TG_TABLE_NAME='combined_lesson_member' THEN
IF EXISTS(SELECT 1 FROM draft_combined_block WHERE plan_id=NEW.plan_id) THEN
RAISE EXCEPTION 'combined_instances_require_reconfigure' USING ERRCODE='23514';
END IF;
END IF;
END IF;
IF TG_OP='DELETE' THEN RETURN OLD; END IF;
IF TG_TABLE_NAME='combined_lesson_plan' AND TG_OP='UPDATE' THEN
NEW.version := OLD.version+1;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE FUNCTION app_shared_draft_events(p_draft uuid)
RETURNS TABLE(block_id uuid, booking_id uuid, classroom_id uuid, teacher_id uuid, subject_id uuid,
day_of_week integer, period_no integer, room_id uuid, start_at time, end_at time)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT s.block_id,coalesce(s.draft_combined_block_id,s.combined_group_id,s.block_id),s.classroom_id,
s.teacher_membership_id,s.subject_id,s.day_of_week,s.period_no,s.room_id,
coalesce(o.start_time,b.start_time,p.start_time),coalesce(o.end_time,b.end_time,p.end_time)
FROM draft_slot s JOIN timetable_draft d ON d.id=s.draft_id JOIN classroom c ON c.id=s.classroom_id
LEFT JOIN bell_period b ON b.bell_template_id=c.bell_template_id AND b.period_no=s.period_no
LEFT JOIN period_definition p ON p.school_id=d.school_id AND p.period_no=s.period_no AND c.bell_template_id IS NULL
LEFT JOIN term_period_override o ON o.academic_term_id=d.academic_term_id AND o.period_no=s.period_no
WHERE s.draft_id=p_draft AND coalesce(b.kind,p.kind)='class'
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_shared_draft_events(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE FUNCTION app_check_shared_draft_resources() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE d timetable_draft%ROWTYPE; touched uuid;
BEGIN
IF TG_OP='DELETE' THEN
SELECT * INTO d FROM timetable_draft WHERE id=OLD.draft_id; touched:=OLD.block_id;
ELSE
SELECT * INTO d FROM timetable_draft WHERE id=NEW.draft_id; touched:=NEW.block_id;
END IF;
IF NOT FOUND OR NOT d.is_working OR d.status<>'draft' THEN
IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s WHERE s.draft_id=d.id AND s.block_id=touched
GROUP BY s.block_id HAVING count(DISTINCT (s.teaching_assignment_id,s.classroom_id,s.teacher_membership_id,s.subject_id,s.day_of_week,s.room_id,s.draft_combined_block_id,s.combined_group_id,s.block_version))<>1) THEN
RAISE EXCEPTION 'scheduler_period_structure_invalid' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s LEFT JOIN teaching_assignment a ON a.id=s.teaching_assignment_id
LEFT JOIN classroom c ON c.id=s.classroom_id LEFT JOIN room r ON r.id=s.room_id
LEFT JOIN teacher_membership t ON t.id=s.teacher_membership_id LEFT JOIN subject sub ON sub.id=s.subject_id
WHERE s.draft_id=d.id AND s.block_id=touched AND
(a.classroom_id IS DISTINCT FROM s.classroom_id OR a.subject_id IS DISTINCT FROM s.subject_id
OR a.teacher_membership_id IS DISTINCT FROM s.teacher_membership_id
OR c.school_id IS DISTINCT FROM d.school_id OR c.academic_term_id IS DISTINCT FROM d.academic_term_id
OR t.school_id IS DISTINCT FROM d.school_id OR t.status IS DISTINCT FROM 'active' OR sub.school_id IS DISTINCT FROM d.school_id
OR (s.room_id IS NOT NULL AND r.school_id IS DISTINCT FROM d.school_id))) THEN
RAISE EXCEPTION 'scheduler_assignment_scope_invalid' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s WHERE s.draft_id=d.id AND s.block_id=touched
AND NOT EXISTS(SELECT 1 FROM app_shared_draft_events(d.id) e WHERE e.block_id=s.block_id AND e.day_of_week=s.day_of_week AND e.period_no=s.period_no AND e.start_at<e.end_at)) THEN
RAISE EXCEPTION 'scheduler_period_structure_invalid' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s WHERE s.draft_id=d.id AND s.block_id=touched
AND s.combined_group_id IS NOT NULL AND s.draft_combined_block_id IS NULL AND NOT EXISTS(
SELECT 1 FROM timetable_slot live WHERE live.combined_group_id=s.combined_group_id
AND live.teaching_assignment_id=s.teaching_assignment_id AND live.day_of_week=s.day_of_week AND live.period_no=s.period_no)) THEN
RAISE EXCEPTION 'scheduler_combined_structure_invalid' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM app_shared_draft_events(d.id) e JOIN teacher_availability a
ON a.school_id=d.school_id AND a.academic_term_id=d.academic_term_id
AND a.teacher_membership_id=e.teacher_id AND a.day_of_week=e.day_of_week
AND a.period_no=e.period_no AND a.kind='unavailable' WHERE e.block_id=touched) THEN
RAISE EXCEPTION 'scheduler_teacher_unavailable' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM app_shared_draft_events(d.id) e JOIN app_shared_draft_events(d.id) x
ON x.booking_id=e.booking_id AND x.period_no=e.period_no AND x.classroom_id<>e.classroom_id
WHERE e.block_id=touched AND (x.day_of_week<>e.day_of_week OR x.start_at<>e.start_at
OR x.end_at<>e.end_at OR x.teacher_id<>e.teacher_id OR x.subject_id<>e.subject_id
OR x.room_id IS DISTINCT FROM e.room_id)) THEN
RAISE EXCEPTION 'scheduler_combined_structure_invalid' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM app_shared_draft_events(d.id) e JOIN app_shared_draft_events(d.id) x
ON x.teacher_id=e.teacher_id AND x.day_of_week=e.day_of_week AND x.booking_id<>e.booking_id
AND x.start_at<e.end_at AND e.start_at<x.end_at WHERE e.block_id=touched) THEN
RAISE EXCEPTION 'scheduler_teacher_conflict' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM app_shared_draft_events(d.id) e JOIN room r ON r.id=e.room_id
CROSS JOIN LATERAL (SELECT e.start_at AS at UNION SELECT x.start_at FROM app_shared_draft_events(d.id) x
WHERE x.room_id=e.room_id AND x.day_of_week=e.day_of_week AND e.start_at<x.start_at AND x.start_at<e.end_at) point
WHERE e.block_id=touched AND r.max_concurrent_groups IS NOT NULL AND
(SELECT count(DISTINCT x.booking_id) FROM app_shared_draft_events(d.id) x
WHERE x.room_id=e.room_id AND x.day_of_week=e.day_of_week AND x.start_at<=point.at AND point.at<x.end_at)>r.max_concurrent_groups) THEN
RAISE EXCEPTION 'scheduler_room_conflict' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s JOIN classroom c ON c.id=s.classroom_id JOIN template_lock l
ON l.school_id=d.school_id AND l.academic_term_id=d.academic_term_id AND l.period_no=s.period_no
AND (l.day_of_week IS NULL OR l.day_of_week=s.day_of_week)
AND (l.classroom_id IS NULL OR l.classroom_id=s.classroom_id)
AND (l.education_level IS NULL OR l.education_level=c.education_level)
AND (l.grade_number IS NULL OR l.grade_number=c.grade_number)
WHERE s.draft_id=d.id AND s.block_id=touched) THEN
RAISE EXCEPTION 'scheduler_requirement_conflict' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s LEFT JOIN scheduling_requirement req ON req.teaching_assignment_id=s.teaching_assignment_id
WHERE s.draft_id=d.id AND s.block_id=touched AND
(req.school_id IS DISTINCT FROM d.school_id OR req.academic_term_id IS DISTINCT FROM d.academic_term_id OR req.confirmed_at IS NULL)) THEN
RAISE EXCEPTION 'scheduler_requirement_conflict' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s JOIN scheduling_requirement req ON req.teaching_assignment_id=s.teaching_assignment_id
WHERE s.draft_id=d.id AND s.block_id=touched AND
((SELECT count(*) FROM draft_slot x WHERE x.draft_id=d.id AND x.teaching_assignment_id=s.teaching_assignment_id)>req.periods_per_week
OR (SELECT count(DISTINCT x.block_id) FROM draft_slot x WHERE x.draft_id=d.id AND x.teaching_assignment_id=s.teaching_assignment_id AND x.day_of_week=s.day_of_week)>req.max_per_day
OR (s.room_id IS NOT NULL AND req.required_room_type IS NOT NULL AND NOT EXISTS(SELECT 1 FROM room r WHERE r.id=s.room_id AND r.room_type=req.required_room_type))
OR (req.allowed_days IS NOT NULL AND NOT s.day_of_week=ANY(req.allowed_days)))) THEN
RAISE EXCEPTION 'scheduler_requirement_conflict' USING ERRCODE='23514';
END IF;
IF EXISTS(SELECT 1 FROM draft_slot s JOIN scheduling_requirement req ON req.teaching_assignment_id=s.teaching_assignment_id
CROSS JOIN LATERAL (SELECT count(*) AS size FROM draft_slot x WHERE x.draft_id=d.id AND x.block_id=touched) shape
WHERE s.draft_id=d.id AND s.block_id=touched AND
(SELECT count(*) FROM (SELECT x.block_id FROM draft_slot x WHERE x.draft_id=d.id AND x.teaching_assignment_id=s.teaching_assignment_id GROUP BY x.block_id HAVING count(*)=shape.size) blocks)
> (SELECT count(*) FROM jsonb_array_elements_text(coalesce(req.block_pattern,to_jsonb(array_fill(1,ARRAY[req.periods_per_week])))) piece WHERE piece.value::integer=shape.size)) THEN
RAISE EXCEPTION 'scheduler_requirement_conflict' USING ERRCODE='23514';
END IF;
IF TG_OP='DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_check_shared_draft_resources() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER draft_slot_shared_resources AFTER INSERT OR UPDATE OR DELETE ON draft_slot
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_check_shared_draft_resources();
--> statement-breakpoint

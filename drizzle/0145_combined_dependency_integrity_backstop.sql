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
IF NOT FOUND THEN RETURN; END IF;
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
IF a.required_room_id IS NOT NULL THEN
IF shared_room_id IS NULL THEN shared_room_id:=a.required_room_id;
ELSIF shared_room_id<>a.required_room_id THEN
RAISE EXCEPTION 'combined_location_mismatch' USING ERRCODE='23514';
END IF;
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
JOIN combined_lesson_plan cp ON cp.id=m.plan_id
CROSS JOIN LATERAL unnest(cp.block_pattern) n
WHERE m.teaching_assignment_id=a.teaching_assignment_id;
IF used_count>a.periods_per_week THEN
RAISE EXCEPTION 'combined_target_exceeded' USING ERRCODE='23514';
END IF;
FOR size IN 1..8 LOOP
SELECT count(*)
INTO used_count
FROM combined_lesson_member m
JOIN combined_lesson_plan cp ON cp.id=m.plan_id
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
REVOKE ALL ON FUNCTION app_assert_combined_plan(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE FUNCTION app_check_combined_dependency_row() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
v_plan_id uuid;
v_old_ta_id uuid;
v_new_ta_id uuid;
v_id uuid;
BEGIN
IF TG_TABLE_NAME='scheduling_requirement' THEN
IF TG_OP<>'INSERT' THEN v_old_ta_id:=OLD.teaching_assignment_id; END IF;
IF TG_OP<>'DELETE' THEN v_new_ta_id:=NEW.teaching_assignment_id; END IF;
IF TG_OP='UPDATE'
AND NEW.teaching_assignment_id IS NOT DISTINCT FROM OLD.teaching_assignment_id
AND NEW.school_id IS NOT DISTINCT FROM OLD.school_id
AND NEW.academic_term_id IS NOT DISTINCT FROM OLD.academic_term_id
AND NEW.periods_per_week IS NOT DISTINCT FROM OLD.periods_per_week
AND NEW.max_per_day IS NOT DISTINCT FROM OLD.max_per_day
AND NEW.block_pattern IS NOT DISTINCT FROM OLD.block_pattern
AND NEW.required_room_id IS NOT DISTINCT FROM OLD.required_room_id
AND NEW.required_room_type IS NOT DISTINCT FROM OLD.required_room_type
AND NEW.allowed_days IS NOT DISTINCT FROM OLD.allowed_days
AND NEW.confirmed_at IS NOT DISTINCT FROM OLD.confirmed_at THEN
RETURN NULL;
END IF;
FOR v_plan_id IN
SELECT DISTINCT m.plan_id
FROM combined_lesson_member m
WHERE m.teaching_assignment_id IN (v_old_ta_id,v_new_ta_id)
ORDER BY m.plan_id
LOOP
PERFORM app_assert_combined_plan(v_plan_id);
END LOOP;
RETURN NULL;
END IF;
IF TG_OP='DELETE' THEN v_id:=OLD.id; ELSE v_id:=NEW.id; END IF;
IF TG_TABLE_NAME='teacher_membership' THEN
IF TG_OP='UPDATE'
AND NEW.school_id IS NOT DISTINCT FROM OLD.school_id
AND NEW.status IS NOT DISTINCT FROM OLD.status THEN RETURN NULL; END IF;
FOR v_plan_id IN
SELECT p.id FROM combined_lesson_plan p WHERE p.teacher_membership_id=v_id ORDER BY p.id
LOOP PERFORM app_assert_combined_plan(v_plan_id); END LOOP;
RETURN NULL;
END IF;
IF TG_TABLE_NAME='subject' THEN
IF TG_OP='UPDATE' AND NEW.school_id IS NOT DISTINCT FROM OLD.school_id THEN RETURN NULL; END IF;
FOR v_plan_id IN
SELECT p.id FROM combined_lesson_plan p WHERE p.subject_id=v_id ORDER BY p.id
LOOP PERFORM app_assert_combined_plan(v_plan_id); END LOOP;
RETURN NULL;
END IF;
IF TG_TABLE_NAME='classroom' THEN
IF TG_OP='UPDATE'
AND NEW.school_id IS NOT DISTINCT FROM OLD.school_id
AND NEW.academic_term_id IS NOT DISTINCT FROM OLD.academic_term_id THEN RETURN NULL; END IF;
FOR v_plan_id IN
SELECT DISTINCT m.plan_id
FROM combined_lesson_member m
JOIN teaching_assignment ta ON ta.id=m.teaching_assignment_id
WHERE ta.classroom_id=v_id
ORDER BY m.plan_id
LOOP PERFORM app_assert_combined_plan(v_plan_id); END LOOP;
RETURN NULL;
END IF;
IF TG_TABLE_NAME='academic_term' THEN
IF TG_OP='UPDATE' AND NEW.school_id IS NOT DISTINCT FROM OLD.school_id THEN RETURN NULL; END IF;
FOR v_plan_id IN
SELECT p.id FROM combined_lesson_plan p WHERE p.academic_term_id=v_id ORDER BY p.id
LOOP PERFORM app_assert_combined_plan(v_plan_id); END LOOP;
RETURN NULL;
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_check_combined_dependency_row() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER scheduling_requirement_combined_valid
AFTER INSERT OR UPDATE OR DELETE ON scheduling_requirement
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_check_combined_dependency_row();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER teacher_membership_combined_valid
AFTER UPDATE OR DELETE ON teacher_membership
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_check_combined_dependency_row();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER subject_combined_valid
AFTER UPDATE OR DELETE ON subject
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_check_combined_dependency_row();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER classroom_combined_valid
AFTER UPDATE OR DELETE ON classroom
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_check_combined_dependency_row();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER academic_term_combined_valid
AFTER UPDATE OR DELETE ON academic_term
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_check_combined_dependency_row();

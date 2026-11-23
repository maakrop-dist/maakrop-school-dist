CREATE FUNCTION app_valid_combined_pattern(p integer[]) RETURNS boolean
LANGUAGE sql IMMUTABLE SET search_path = public, pg_temp AS $$
SELECT coalesce(array_ndims(p) = 1 AND cardinality(p) BETWEEN 1 AND 40
AND array_position(p, NULL) IS NULL AND 1 <= ALL(p) AND 8 >= ALL(p)
AND (SELECT sum(n) FROM unnest(p) n) <= 40, false)
$$;
--> statement-breakpoint
CREATE TABLE combined_lesson_plan (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
subject_id uuid NOT NULL REFERENCES subject(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
version integer NOT NULL DEFAULT 1 CONSTRAINT combined_plan_version_ck CHECK (version >= 1),
block_pattern integer[] NOT NULL CONSTRAINT combined_plan_pattern_ck CHECK (app_valid_combined_pattern(block_pattern)),
created_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT combined_plan_scope_uq UNIQUE(id, school_id, academic_term_id),
CONSTRAINT combined_plan_version_uq UNIQUE(id, version)
);
--> statement-breakpoint
CREATE INDEX combined_plan_term_idx ON combined_lesson_plan(school_id, academic_term_id);
--> statement-breakpoint
CREATE TABLE combined_lesson_member (
id uuid PRIMARY KEY DEFAULT uuidv7(), plan_id uuid NOT NULL,
school_id uuid NOT NULL, academic_term_id uuid NOT NULL,
teaching_assignment_id uuid NOT NULL REFERENCES teaching_assignment(id),
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT combined_member_plan_fk FOREIGN KEY(plan_id, school_id, academic_term_id)
REFERENCES combined_lesson_plan(id, school_id, academic_term_id) ON DELETE CASCADE,
CONSTRAINT combined_member_ta_uq UNIQUE(plan_id, teaching_assignment_id)
);
--> statement-breakpoint
CREATE INDEX combined_member_ta_idx ON combined_lesson_member(teaching_assignment_id);
--> statement-breakpoint
CREATE TABLE draft_combined_block (
id uuid PRIMARY KEY DEFAULT uuidv7(),
draft_id uuid NOT NULL REFERENCES timetable_draft(id) ON DELETE CASCADE,
school_id uuid NOT NULL, academic_term_id uuid NOT NULL, plan_id uuid NOT NULL, plan_version integer NOT NULL,
day_of_week integer NOT NULL CONSTRAINT draft_combined_day_ck CHECK(day_of_week BETWEEN 1 AND 5),
period_nos integer[] NOT NULL CONSTRAINT draft_combined_periods_ck CHECK(
cardinality(period_nos) BETWEEN 1 AND 8 AND array_ndims(period_nos) = 1
AND array_position(period_nos, NULL) IS NULL AND 0 < ALL(period_nos)),
room_id uuid NOT NULL REFERENCES room(id),
revision integer NOT NULL DEFAULT 1 CONSTRAINT draft_combined_revision_ck CHECK(revision >= 1),
source_combined_group_id uuid REFERENCES combined_group(id),
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT draft_combined_plan_scope_fk FOREIGN KEY(plan_id, school_id, academic_term_id)
REFERENCES combined_lesson_plan(id, school_id, academic_term_id),
CONSTRAINT draft_combined_plan_version_fk FOREIGN KEY(plan_id, plan_version)
REFERENCES combined_lesson_plan(id, version),
CONSTRAINT draft_combined_block_draft_uq UNIQUE(id, draft_id)
);
--> statement-breakpoint
CREATE INDEX draft_combined_draft_idx ON draft_combined_block(draft_id);
--> statement-breakpoint
ALTER TABLE draft_slot ADD COLUMN draft_combined_block_id uuid;
--> statement-breakpoint
ALTER TABLE draft_slot ADD CONSTRAINT draft_slot_combined_instance_fk
FOREIGN KEY(draft_combined_block_id, draft_id) REFERENCES draft_combined_block(id, draft_id);
--> statement-breakpoint
CREATE INDEX draft_slot_combined_instance_idx ON draft_slot(draft_combined_block_id);
--> statement-breakpoint
ALTER TABLE combined_lesson_plan ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE combined_lesson_plan FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE combined_lesson_member ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE combined_lesson_member FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE draft_combined_block ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE draft_combined_block FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON combined_lesson_plan, combined_lesson_member, draft_combined_block TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON combined_lesson_plan, combined_lesson_member, draft_combined_block TO neon_service;
--> statement-breakpoint
CREATE POLICY combined_lesson_plan_registrar ON combined_lesson_plan FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY combined_lesson_member_registrar ON combined_lesson_member FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY draft_combined_block_registrar ON draft_combined_block FOR ALL TO app_rls
USING(app_can_manage_school(school_id)) WITH CHECK(app_can_manage_school(school_id));
--> statement-breakpoint
CREATE FUNCTION app_assert_combined_plan(p_id uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE p combined_lesson_plan%ROWTYPE; a record; used_count integer; expected_count integer; size integer;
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
SELECT 1 FROM combined_lesson_member m JOIN teaching_assignment ta ON ta.id=m.teaching_assignment_id
JOIN classroom c ON c.id=ta.classroom_id
WHERE m.plan_id=p.id AND (c.school_id IS DISTINCT FROM p.school_id OR c.academic_term_id<>p.academic_term_id
OR ta.subject_id<>p.subject_id OR ta.teacher_membership_id<>p.teacher_membership_id)
) OR EXISTS(
SELECT ta.classroom_id FROM combined_lesson_member m JOIN teaching_assignment ta ON ta.id=m.teaching_assignment_id
WHERE m.plan_id=p.id GROUP BY ta.classroom_id HAVING count(*)>1
) THEN RAISE EXCEPTION 'combined_member_incompatible' USING ERRCODE='23514'; END IF;
FOR a IN SELECT m.teaching_assignment_id, r.* FROM combined_lesson_member m
LEFT JOIN scheduling_requirement r ON r.teaching_assignment_id=m.teaching_assignment_id
WHERE m.plan_id=p.id
LOOP
IF a.id IS NULL OR a.confirmed_at IS NULL OR a.school_id<>p.school_id OR a.academic_term_id<>p.academic_term_id THEN
RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514';
END IF;
SELECT sum(n) INTO used_count FROM combined_lesson_member m
JOIN combined_lesson_plan cp ON cp.id=m.plan_id CROSS JOIN LATERAL unnest(cp.block_pattern) n
WHERE m.teaching_assignment_id=a.teaching_assignment_id;
IF used_count>a.periods_per_week THEN RAISE EXCEPTION 'combined_target_exceeded' USING ERRCODE='23514'; END IF;
FOR size IN 1..8 LOOP
SELECT count(*) INTO used_count FROM combined_lesson_member m JOIN combined_lesson_plan cp ON cp.id=m.plan_id
CROSS JOIN LATERAL unnest(cp.block_pattern) n WHERE m.teaching_assignment_id=a.teaching_assignment_id AND n=size;
IF a.block_pattern IS NULL THEN expected_count := CASE WHEN size=1 THEN a.periods_per_week ELSE 0 END;
ELSE
IF jsonb_typeof(a.block_pattern)<>'array' THEN RAISE EXCEPTION 'combined_requirement_invalid' USING ERRCODE='23514'; END IF;
SELECT count(*) INTO expected_count FROM jsonb_array_elements(a.block_pattern) n WHERE n=to_jsonb(size);
END IF;
IF used_count>expected_count OR (used_count>0 AND size>a.max_per_day) THEN
RAISE EXCEPTION 'combined_pattern_mismatch' USING ERRCODE='23514';
END IF;
END LOOP;
END LOOP;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_combined_plan(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE FUNCTION app_check_combined_plan_row() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF TG_TABLE_NAME='combined_lesson_plan' THEN
IF TG_OP<>'DELETE' THEN PERFORM app_assert_combined_plan(NEW.id); END IF;
ELSE
IF TG_OP<>'INSERT' THEN PERFORM app_assert_combined_plan(OLD.plan_id); END IF;
IF TG_OP<>'DELETE' THEN PERFORM app_assert_combined_plan(NEW.plan_id); END IF;
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_check_combined_plan_row() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER combined_plan_valid AFTER INSERT OR UPDATE ON combined_lesson_plan
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_check_combined_plan_row();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER combined_member_valid AFTER INSERT OR UPDATE OR DELETE ON combined_lesson_member
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_check_combined_plan_row();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_combined_input() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE pid uuid;
BEGIN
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
REVOKE ALL ON FUNCTION app_guard_combined_input() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER combined_plan_guard BEFORE INSERT OR UPDATE OR DELETE ON combined_lesson_plan
FOR EACH ROW EXECUTE FUNCTION app_guard_combined_input();
--> statement-breakpoint
CREATE TRIGGER combined_member_guard BEFORE INSERT OR UPDATE OR DELETE ON combined_lesson_member
FOR EACH ROW EXECUTE FUNCTION app_guard_combined_input();
--> statement-breakpoint
CREATE FUNCTION app_guard_draft_combined_block() RETURNS trigger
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
OR NOT EXISTS(SELECT 1 FROM room WHERE id=NEW.room_id AND school_id=NEW.school_id)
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
REVOKE ALL ON FUNCTION app_guard_draft_combined_block() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER draft_combined_guard BEFORE INSERT OR UPDATE OR DELETE ON draft_combined_block
FOR EACH ROW EXECUTE FUNCTION app_guard_draft_combined_block();
--> statement-breakpoint
CREATE FUNCTION app_guard_combined_slot() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE b draft_combined_block%ROWTYPE; p combined_lesson_plan%ROWTYPE;
BEGIN
IF NEW.draft_combined_block_id IS NULL THEN RETURN NEW; END IF;
SELECT * INTO b FROM draft_combined_block WHERE id=NEW.draft_combined_block_id AND draft_id=NEW.draft_id;
IF NOT FOUND THEN RAISE EXCEPTION 'combined_instance_missing' USING ERRCODE='23514'; END IF;
SELECT * INTO p FROM combined_lesson_plan WHERE id=b.plan_id;
IF NEW.day_of_week<>b.day_of_week OR NOT NEW.period_no=ANY(b.period_nos)
OR NEW.room_id IS DISTINCT FROM b.room_id OR NEW.subject_id<>p.subject_id
OR NEW.teacher_membership_id<>p.teacher_membership_id
OR NOT EXISTS(SELECT 1 FROM combined_lesson_member m JOIN teaching_assignment ta ON ta.id=m.teaching_assignment_id
WHERE m.plan_id=p.id AND ta.id=NEW.teaching_assignment_id AND ta.classroom_id=NEW.classroom_id
AND ta.subject_id=p.subject_id AND ta.teacher_membership_id=p.teacher_membership_id) THEN
RAISE EXCEPTION 'combined_slot_incompatible' USING ERRCODE='23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_combined_slot() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER z_draft_slot_combined_guard BEFORE INSERT OR UPDATE ON draft_slot
FOR EACH ROW EXECUTE FUNCTION app_guard_combined_slot();
--> statement-breakpoint
CREATE FUNCTION app_assert_draft_combined_block(p_id uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE b draft_combined_block%ROWTYPE; p combined_lesson_plan%ROWTYPE; expected integer; actual integer;
BEGIN
SELECT * INTO b FROM draft_combined_block WHERE id=p_id;
IF NOT FOUND THEN RETURN; END IF;
SELECT * INTO p FROM combined_lesson_plan WHERE id=b.plan_id;
SELECT count(*) * cardinality(b.period_nos) INTO expected FROM combined_lesson_member WHERE plan_id=p.id;
SELECT count(*) INTO actual FROM draft_slot WHERE draft_combined_block_id=b.id;
IF actual<>expected OR EXISTS(
SELECT 1 FROM combined_lesson_member m CROSS JOIN LATERAL unnest(b.period_nos) n
WHERE m.plan_id=p.id AND NOT EXISTS(SELECT 1 FROM draft_slot s
WHERE s.draft_combined_block_id=b.id AND s.teaching_assignment_id=m.teaching_assignment_id AND s.period_no=n)
) OR EXISTS(SELECT 1 FROM draft_slot s WHERE s.draft_combined_block_id=b.id AND
(s.day_of_week<>b.day_of_week OR s.room_id IS DISTINCT FROM b.room_id OR NOT s.period_no=ANY(b.period_nos)
OR s.subject_id<>p.subject_id OR s.teacher_membership_id<>p.teacher_membership_id)) THEN
RAISE EXCEPTION 'combined_instance_incomplete' USING ERRCODE='23514';
END IF;
SELECT count(*) INTO expected FROM unnest(p.block_pattern) n WHERE n=cardinality(b.period_nos);
SELECT count(*) INTO actual FROM draft_combined_block WHERE draft_id=b.draft_id AND plan_id=b.plan_id
AND cardinality(period_nos)=cardinality(b.period_nos);
IF actual>expected THEN RAISE EXCEPTION 'combined_occurrence_target_exceeded' USING ERRCODE='23514'; END IF;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_draft_combined_block(uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE FUNCTION app_check_draft_combined_row() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF TG_TABLE_NAME='draft_combined_block' THEN
IF TG_OP<>'DELETE' THEN PERFORM app_assert_draft_combined_block(NEW.id); END IF;
ELSE
IF TG_OP<>'INSERT' AND OLD.draft_combined_block_id IS NOT NULL THEN
PERFORM app_assert_draft_combined_block(OLD.draft_combined_block_id);
END IF;
IF TG_OP<>'DELETE' AND NEW.draft_combined_block_id IS NOT NULL THEN
PERFORM app_assert_draft_combined_block(NEW.draft_combined_block_id);
END IF;
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_check_draft_combined_row() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER draft_combined_complete AFTER INSERT OR UPDATE ON draft_combined_block
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_check_draft_combined_row();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER draft_slot_combined_complete AFTER INSERT OR UPDATE OR DELETE ON draft_slot
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_check_draft_combined_row();
--> statement-breakpoint
CREATE TRIGGER a_combined_lesson_plan_lock BEFORE INSERT OR UPDATE OR DELETE ON combined_lesson_plan
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER combined_lesson_plan_revision_insert AFTER INSERT ON combined_lesson_plan
REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER combined_lesson_plan_revision_update AFTER UPDATE ON combined_lesson_plan
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER combined_lesson_plan_revision_delete AFTER DELETE ON combined_lesson_plan
REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER a_combined_lesson_member_lock BEFORE INSERT OR UPDATE OR DELETE ON combined_lesson_member
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER combined_lesson_member_revision_insert AFTER INSERT ON combined_lesson_member
REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_insert();
--> statement-breakpoint
CREATE TRIGGER combined_lesson_member_revision_update AFTER UPDATE ON combined_lesson_member
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_update();
--> statement-breakpoint
CREATE TRIGGER combined_lesson_member_revision_delete AFTER DELETE ON combined_lesson_member
REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_term_revision_scoped_delete();
--> statement-breakpoint
CREATE TRIGGER a_draft_combined_block_lock BEFORE INSERT OR UPDATE OR DELETE ON draft_combined_block
FOR EACH ROW EXECUTE FUNCTION app_lock_scoped_scheduling_row();
--> statement-breakpoint
CREATE TRIGGER draft_combined_block_revision_insert AFTER INSERT ON draft_combined_block
REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_draft_revision_insert();
--> statement-breakpoint
CREATE TRIGGER draft_combined_block_revision_update AFTER UPDATE ON draft_combined_block
REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_draft_revision_update();
--> statement-breakpoint
CREATE TRIGGER draft_combined_block_revision_delete AFTER DELETE ON draft_combined_block
REFERENCING OLD TABLE AS old_rows FOR EACH STATEMENT EXECUTE FUNCTION app_bump_draft_revision_delete();

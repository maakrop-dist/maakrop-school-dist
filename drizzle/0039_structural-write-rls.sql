CREATE OR REPLACE FUNCTION app_can_manage_workspace(p_workspace_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_workspace_id IS NOT NULL AND EXISTS (
SELECT 1
FROM workspace w
WHERE w.id = p_workspace_id
AND w.owner_account_id = app_current_account()
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_workspace(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_workspace(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_school(p_school_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_school_id IS NOT NULL AND EXISTS (
SELECT 1
FROM registrar_membership rm
WHERE rm.school_id = p_school_id
AND rm.account_id = app_current_account()
AND rm.status = 'active'
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_school(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_school(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_owner_scope(
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql IMMUTABLE
AS $$
SELECT num_nonnulls(p_workspace_id, p_school_id) = 1
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_owner_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_owner_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_owner_scope(
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_owner_scope(p_workspace_id, p_school_id)
AND (
app_can_manage_workspace(p_workspace_id)
OR app_can_manage_school(p_school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_owner_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_owner_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_classroom_term_scope(
p_academic_term_id uuid,
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_owner_scope(p_workspace_id, p_school_id)
AND EXISTS (
SELECT 1
FROM academic_term t
WHERE t.id = p_academic_term_id
AND t.workspace_id IS NOT DISTINCT FROM p_workspace_id
AND t.school_id IS NOT DISTINCT FROM p_school_id
AND app_valid_owner_scope(t.workspace_id, t.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_classroom_term_scope(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_classroom_term_scope(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_classroom(
p_academic_term_id uuid,
p_workspace_id uuid,
p_school_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_classroom_term_scope(
p_academic_term_id,
p_workspace_id,
p_school_id
)
AND app_can_manage_owner_scope(p_workspace_id, p_school_id)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_classroom(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_classroom(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_teaching_assignment_scope(
p_teacher_membership_id uuid,
p_subject_id uuid,
p_classroom_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_assessment_scope(
p_teacher_membership_id,
p_subject_id,
p_classroom_id
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_teaching_assignment_scope(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_teaching_assignment_scope(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_teaching_assignment(
p_teacher_membership_id uuid,
p_subject_id uuid,
p_classroom_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_teaching_assignment_scope(
p_teacher_membership_id,
p_subject_id,
p_classroom_id
)
AND EXISTS (
SELECT 1
FROM classroom c
WHERE c.id = p_classroom_id
AND (
app_can_manage_workspace(c.workspace_id)
OR app_can_manage_school(c.school_id)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_teaching_assignment(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_teaching_assignment(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_self_assign_teaching_assignment(
p_teacher_membership_id uuid,
p_subject_id uuid,
p_classroom_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_teaching_assignment_scope(
p_teacher_membership_id,
p_subject_id,
p_classroom_id
)
AND EXISTS (
SELECT 1
FROM teacher_membership tm
JOIN classroom c ON c.id = p_classroom_id
JOIN school sc ON sc.id = c.school_id
WHERE tm.id = p_teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.school_id = c.school_id
AND sc.allow_teacher_self_assign
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_self_assign_teaching_assignment(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_self_assign_teaching_assignment(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_self_delete_teaching_assignment(
p_teaching_assignment_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
JOIN classroom c ON c.id = ta.classroom_id
JOIN school sc ON sc.id = c.school_id
JOIN scheduling_requirement sr
ON sr.teaching_assignment_id = ta.id
AND sr.source = 'teacher'
WHERE ta.id = p_teaching_assignment_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.school_id = c.school_id
AND sc.allow_teacher_self_assign
AND app_valid_teaching_assignment_scope(
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id
)
AND NOT EXISTS (
SELECT 1
FROM timetable_slot ts
WHERE ts.teaching_assignment_id = ta.id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_self_delete_teaching_assignment(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_self_delete_teaching_assignment(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_schedule_teaching_assignment(
p_teaching_assignment_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = p_teaching_assignment_id
AND app_valid_teaching_assignment_scope(
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id
)
AND (
app_can_manage_workspace(c.workspace_id)
OR app_can_manage_school(c.school_id)
OR (
tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.school_id = c.school_id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_schedule_teaching_assignment(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_schedule_teaching_assignment(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_timetable_slot_scope(
p_teaching_assignment_id uuid,
p_room_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
LEFT JOIN room r ON r.id = p_room_id
WHERE ta.id = p_teaching_assignment_id
AND app_valid_teaching_assignment_scope(
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id
)
AND (
p_room_id IS NULL
OR (
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND r.school_id = c.school_id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_timetable_slot_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_timetable_slot_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_term(p_academic_term_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM academic_term t
WHERE t.id = p_academic_term_id
AND app_can_manage_owner_scope(t.workspace_id, t.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_term(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_term(uuid) TO app_rls;
--> statement-breakpoint
DO $$
BEGIN
IF EXISTS (
SELECT 1 FROM academic_term t
WHERE NOT app_valid_owner_scope(t.workspace_id, t.school_id)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: academic_term has invalid owner scope';
END IF;
IF EXISTS (
SELECT 1 FROM classroom c
WHERE NOT app_valid_classroom_term_scope(
c.academic_term_id,
c.workspace_id,
c.school_id
)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: classroom has term/scope mismatch';
END IF;
IF EXISTS (
SELECT 1 FROM subject s
WHERE NOT app_valid_owner_scope(s.workspace_id, s.school_id)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: subject has invalid owner scope';
END IF;
IF EXISTS (
SELECT 1 FROM teaching_assignment ta
WHERE NOT app_valid_teaching_assignment_scope(
ta.teacher_membership_id,
ta.subject_id,
ta.classroom_id
)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: teaching_assignment has mixed scope';
END IF;
IF EXISTS (
SELECT 1 FROM timetable_slot ts
WHERE NOT app_valid_timetable_slot_scope(
ts.teaching_assignment_id,
ts.room_id
)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: timetable_slot has mixed scope';
END IF;
IF EXISTS (
SELECT 1 FROM period_definition p
WHERE NOT app_valid_owner_scope(p.workspace_id, p.school_id)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: period_definition has invalid owner scope';
END IF;
IF EXISTS (
SELECT 1 FROM term_period_override o
WHERE NOT EXISTS (
SELECT 1
FROM academic_term t
WHERE t.id = o.academic_term_id
AND app_valid_owner_scope(t.workspace_id, t.school_id)
)
) THEN
RAISE EXCEPTION 'Part 48.2b preflight: term_period_override has invalid term scope';
END IF;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_exact_owner_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_owner_scope(NEW.workspace_id, NEW.school_id) THEN
RAISE EXCEPTION '% owner scope mismatch', TG_TABLE_NAME USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_exact_owner_scope() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS academic_term_owner_scope_ck ON academic_term;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER academic_term_owner_scope_ck
AFTER INSERT OR UPDATE ON academic_term
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_exact_owner_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS subject_owner_scope_ck ON subject;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER subject_owner_scope_ck
AFTER INSERT OR UPDATE ON subject
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_exact_owner_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS period_definition_owner_scope_ck ON period_definition;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER period_definition_owner_scope_ck
AFTER INSERT OR UPDATE ON period_definition
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_exact_owner_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_classroom_term_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_classroom_term_scope(
NEW.academic_term_id,
NEW.workspace_id,
NEW.school_id
) THEN
RAISE EXCEPTION 'classroom term/scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_classroom_term_scope() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS classroom_term_scope_ck ON classroom;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER classroom_term_scope_ck
AFTER INSERT OR UPDATE ON classroom
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_classroom_term_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_teaching_assignment_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_teaching_assignment_scope(
NEW.teacher_membership_id,
NEW.subject_id,
NEW.classroom_id
) THEN
RAISE EXCEPTION 'teaching assignment scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_teaching_assignment_scope() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS teaching_assignment_scope_ck ON teaching_assignment;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER teaching_assignment_scope_ck
AFTER INSERT OR UPDATE ON teaching_assignment
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_teaching_assignment_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_timetable_slot_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_timetable_slot_scope(
NEW.teaching_assignment_id,
NEW.room_id
) THEN
RAISE EXCEPTION 'timetable slot scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_timetable_slot_scope() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS timetable_slot_scope_ck ON timetable_slot;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER timetable_slot_scope_ck
AFTER INSERT OR UPDATE ON timetable_slot
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_timetable_slot_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_term_override_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT EXISTS (
SELECT 1
FROM academic_term t
WHERE t.id = NEW.academic_term_id
AND app_valid_owner_scope(t.workspace_id, t.school_id)
) THEN
RAISE EXCEPTION 'term period override scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_term_override_scope() FROM PUBLIC;
--> statement-breakpoint
DROP TRIGGER IF EXISTS term_period_override_scope_ck ON term_period_override;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER term_period_override_scope_ck
AFTER INSERT OR UPDATE ON term_period_override
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_term_override_scope();
--> statement-breakpoint
ALTER DEFAULT PRIVILEGES IN SCHEMA public
REVOKE INSERT, UPDATE, DELETE ON TABLES FROM app_rls;
--> statement-breakpoint
ALTER DEFAULT PRIVILEGES IN SCHEMA public
GRANT SELECT ON TABLES TO app_rls;
--> statement-breakpoint
REVOKE ALL ON academic_term, classroom, subject, teaching_assignment,
timetable_slot, period_definition, term_period_override FROM app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON academic_term, classroom, subject,
teaching_assignment, timetable_slot, period_definition,
term_period_override TO app_rls;
--> statement-breakpoint
ALTER TABLE academic_term ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE academic_term FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS academic_term_app_read ON academic_term;
DROP POLICY IF EXISTS academic_term_app_insert ON academic_term;
DROP POLICY IF EXISTS academic_term_app_update ON academic_term;
DROP POLICY IF EXISTS academic_term_app_delete ON academic_term;
--> statement-breakpoint
CREATE POLICY academic_term_app_read ON academic_term
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY academic_term_app_insert ON academic_term
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY academic_term_app_update ON academic_term
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY academic_term_app_delete ON academic_term
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE classroom ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE classroom FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS classroom_app_read ON classroom;
DROP POLICY IF EXISTS classroom_app_insert ON classroom;
DROP POLICY IF EXISTS classroom_app_update ON classroom;
DROP POLICY IF EXISTS classroom_app_delete ON classroom;
--> statement-breakpoint
CREATE POLICY classroom_app_read ON classroom
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY classroom_app_insert ON classroom
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_classroom(academic_term_id, workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY classroom_app_update ON classroom
FOR UPDATE TO app_rls
USING (app_can_manage_classroom(academic_term_id, workspace_id, school_id))
WITH CHECK (app_can_manage_classroom(academic_term_id, workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY classroom_app_delete ON classroom
FOR DELETE TO app_rls
USING (app_can_manage_classroom(academic_term_id, workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE subject ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE subject FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS subject_app_read ON subject;
DROP POLICY IF EXISTS subject_app_insert ON subject;
DROP POLICY IF EXISTS subject_app_update ON subject;
DROP POLICY IF EXISTS subject_app_delete ON subject;
--> statement-breakpoint
CREATE POLICY subject_app_read ON subject
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY subject_app_insert ON subject
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY subject_app_update ON subject
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY subject_app_delete ON subject
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE teaching_assignment ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teaching_assignment FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS teaching_assignment_app_read ON teaching_assignment;
DROP POLICY IF EXISTS teaching_assignment_manage_insert ON teaching_assignment;
DROP POLICY IF EXISTS teaching_assignment_manage_update ON teaching_assignment;
DROP POLICY IF EXISTS teaching_assignment_manage_delete ON teaching_assignment;
DROP POLICY IF EXISTS teaching_assignment_self_insert ON teaching_assignment;
DROP POLICY IF EXISTS teaching_assignment_self_delete ON teaching_assignment;
--> statement-breakpoint
CREATE POLICY teaching_assignment_app_read ON teaching_assignment
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY teaching_assignment_manage_insert ON teaching_assignment
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_teaching_assignment(
teacher_membership_id,
subject_id,
classroom_id
));
--> statement-breakpoint
CREATE POLICY teaching_assignment_self_insert ON teaching_assignment
FOR INSERT TO app_rls
WITH CHECK (app_can_self_assign_teaching_assignment(
teacher_membership_id,
subject_id,
classroom_id
));
--> statement-breakpoint
CREATE POLICY teaching_assignment_manage_update ON teaching_assignment
FOR UPDATE TO app_rls
USING (app_can_manage_teaching_assignment(
teacher_membership_id,
subject_id,
classroom_id
))
WITH CHECK (app_can_manage_teaching_assignment(
teacher_membership_id,
subject_id,
classroom_id
));
--> statement-breakpoint
CREATE POLICY teaching_assignment_manage_delete ON teaching_assignment
FOR DELETE TO app_rls
USING (app_can_manage_teaching_assignment(
teacher_membership_id,
subject_id,
classroom_id
));
--> statement-breakpoint
CREATE POLICY teaching_assignment_self_delete ON teaching_assignment
FOR DELETE TO app_rls
USING (app_can_self_delete_teaching_assignment(id));
--> statement-breakpoint
ALTER TABLE timetable_slot ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE timetable_slot FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_slot_app_read ON timetable_slot;
DROP POLICY IF EXISTS timetable_slot_app_insert ON timetable_slot;
DROP POLICY IF EXISTS timetable_slot_app_update ON timetable_slot;
DROP POLICY IF EXISTS timetable_slot_app_delete ON timetable_slot;
--> statement-breakpoint
CREATE POLICY timetable_slot_app_read ON timetable_slot
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY timetable_slot_app_insert ON timetable_slot
FOR INSERT TO app_rls
WITH CHECK (
app_can_schedule_teaching_assignment(teaching_assignment_id)
AND app_valid_timetable_slot_scope(teaching_assignment_id, room_id)
);
--> statement-breakpoint
CREATE POLICY timetable_slot_app_update ON timetable_slot
FOR UPDATE TO app_rls
USING (app_can_schedule_teaching_assignment(teaching_assignment_id))
WITH CHECK (
app_can_schedule_teaching_assignment(teaching_assignment_id)
AND app_valid_timetable_slot_scope(teaching_assignment_id, room_id)
);
--> statement-breakpoint
CREATE POLICY timetable_slot_app_delete ON timetable_slot
FOR DELETE TO app_rls
USING (app_can_schedule_teaching_assignment(teaching_assignment_id));
--> statement-breakpoint
ALTER TABLE period_definition ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE period_definition FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS period_definition_app_read ON period_definition;
DROP POLICY IF EXISTS period_definition_app_insert ON period_definition;
DROP POLICY IF EXISTS period_definition_app_update ON period_definition;
DROP POLICY IF EXISTS period_definition_app_delete ON period_definition;
--> statement-breakpoint
CREATE POLICY period_definition_app_read ON period_definition
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY period_definition_app_insert ON period_definition
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY period_definition_app_update ON period_definition
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY period_definition_app_delete ON period_definition
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE term_period_override ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE term_period_override FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS term_period_override_app_read ON term_period_override;
DROP POLICY IF EXISTS term_period_override_app_insert ON term_period_override;
DROP POLICY IF EXISTS term_period_override_app_update ON term_period_override;
DROP POLICY IF EXISTS term_period_override_app_delete ON term_period_override;
--> statement-breakpoint
CREATE POLICY term_period_override_app_read ON term_period_override
FOR SELECT TO app_rls USING (true);
--> statement-breakpoint
CREATE POLICY term_period_override_app_insert ON term_period_override
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_term(academic_term_id));
--> statement-breakpoint
CREATE POLICY term_period_override_app_update ON term_period_override
FOR UPDATE TO app_rls
USING (app_can_manage_term(academic_term_id))
WITH CHECK (app_can_manage_term(academic_term_id));
--> statement-breakpoint
CREATE POLICY term_period_override_app_delete ON term_period_override
FOR DELETE TO app_rls
USING (app_can_manage_term(academic_term_id));

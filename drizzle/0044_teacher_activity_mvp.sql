DO $$ BEGIN
CREATE TYPE activity_event_status AS ENUM ('draft', 'published', 'closed', 'cancelled');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE activity_target_kind AS ENUM ('include_classroom', 'include_student', 'exclude_student');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE activity_participant_status AS ENUM ('unmarked', 'present', 'leave', 'absent');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE activity_marked_via AS ENUM ('manual', 'bulk');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
CREATE TABLE activity_event (
id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
workspace_id uuid REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
creator_teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
name text NOT NULL,
description text,
location text,
all_day boolean DEFAULT true NOT NULL,
starts_at timestamp with time zone NOT NULL,
ends_at timestamp with time zone,
status activity_event_status DEFAULT 'draft' NOT NULL,
participant_version integer DEFAULT 0 NOT NULL,
published_at timestamp with time zone,
closed_at timestamp with time zone,
cancelled_at timestamp with time zone,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT activity_event_scope_ck CHECK (num_nonnulls(workspace_id, school_id) = 1),
CONSTRAINT activity_event_time_ck CHECK (ends_at IS NULL OR ends_at >= starts_at)
);
--> statement-breakpoint
CREATE INDEX activity_event_scope_term_status_idx
ON activity_event (workspace_id, school_id, academic_term_id, status, starts_at);
--> statement-breakpoint
CREATE INDEX activity_event_creator_status_idx
ON activity_event (creator_teacher_membership_id, status, starts_at);
--> statement-breakpoint
CREATE TABLE activity_target_rule (
id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
event_id uuid NOT NULL REFERENCES activity_event(id) ON DELETE CASCADE,
kind activity_target_kind NOT NULL,
classroom_id uuid REFERENCES classroom(id),
student_id uuid REFERENCES student(id),
created_by_teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT activity_target_rule_shape_ck CHECK (
(kind = 'include_classroom' AND classroom_id IS NOT NULL AND student_id IS NULL)
OR
(kind IN ('include_student', 'exclude_student') AND classroom_id IS NULL AND student_id IS NOT NULL)
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX activity_target_rule_classroom_uq
ON activity_target_rule (event_id, kind, classroom_id)
WHERE classroom_id IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX activity_target_rule_student_uq
ON activity_target_rule (event_id, kind, student_id)
WHERE student_id IS NOT NULL;
--> statement-breakpoint
CREATE INDEX activity_target_rule_event_idx ON activity_target_rule (event_id, kind);
--> statement-breakpoint
CREATE TABLE activity_participant (
id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
event_id uuid NOT NULL REFERENCES activity_event(id) ON DELETE CASCADE,
student_id uuid NOT NULL REFERENCES student(id),
classroom_id uuid NOT NULL REFERENCES classroom(id),
source_rules jsonb DEFAULT '[]'::jsonb NOT NULL,
status activity_participant_status DEFAULT 'unmarked' NOT NULL,
note text,
marked_by_teacher_membership_id uuid REFERENCES teacher_membership(id),
marked_at timestamp with time zone,
marked_via activity_marked_via,
created_at timestamp with time zone DEFAULT now() NOT NULL,
updated_at timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX activity_participant_event_student_uq
ON activity_participant (event_id, student_id);
--> statement-breakpoint
CREATE INDEX activity_participant_event_status_idx
ON activity_participant (event_id, status);
--> statement-breakpoint
CREATE INDEX activity_participant_event_classroom_idx
ON activity_participant (event_id, classroom_id);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_activity_event_scope(
p_workspace_id uuid,
p_school_id uuid,
p_academic_term_id uuid,
p_creator_teacher_membership_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_owner_scope(p_workspace_id, p_school_id)
AND EXISTS (
SELECT 1
FROM academic_term t
JOIN teacher_membership tm ON tm.id = p_creator_teacher_membership_id
WHERE t.id = p_academic_term_id
AND t.workspace_id IS NOT DISTINCT FROM p_workspace_id
AND t.school_id IS NOT DISTINCT FROM p_school_id
AND tm.status = 'active'
AND (
(
p_workspace_id IS NOT NULL
AND tm.workspace_id = p_workspace_id
AND tm.school_id IS NULL
)
OR (
p_school_id IS NOT NULL
AND tm.school_id = p_school_id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_activity_event_scope(uuid, uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_activity_event_scope(uuid, uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_create_activity_event(
p_workspace_id uuid,
p_school_id uuid,
p_academic_term_id uuid,
p_creator_teacher_membership_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_activity_event_scope(
p_workspace_id,
p_school_id,
p_academic_term_id,
p_creator_teacher_membership_id
)
AND EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = p_creator_teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND (
app_can_manage_workspace(p_workspace_id)
OR tm.school_id = p_school_id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_create_activity_event(uuid, uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_create_activity_event(uuid, uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_activity_event(p_event_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_event_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM activity_event ae
JOIN teacher_membership tm ON tm.id = ae.creator_teacher_membership_id
WHERE ae.id = p_event_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND app_valid_activity_event_scope(
ae.workspace_id,
ae.school_id,
ae.academic_term_id,
ae.creator_teacher_membership_id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_activity_event(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_activity_event(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_activity_creator_can_target_classroom(
p_event_id uuid,
p_classroom_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_event_id IS NOT NULL
AND p_classroom_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM activity_event ae
JOIN teacher_membership tm ON tm.id = ae.creator_teacher_membership_id
JOIN classroom c ON c.id = p_classroom_id
WHERE ae.id = p_event_id
AND c.academic_term_id = ae.academic_term_id
AND c.workspace_id IS NOT DISTINCT FROM ae.workspace_id
AND c.school_id IS NOT DISTINCT FROM ae.school_id
AND (
ae.workspace_id IS NOT NULL
OR EXISTS (
SELECT 1
FROM teaching_assignment ta
WHERE ta.classroom_id = c.id
AND ta.teacher_membership_id = tm.id
)
OR EXISTS (
SELECT 1
FROM homeroom_assignment ha
WHERE ha.classroom_id = c.id
AND ha.teacher_membership_id = tm.id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_activity_creator_can_target_classroom(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_activity_creator_can_target_classroom(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_activity_creator_can_target_student(
p_event_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_event_id IS NOT NULL
AND p_student_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM enrollment e
WHERE e.student_id = p_student_id
AND e.status = 'active'
AND app_activity_creator_can_target_classroom(p_event_id, e.classroom_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_activity_creator_can_target_student(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_activity_creator_can_target_student(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_activity_target_rule_scope(
p_event_id uuid,
p_kind activity_target_kind,
p_classroom_id uuid,
p_student_id uuid,
p_created_by_teacher_membership_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM activity_event ae
WHERE ae.id = p_event_id
AND ae.creator_teacher_membership_id = p_created_by_teacher_membership_id
)
AND (
(
p_kind = 'include_classroom'
AND p_classroom_id IS NOT NULL
AND p_student_id IS NULL
AND app_activity_creator_can_target_classroom(p_event_id, p_classroom_id)
)
OR (
p_kind IN ('include_student', 'exclude_student')
AND p_classroom_id IS NULL
AND p_student_id IS NOT NULL
AND app_activity_creator_can_target_student(p_event_id, p_student_id)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_activity_target_rule_scope(uuid, activity_target_kind, uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_activity_target_rule_scope(uuid, activity_target_kind, uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_activity_participant_marking(
p_event_id uuid,
p_marked_by_teacher_membership_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM activity_event ae
WHERE ae.id = p_event_id
AND (
p_marked_by_teacher_membership_id IS NULL
OR p_marked_by_teacher_membership_id = ae.creator_teacher_membership_id
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_activity_participant_marking(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_activity_participant_marking(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_activity_participant_scope(
p_event_id uuid,
p_student_id uuid,
p_classroom_id uuid,
p_marked_by_teacher_membership_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT app_valid_activity_participant_marking(
p_event_id,
p_marked_by_teacher_membership_id
)
AND app_activity_creator_can_target_classroom(p_event_id, p_classroom_id)
AND EXISTS (
SELECT 1
FROM enrollment e
WHERE e.classroom_id = p_classroom_id
AND e.student_id = p_student_id
AND e.status = 'active'
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_activity_participant_scope(uuid, uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_activity_participant_scope(uuid, uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_activity_event_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_activity_event_scope(
NEW.workspace_id,
NEW.school_id,
NEW.academic_term_id,
NEW.creator_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity event scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_activity_event_scope() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER activity_event_scope_integrity_ck
AFTER INSERT OR UPDATE ON activity_event
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_activity_event_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_activity_target_rule_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_activity_target_rule_scope(
NEW.event_id,
NEW.kind,
NEW.classroom_id,
NEW.student_id,
NEW.created_by_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity target rule scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_activity_target_rule_scope() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER activity_target_rule_scope_integrity_ck
AFTER INSERT OR UPDATE ON activity_target_rule
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_activity_target_rule_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_activity_participant_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP = 'INSERT' THEN
IF NOT app_valid_activity_participant_scope(
NEW.event_id,
NEW.student_id,
NEW.classroom_id,
NEW.marked_by_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity participant scope mismatch' USING ERRCODE = '23514';
END IF;
ELSE
IF NEW.event_id IS DISTINCT FROM OLD.event_id
OR NEW.student_id IS DISTINCT FROM OLD.student_id
OR NEW.classroom_id IS DISTINCT FROM OLD.classroom_id THEN
RAISE EXCEPTION 'activity participant snapshot identity is immutable' USING ERRCODE = '23514';
END IF;
IF NOT app_valid_activity_participant_marking(
NEW.event_id,
NEW.marked_by_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity participant marker mismatch' USING ERRCODE = '23514';
END IF;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_activity_participant_scope() FROM PUBLIC;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER activity_participant_scope_integrity_ck
AFTER INSERT OR UPDATE ON activity_participant
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_activity_participant_scope();
--> statement-breakpoint
ALTER TABLE activity_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE activity_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE activity_target_rule ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE activity_target_rule FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE activity_participant ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE activity_participant FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY activity_event_teacher_select ON activity_event
FOR SELECT TO app_rls
USING (app_can_manage_activity_event(id));
--> statement-breakpoint
CREATE POLICY activity_event_teacher_insert ON activity_event
FOR INSERT TO app_rls
WITH CHECK (app_can_create_activity_event(
workspace_id,
school_id,
academic_term_id,
creator_teacher_membership_id
));
--> statement-breakpoint
CREATE POLICY activity_event_teacher_update ON activity_event
FOR UPDATE TO app_rls
USING (app_can_manage_activity_event(id))
WITH CHECK (app_can_create_activity_event(
workspace_id,
school_id,
academic_term_id,
creator_teacher_membership_id
));
--> statement-breakpoint
CREATE POLICY activity_event_teacher_delete ON activity_event
FOR DELETE TO app_rls
USING (app_can_manage_activity_event(id) AND status IN ('draft', 'cancelled'));
--> statement-breakpoint
CREATE POLICY activity_target_rule_teacher_select ON activity_target_rule
FOR SELECT TO app_rls
USING (app_can_manage_activity_event(event_id));
--> statement-breakpoint
CREATE POLICY activity_target_rule_teacher_insert ON activity_target_rule
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'draft')
AND app_valid_activity_target_rule_scope(
event_id,
kind,
classroom_id,
student_id,
created_by_teacher_membership_id
)
);
--> statement-breakpoint
CREATE POLICY activity_target_rule_teacher_update ON activity_target_rule
FOR UPDATE TO app_rls
USING (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'draft')
)
WITH CHECK (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'draft')
AND app_valid_activity_target_rule_scope(
event_id,
kind,
classroom_id,
student_id,
created_by_teacher_membership_id
)
);
--> statement-breakpoint
CREATE POLICY activity_target_rule_teacher_delete ON activity_target_rule
FOR DELETE TO app_rls
USING (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'draft')
);
--> statement-breakpoint
CREATE POLICY activity_participant_teacher_select ON activity_participant
FOR SELECT TO app_rls
USING (app_can_manage_activity_event(event_id));
--> statement-breakpoint
CREATE POLICY activity_participant_teacher_insert ON activity_participant
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'draft')
AND app_valid_activity_participant_scope(
event_id,
student_id,
classroom_id,
marked_by_teacher_membership_id
)
);
--> statement-breakpoint
CREATE POLICY activity_participant_teacher_update ON activity_participant
FOR UPDATE TO app_rls
USING (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'published')
)
WITH CHECK (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'published')
AND app_valid_activity_participant_marking(
event_id,
marked_by_teacher_membership_id
)
);
--> statement-breakpoint
CREATE POLICY activity_participant_teacher_delete ON activity_participant
FOR DELETE TO app_rls
USING (
app_can_manage_activity_event(event_id)
AND EXISTS (SELECT 1 FROM activity_event ae WHERE ae.id = event_id AND ae.status = 'draft')
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON activity_event TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON activity_target_rule TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON activity_participant TO app_rls;

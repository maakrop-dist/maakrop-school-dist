ALTER TABLE learning_unit ALTER COLUMN workspace_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE learning_unit ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES school(id);
--> statement-breakpoint
ALTER TABLE learning_unit ADD COLUMN IF NOT EXISTS teacher_membership_id uuid;
--> statement-breakpoint
ALTER TABLE learning_unit ADD COLUMN IF NOT EXISTS archived_at timestamp with time zone;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'learning_unit_teacher_fk') THEN
ALTER TABLE learning_unit ADD CONSTRAINT learning_unit_teacher_fk
FOREIGN KEY (teacher_membership_id) REFERENCES teacher_membership(id);
END IF;
END
$$;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'learning_unit_member_scope_ck') THEN
ALTER TABLE learning_unit ADD CONSTRAINT learning_unit_member_scope_ck
CHECK (workspace_id IS NULL OR teacher_membership_id IS NULL);
END IF;
END
$$;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'learning_unit_scope_ck') THEN
ALTER TABLE learning_unit ADD CONSTRAINT learning_unit_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
END IF;
END
$$;
--> statement-breakpoint
ALTER TABLE learning_unit DROP CONSTRAINT IF EXISTS learning_unit_subject_no_uq;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS learning_unit_owner_no_uq
ON learning_unit (subject_id, unit_no) WHERE teacher_membership_id IS NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS learning_unit_extension_no_uq
ON learning_unit (subject_id, unit_no, teacher_membership_id) WHERE teacher_membership_id IS NOT NULL;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS learning_unit_school_idx ON learning_unit (school_id);
--> statement-breakpoint
ALTER TABLE learning_unit ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE learning_unit FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_teacher ON learning_unit;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_read ON learning_unit;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_insert ON learning_unit;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_update ON learning_unit;
--> statement-breakpoint
DROP POLICY IF EXISTS learning_unit_app_delete ON learning_unit;
--> statement-breakpoint
CREATE POLICY learning_unit_app_read ON learning_unit
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY learning_unit_app_insert ON learning_unit
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND teacher_membership_id IN (SELECT app_teacher_membership_ids()))
);
--> statement-breakpoint
CREATE POLICY learning_unit_app_update ON learning_unit
FOR UPDATE TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND teacher_membership_id IN (SELECT app_teacher_membership_ids()))
)
WITH CHECK (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND teacher_membership_id IN (SELECT app_teacher_membership_ids()))
);
--> statement-breakpoint
CREATE POLICY learning_unit_app_delete ON learning_unit
FOR DELETE TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND teacher_membership_id IN (SELECT app_teacher_membership_ids()))
);
--> statement-breakpoint
ALTER TABLE no_class_day ALTER COLUMN workspace_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE no_class_day ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES school(id);
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'no_class_day_scope_ck') THEN
ALTER TABLE no_class_day ADD CONSTRAINT no_class_day_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
END IF;
END
$$;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS no_class_day_school_idx ON no_class_day (school_id, date);
--> statement-breakpoint
ALTER TABLE no_class_day ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE no_class_day FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS no_class_day_teacher ON no_class_day;
--> statement-breakpoint
DROP POLICY IF EXISTS no_class_day_app_read ON no_class_day;
--> statement-breakpoint
DROP POLICY IF EXISTS no_class_day_app_insert ON no_class_day;
--> statement-breakpoint
DROP POLICY IF EXISTS no_class_day_app_update ON no_class_day;
--> statement-breakpoint
DROP POLICY IF EXISTS no_class_day_app_delete ON no_class_day;
--> statement-breakpoint
CREATE POLICY no_class_day_app_read ON no_class_day
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY no_class_day_app_insert ON no_class_day
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY no_class_day_app_update ON no_class_day
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY no_class_day_app_delete ON no_class_day
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE leave_reason ALTER COLUMN workspace_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE leave_reason ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES school(id);
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'leave_reason_scope_ck') THEN
ALTER TABLE leave_reason ADD CONSTRAINT leave_reason_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
END IF;
END
$$;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS leave_reason_school_idx ON leave_reason (school_id);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS leave_reason_school_system_uq
ON leave_reason (school_id, system_key) WHERE school_id IS NOT NULL AND system_key IS NOT NULL;
--> statement-breakpoint
ALTER TABLE leave_reason ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE leave_reason FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_reason_teacher ON leave_reason;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_reason_app_read ON leave_reason;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_reason_app_insert ON leave_reason;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_reason_app_update ON leave_reason;
--> statement-breakpoint
DROP POLICY IF EXISTS leave_reason_app_delete ON leave_reason;
--> statement-breakpoint
CREATE POLICY leave_reason_app_read ON leave_reason
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY leave_reason_app_insert ON leave_reason
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY leave_reason_app_update ON leave_reason
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY leave_reason_app_delete ON leave_reason
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));

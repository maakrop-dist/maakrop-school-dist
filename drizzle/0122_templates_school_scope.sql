ALTER TABLE grading_template ALTER COLUMN workspace_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE grading_template ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES school(id);
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'grading_template_scope_ck') THEN
ALTER TABLE grading_template ADD CONSTRAINT grading_template_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
END IF;
END
$$;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS grading_template_school_idx ON grading_template (school_id);
--> statement-breakpoint
ALTER TABLE grading_template ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE grading_template FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_read ON grading_template;
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_insert ON grading_template;
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_update ON grading_template;
--> statement-breakpoint
DROP POLICY IF EXISTS grading_template_app_delete ON grading_template;
--> statement-breakpoint
CREATE POLICY grading_template_app_read ON grading_template
FOR SELECT TO app_rls
USING (
app_can_manage_workspace(workspace_id)
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY grading_template_app_insert ON grading_template
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY grading_template_app_update ON grading_template
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY grading_template_app_delete ON grading_template
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
UPDATE document_template SET workspace_id = NULL WHERE school_id IS NOT NULL AND workspace_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE document_template ALTER COLUMN workspace_id DROP NOT NULL;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'document_template_scope_ck') THEN
ALTER TABLE document_template ADD CONSTRAINT document_template_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
END IF;
END
$$;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS document_template_workspace_default_uq
ON document_template (workspace_id, kind) WHERE workspace_id IS NOT NULL AND is_default;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS document_template_school_default_uq
ON document_template (school_id, kind) WHERE school_id IS NOT NULL AND is_default;
--> statement-breakpoint
ALTER TABLE document_template ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE document_template FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_read ON document_template;
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_insert ON document_template;
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_update ON document_template;
--> statement-breakpoint
DROP POLICY IF EXISTS document_template_app_delete ON document_template;
--> statement-breakpoint
CREATE POLICY document_template_app_read ON document_template
FOR SELECT TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY document_template_app_insert ON document_template
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY document_template_app_update ON document_template
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY document_template_app_delete ON document_template
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE signature_set ALTER COLUMN workspace_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE signature_set ADD COLUMN IF NOT EXISTS school_id uuid REFERENCES school(id);
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'signature_set_scope_ck') THEN
ALTER TABLE signature_set ADD CONSTRAINT signature_set_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
END IF;
END
$$;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS signature_set_school_idx ON signature_set (school_id);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS signature_set_workspace_default_uq
ON signature_set (workspace_id) WHERE workspace_id IS NOT NULL AND is_default;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS signature_set_school_default_uq
ON signature_set (school_id) WHERE school_id IS NOT NULL AND is_default;
--> statement-breakpoint
ALTER TABLE signature_set ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE signature_set FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS signature_set_teacher ON signature_set;
--> statement-breakpoint
DROP POLICY IF EXISTS signature_set_app_read ON signature_set;
--> statement-breakpoint
DROP POLICY IF EXISTS signature_set_app_insert ON signature_set;
--> statement-breakpoint
DROP POLICY IF EXISTS signature_set_app_update ON signature_set;
--> statement-breakpoint
DROP POLICY IF EXISTS signature_set_app_delete ON signature_set;
--> statement-breakpoint
CREATE POLICY signature_set_app_read ON signature_set
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY signature_set_app_insert ON signature_set
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY signature_set_app_update ON signature_set
FOR UPDATE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id))
WITH CHECK (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
CREATE POLICY signature_set_app_delete ON signature_set
FOR DELETE TO app_rls
USING (app_can_manage_owner_scope(workspace_id, school_id));
--> statement-breakpoint
ALTER TABLE school ADD COLUMN IF NOT EXISTS student_display_key text NOT NULL DEFAULT 'studentNumber';
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS combined_group_school_idx ON combined_group (school_id, academic_term_id);
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_teacher ON combined_group;
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_read ON combined_group;
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_insert ON combined_group;
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_update ON combined_group;
--> statement-breakpoint
DROP POLICY IF EXISTS combined_group_app_delete ON combined_group;
--> statement-breakpoint
CREATE POLICY combined_group_app_read ON combined_group
FOR SELECT TO app_rls
USING (
workspace_id IN (SELECT app_owned_workspace_ids())
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
);
--> statement-breakpoint
CREATE POLICY combined_group_app_insert ON combined_group
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
);
--> statement-breakpoint
CREATE POLICY combined_group_app_update ON combined_group
FOR UPDATE TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
)
WITH CHECK (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
);
--> statement-breakpoint
CREATE POLICY combined_group_app_delete ON combined_group
FOR DELETE TO app_rls
USING (
app_can_manage_owner_scope(workspace_id, school_id)
OR (school_id IS NOT NULL AND created_by_membership_id IN (SELECT app_teacher_membership_ids()))
);

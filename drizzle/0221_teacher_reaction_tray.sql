CREATE TABLE teacher_reaction_tray (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
name text NOT NULL CONSTRAINT teacher_reaction_tray_name_ck CHECK (char_length(btrim(name)) BETWEEN 1 AND 40),
entries jsonb NOT NULL CONSTRAINT teacher_reaction_tray_entries_ck CHECK (
jsonb_typeof(entries) = 'array' AND jsonb_array_length(entries) BETWEEN 1 AND 96),
is_default boolean NOT NULL DEFAULT false,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now()
);
--> statement-breakpoint
CREATE INDEX teacher_reaction_tray_owner_idx ON teacher_reaction_tray(teacher_membership_id, created_at);
--> statement-breakpoint
CREATE UNIQUE INDEX teacher_reaction_tray_default_uq ON teacher_reaction_tray(teacher_membership_id) WHERE is_default;
--> statement-breakpoint
ALTER TABLE teacher_reaction_tray ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teacher_reaction_tray FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY teacher_reaction_tray_teacher_owner ON teacher_reaction_tray FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = teacher_reaction_tray.workspace_id AND tm.school_id IS NOT DISTINCT FROM teacher_reaction_tray.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = teacher_reaction_tray.workspace_id AND tm.school_id IS NOT DISTINCT FROM teacher_reaction_tray.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_reaction_tray
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_reaction_tray.school_id))
WITH CHECK (app_host_allows_school(teacher_reaction_tray.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON teacher_reaction_tray TO app_rls;

ALTER TABLE omr_sheet ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE omr_sheet FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS omr_sheet_app_read ON omr_sheet;
--> statement-breakpoint
CREATE POLICY omr_sheet_app_read ON omr_sheet
FOR SELECT TO app_rls
USING (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS omr_sheet_app_insert ON omr_sheet;
--> statement-breakpoint
CREATE POLICY omr_sheet_app_insert ON omr_sheet
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS omr_sheet_app_update ON omr_sheet;
--> statement-breakpoint
CREATE POLICY omr_sheet_app_update ON omr_sheet
FOR UPDATE TO app_rls
USING (app_can_manage_workspace(workspace_id))
WITH CHECK (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS omr_sheet_app_delete ON omr_sheet;
--> statement-breakpoint
CREATE POLICY omr_sheet_app_delete ON omr_sheet
FOR DELETE TO app_rls
USING (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
ALTER TABLE omr_scan ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE omr_scan FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS omr_scan_app_read ON omr_scan;
--> statement-breakpoint
CREATE POLICY omr_scan_app_read ON omr_scan
FOR SELECT TO app_rls
USING (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS omr_scan_app_insert ON omr_scan;
--> statement-breakpoint
CREATE POLICY omr_scan_app_insert ON omr_scan
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS omr_scan_app_update ON omr_scan;
--> statement-breakpoint
CREATE POLICY omr_scan_app_update ON omr_scan
FOR UPDATE TO app_rls
USING (app_can_manage_workspace(workspace_id))
WITH CHECK (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
DROP POLICY IF EXISTS omr_scan_app_delete ON omr_scan;
--> statement-breakpoint
CREATE POLICY omr_scan_app_delete ON omr_scan
FOR DELETE TO app_rls
USING (app_can_manage_workspace(workspace_id));
--> statement-breakpoint
ALTER TABLE assignment_assistant ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE assignment_assistant FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS assignment_assistant_app_read ON assignment_assistant;
--> statement-breakpoint
CREATE POLICY assignment_assistant_app_read ON assignment_assistant
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS assignment_assistant_app_insert ON assignment_assistant;
--> statement-breakpoint
CREATE POLICY assignment_assistant_app_insert ON assignment_assistant
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS assignment_assistant_app_update ON assignment_assistant;
--> statement-breakpoint
CREATE POLICY assignment_assistant_app_update ON assignment_assistant
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS assignment_assistant_app_delete ON assignment_assistant;
--> statement-breakpoint
CREATE POLICY assignment_assistant_app_delete ON assignment_assistant
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE teaching_handover ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teaching_handover FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS teaching_handover_app_read ON teaching_handover;
--> statement-breakpoint
CREATE POLICY teaching_handover_app_read ON teaching_handover
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS teaching_handover_app_insert ON teaching_handover;
--> statement-breakpoint
CREATE POLICY teaching_handover_app_insert ON teaching_handover
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));

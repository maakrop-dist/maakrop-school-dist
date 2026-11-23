ALTER TABLE student_account ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE student_account FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS student_account_app_read ON student_account;
--> statement-breakpoint
CREATE POLICY student_account_app_read ON student_account
FOR SELECT TO app_rls
USING (
account_id = app_current_account()
OR app_can_manage_student_scope(student_id)
OR EXISTS (
SELECT 1
FROM student s
WHERE s.id = student_account.student_id
AND EXISTS (
SELECT 1
FROM student mine
WHERE mine.id IN (SELECT app_linked_student_ids())
AND mine.workspace_id IS NOT DISTINCT FROM s.workspace_id
AND mine.school_id IS NOT DISTINCT FROM s.school_id
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS student_account_app_insert ON student_account;
--> statement-breakpoint
CREATE POLICY student_account_app_insert ON student_account
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_student_scope(student_id));
--> statement-breakpoint
ALTER TABLE parent_link ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE parent_link FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS parent_link_app_read ON parent_link;
--> statement-breakpoint
CREATE POLICY parent_link_app_read ON parent_link
FOR SELECT TO app_rls
USING (
account_id = app_current_account()
OR app_can_manage_student_scope(student_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS parent_link_app_insert ON parent_link;
--> statement-breakpoint
CREATE POLICY parent_link_app_insert ON parent_link
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_student_scope(student_id));
--> statement-breakpoint
ALTER TABLE support_ticket ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE support_ticket FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS support_ticket_app_read ON support_ticket;
--> statement-breakpoint
CREATE POLICY support_ticket_app_read ON support_ticket
FOR SELECT TO app_rls
USING (account_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS support_ticket_app_insert ON support_ticket;
--> statement-breakpoint
CREATE POLICY support_ticket_app_insert ON support_ticket
FOR INSERT TO app_rls
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS support_ticket_app_update ON support_ticket;
--> statement-breakpoint
CREATE POLICY support_ticket_app_update ON support_ticket
FOR UPDATE TO app_rls
USING (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE email_change_log ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE email_change_log FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS email_change_log_app_read ON email_change_log;
--> statement-breakpoint
CREATE POLICY email_change_log_app_read ON email_change_log
FOR SELECT TO app_rls
USING (account_id = app_current_account());

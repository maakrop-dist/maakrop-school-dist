CREATE OR REPLACE FUNCTION app_can_manage_scoped_owner(p_owner_scope text, p_owner_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT CASE p_owner_scope
WHEN 'workspace' THEN app_can_manage_workspace(p_owner_id)
WHEN 'school' THEN app_can_manage_school(p_owner_id)
ELSE false
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_scoped_owner(text, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_scoped_owner(text, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_scoped_owner(p_owner_scope text, p_owner_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT CASE p_owner_scope
WHEN 'workspace' THEN app_can_read_workspace_catalog(p_owner_id)
WHEN 'school' THEN app_can_read_school_catalog(p_owner_id)
ELSE false
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_scoped_owner(text, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_scoped_owner(text, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_account(p_account_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT p_account_id IS NOT NULL
AND (
p_account_id = app_current_account()
OR EXISTS (
SELECT 1
FROM (
SELECT tm.school_id FROM teacher_membership tm
WHERE tm.account_id = p_account_id AND tm.status = 'active' AND tm.school_id IS NOT NULL
UNION
SELECT rm.school_id FROM registrar_membership rm
WHERE rm.account_id = p_account_id AND rm.status = 'active'
) theirs
WHERE app_can_read_school_catalog(theirs.school_id)
)
OR EXISTS (
SELECT 1 FROM account a
WHERE a.id = p_account_id
AND a.managed_by_school_id IS NOT NULL
AND app_can_manage_school(a.managed_by_school_id)
)
OR EXISTS (
SELECT 1 FROM workspace w
WHERE w.owner_account_id = p_account_id
AND app_can_read_workspace_catalog(w.id)
)
OR EXISTS (
SELECT 1 FROM student_account sa
WHERE sa.account_id = p_account_id AND app_can_manage_student_scope(sa.student_id)
)
OR EXISTS (
SELECT 1 FROM parent_link pl
WHERE pl.account_id = p_account_id AND app_can_manage_student_scope(pl.student_id)
)
OR EXISTS (
SELECT 1
FROM student_account sa
JOIN student s ON s.id = sa.student_id
WHERE sa.account_id = p_account_id
AND EXISTS (
SELECT 1 FROM student mine
WHERE mine.id IN (SELECT app_linked_student_ids())
AND mine.workspace_id IS NOT DISTINCT FROM s.workspace_id
AND mine.school_id IS NOT DISTINCT FROM s.school_id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_account(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_account(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE workspace ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE workspace FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS workspace_app_read ON workspace;
--> statement-breakpoint
CREATE POLICY workspace_app_read ON workspace
FOR SELECT TO app_rls
USING (app_can_read_workspace_catalog(id));
--> statement-breakpoint
DROP POLICY IF EXISTS workspace_app_update ON workspace;
--> statement-breakpoint
CREATE POLICY workspace_app_update ON workspace
FOR UPDATE TO app_rls
USING (app_can_manage_workspace(id))
WITH CHECK (app_can_manage_workspace(id));
--> statement-breakpoint
ALTER TABLE school ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE school FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS school_app_read ON school;
--> statement-breakpoint
CREATE POLICY school_app_read ON school
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(id));
--> statement-breakpoint
DROP POLICY IF EXISTS school_app_update ON school;
--> statement-breakpoint
CREATE POLICY school_app_update ON school
FOR UPDATE TO app_rls
USING (app_can_manage_school(id))
WITH CHECK (app_can_manage_school(id));
--> statement-breakpoint
ALTER TABLE account ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE account FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS account_app_read ON account;
--> statement-breakpoint
CREATE POLICY account_app_read ON account
FOR SELECT TO app_rls
USING (app_can_read_account(id));
--> statement-breakpoint
DROP POLICY IF EXISTS account_app_update ON account;
--> statement-breakpoint
CREATE POLICY account_app_update ON account
FOR UPDATE TO app_rls
USING (id = app_current_account())
WITH CHECK (id = app_current_account());
--> statement-breakpoint
ALTER TABLE notification ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE notification FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS notification_app_read ON notification;
--> statement-breakpoint
CREATE POLICY notification_app_read ON notification
FOR SELECT TO app_rls
USING (recipient_account_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS notification_app_update ON notification;
--> statement-breakpoint
CREATE POLICY notification_app_update ON notification
FOR UPDATE TO app_rls
USING (recipient_account_id = app_current_account())
WITH CHECK (recipient_account_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS notification_app_delete ON notification;
--> statement-breakpoint
CREATE POLICY notification_app_delete ON notification
FOR DELETE TO app_rls
USING (recipient_account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE notification_setting ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE notification_setting FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS notification_setting_app_read ON notification_setting;
--> statement-breakpoint
CREATE POLICY notification_setting_app_read ON notification_setting
FOR SELECT TO app_rls
USING (owner_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS notification_setting_app_insert ON notification_setting;
--> statement-breakpoint
CREATE POLICY notification_setting_app_insert ON notification_setting
FOR INSERT TO app_rls
WITH CHECK (owner_id = app_current_account());
--> statement-breakpoint
DROP POLICY IF EXISTS notification_setting_app_update ON notification_setting;
--> statement-breakpoint
CREATE POLICY notification_setting_app_update ON notification_setting
FOR UPDATE TO app_rls
USING (owner_id = app_current_account())
WITH CHECK (owner_id = app_current_account());
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_owns_support_ticket(p_ticket_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1 FROM support_ticket st
WHERE st.id = p_ticket_id AND st.account_id = app_current_account()
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_owns_support_ticket(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_owns_support_ticket(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE support_ticket_message ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE support_ticket_message FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS support_ticket_message_app_read ON support_ticket_message;
--> statement-breakpoint
CREATE POLICY support_ticket_message_app_read ON support_ticket_message
FOR SELECT TO app_rls
USING (app_owns_support_ticket(ticket_id));
--> statement-breakpoint
DROP POLICY IF EXISTS support_ticket_message_app_insert ON support_ticket_message;
--> statement-breakpoint
CREATE POLICY support_ticket_message_app_insert ON support_ticket_message
FOR INSERT TO app_rls
WITH CHECK (
app_owns_support_ticket(ticket_id)
AND author_account_id = app_current_account()
);
--> statement-breakpoint
ALTER TABLE grade_scale ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE grade_scale FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS grade_scale_app_read ON grade_scale;
--> statement-breakpoint
CREATE POLICY grade_scale_app_read ON grade_scale
FOR SELECT TO app_rls
USING (app_can_read_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_scale_app_insert ON grade_scale;
--> statement-breakpoint
CREATE POLICY grade_scale_app_insert ON grade_scale
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_scale_app_update ON grade_scale;
--> statement-breakpoint
CREATE POLICY grade_scale_app_update ON grade_scale
FOR UPDATE TO app_rls
USING (app_can_manage_scoped_owner(owner_scope::text, owner_id))
WITH CHECK (app_can_manage_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_scale_app_delete ON grade_scale;
--> statement-breakpoint
CREATE POLICY grade_scale_app_delete ON grade_scale
FOR DELETE TO app_rls
USING (app_can_manage_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_grade_scale(p_grade_scale_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1 FROM grade_scale gs
WHERE gs.id = p_grade_scale_id
AND app_can_read_scoped_owner(gs.owner_scope::text, gs.owner_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_grade_scale(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_grade_scale(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_grade_scale(p_grade_scale_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1 FROM grade_scale gs
WHERE gs.id = p_grade_scale_id
AND app_can_manage_scoped_owner(gs.owner_scope::text, gs.owner_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_grade_scale(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_grade_scale(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE grade_band ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE grade_band FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS grade_band_app_read ON grade_band;
--> statement-breakpoint
CREATE POLICY grade_band_app_read ON grade_band
FOR SELECT TO app_rls
USING (app_can_read_grade_scale(grade_scale_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_band_app_insert ON grade_band;
--> statement-breakpoint
CREATE POLICY grade_band_app_insert ON grade_band
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_grade_scale(grade_scale_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_band_app_update ON grade_band;
--> statement-breakpoint
CREATE POLICY grade_band_app_update ON grade_band
FOR UPDATE TO app_rls
USING (app_can_manage_grade_scale(grade_scale_id))
WITH CHECK (app_can_manage_grade_scale(grade_scale_id));
--> statement-breakpoint
DROP POLICY IF EXISTS grade_band_app_delete ON grade_band;
--> statement-breakpoint
CREATE POLICY grade_band_app_delete ON grade_band
FOR DELETE TO app_rls
USING (app_can_manage_grade_scale(grade_scale_id));
--> statement-breakpoint
ALTER TABLE custom_field_def ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE custom_field_def FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_def_app_read ON custom_field_def;
--> statement-breakpoint
CREATE POLICY custom_field_def_app_read ON custom_field_def
FOR SELECT TO app_rls
USING (app_can_read_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_def_app_insert ON custom_field_def;
--> statement-breakpoint
CREATE POLICY custom_field_def_app_insert ON custom_field_def
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_def_app_update ON custom_field_def;
--> statement-breakpoint
CREATE POLICY custom_field_def_app_update ON custom_field_def
FOR UPDATE TO app_rls
USING (app_can_manage_scoped_owner(owner_scope::text, owner_id))
WITH CHECK (app_can_manage_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_def_app_delete ON custom_field_def;
--> statement-breakpoint
CREATE POLICY custom_field_def_app_delete ON custom_field_def
FOR DELETE TO app_rls
USING (app_can_manage_scoped_owner(owner_scope::text, owner_id));
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_custom_field_def(p_field_def_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1 FROM custom_field_def d
WHERE d.id = p_field_def_id
AND app_can_manage_scoped_owner(d.owner_scope::text, d.owner_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_custom_field_def(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_custom_field_def(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE custom_field_value ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE custom_field_value FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_value_app_read ON custom_field_value;
--> statement-breakpoint
CREATE POLICY custom_field_value_app_read ON custom_field_value
FOR SELECT TO app_rls
USING (app_can_manage_custom_field_def(field_def_id));
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_value_app_insert ON custom_field_value;
--> statement-breakpoint
CREATE POLICY custom_field_value_app_insert ON custom_field_value
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_custom_field_def(field_def_id));
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_value_app_update ON custom_field_value;
--> statement-breakpoint
CREATE POLICY custom_field_value_app_update ON custom_field_value
FOR UPDATE TO app_rls
USING (app_can_manage_custom_field_def(field_def_id))
WITH CHECK (app_can_manage_custom_field_def(field_def_id));
--> statement-breakpoint
DROP POLICY IF EXISTS custom_field_value_app_delete ON custom_field_value;
--> statement-breakpoint
CREATE POLICY custom_field_value_app_delete ON custom_field_value
FOR DELETE TO app_rls
USING (app_can_manage_custom_field_def(field_def_id));
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON teaching_material FROM app_rls;

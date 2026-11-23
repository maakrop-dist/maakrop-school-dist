REVOKE INSERT, UPDATE, DELETE ON auth_user FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_session FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_account FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_verification FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_oauth_client FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_oauth_resource FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_oauth_client_resource FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_oauth_client_assertion FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON auth_jwks FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON plan_catalog FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON platform_setting FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON platform_holiday FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON platform_admin FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON rate_limit FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON processed_webhook_event FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON gift_code FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON gift_code_batch FROM app_rls;
--> statement-breakpoint
REVOKE INSERT, UPDATE, DELETE ON material_category FROM app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_membership_rules(p_membership_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teacher_membership tm
WHERE tm.id = p_membership_id
AND (
tm.account_id = app_current_account()
OR (tm.school_id IS NOT NULL AND app_can_manage_school(tm.school_id))
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_membership_rules(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_membership_rules(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE visibility_rule ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE visibility_rule FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS visibility_rule_app_read ON visibility_rule;
--> statement-breakpoint
CREATE POLICY visibility_rule_app_read ON visibility_rule
FOR SELECT TO app_rls
USING (app_can_manage_membership_rules(owner_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS visibility_rule_app_insert ON visibility_rule;
--> statement-breakpoint
CREATE POLICY visibility_rule_app_insert ON visibility_rule
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_membership_rules(owner_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS visibility_rule_app_update ON visibility_rule;
--> statement-breakpoint
CREATE POLICY visibility_rule_app_update ON visibility_rule
FOR UPDATE TO app_rls
USING (app_can_manage_membership_rules(owner_membership_id))
WITH CHECK (app_can_manage_membership_rules(owner_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS visibility_rule_app_delete ON visibility_rule;
--> statement-breakpoint
CREATE POLICY visibility_rule_app_delete ON visibility_rule
FOR DELETE TO app_rls
USING (app_can_manage_membership_rules(owner_membership_id));

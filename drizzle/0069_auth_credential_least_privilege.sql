REVOKE SELECT ON auth_user FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_session FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_account FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_verification FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_jwks FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_oauth_client FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_oauth_resource FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_oauth_client_resource FROM app_rls;
--> statement-breakpoint
REVOKE SELECT ON auth_oauth_client_assertion FROM app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_current_auth_user_id()
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT a.auth_user_id
FROM account a
WHERE a.id = app_current_account()
AND a.auth_user_id IS NOT NULL
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_current_auth_user_id() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_current_auth_user_id() TO app_rls;
--> statement-breakpoint
ALTER TABLE auth_oauth_access_token ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE auth_oauth_access_token FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS auth_oauth_access_token_app_read ON auth_oauth_access_token;
--> statement-breakpoint
CREATE POLICY auth_oauth_access_token_app_read ON auth_oauth_access_token
FOR SELECT TO app_rls
USING (user_id = app_current_auth_user_id());
--> statement-breakpoint
DROP POLICY IF EXISTS auth_oauth_access_token_app_update ON auth_oauth_access_token;
--> statement-breakpoint
CREATE POLICY auth_oauth_access_token_app_update ON auth_oauth_access_token
FOR UPDATE TO app_rls
USING (user_id = app_current_auth_user_id())
WITH CHECK (user_id = app_current_auth_user_id());
--> statement-breakpoint
ALTER TABLE auth_oauth_refresh_token ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE auth_oauth_refresh_token FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS auth_oauth_refresh_token_app_read ON auth_oauth_refresh_token;
--> statement-breakpoint
CREATE POLICY auth_oauth_refresh_token_app_read ON auth_oauth_refresh_token
FOR SELECT TO app_rls
USING (user_id = app_current_auth_user_id());
--> statement-breakpoint
DROP POLICY IF EXISTS auth_oauth_refresh_token_app_update ON auth_oauth_refresh_token;
--> statement-breakpoint
CREATE POLICY auth_oauth_refresh_token_app_update ON auth_oauth_refresh_token
FOR UPDATE TO app_rls
USING (user_id = app_current_auth_user_id())
WITH CHECK (user_id = app_current_auth_user_id());
--> statement-breakpoint
ALTER TABLE auth_oauth_consent ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE auth_oauth_consent FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS auth_oauth_consent_app_read ON auth_oauth_consent;
--> statement-breakpoint
CREATE POLICY auth_oauth_consent_app_read ON auth_oauth_consent
FOR SELECT TO app_rls
USING (user_id = app_current_auth_user_id());
--> statement-breakpoint
DROP POLICY IF EXISTS auth_oauth_consent_app_delete ON auth_oauth_consent;
--> statement-breakpoint
CREATE POLICY auth_oauth_consent_app_delete ON auth_oauth_consent
FOR DELETE TO app_rls
USING (user_id = app_current_auth_user_id());
--> statement-breakpoint
ALTER TABLE account DROP COLUMN IF EXISTS password_hash;

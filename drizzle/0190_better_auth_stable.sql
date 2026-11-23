ALTER TABLE auth_account ALTER COLUMN issuer SET DEFAULT NULL;
ALTER TABLE auth_oauth_client ADD COLUMN client_discovery_id text;
ALTER TABLE auth_oauth_client ADD COLUMN client_credentials_scopes text[] DEFAULT ARRAY[]::text[];
ALTER TABLE auth_oauth_client ADD COLUMN application_type text;
UPDATE auth_oauth_client SET application_type = type
WHERE application_type IS NULL AND type IN ('native','web');
DELETE FROM auth_oauth_client_resource a USING auth_oauth_client_resource b
WHERE a.client_id = b.client_id AND a.resource_id = b.resource_id AND a.id > b.id;
CREATE UNIQUE INDEX auth_oauth_client_resource_binding_uq ON auth_oauth_client_resource(client_id, resource_id);
DO $$ BEGIN
IF EXISTS (SELECT 1 FROM auth_account GROUP BY provider_id,account_id HAVING count(*) > 1) THEN
RAISE EXCEPTION 'Resolve duplicate provider account identities before upgrading Better Auth';
END IF;
END $$;
CREATE UNIQUE INDEX auth_account_provider_key_uq ON auth_account(provider_id,account_id);

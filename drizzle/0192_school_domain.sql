CREATE TABLE school_domain (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id) ON DELETE CASCADE,
hostname text NOT NULL,
status text NOT NULL DEFAULT 'provisioning',
is_primary boolean NOT NULL DEFAULT false,
project_id text NOT NULL,
environment text NOT NULL,
revision integer NOT NULL DEFAULT 1,
verification_token text NOT NULL,
verified_at timestamptz,
provider_verified boolean NOT NULL DEFAULT false,
dns_ready boolean NOT NULL DEFAULT false,
tls_ready boolean NOT NULL DEFAULT false,
dns_records jsonb NOT NULL DEFAULT '[]'::jsonb,
error_code text,
lease_id uuid,
lease_expires_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT school_domain_status_check CHECK (status IN ('provisioning','pending_verification','pending_dns','pending_tls','ready','active','error','disconnecting','disconnected','legacy_unverified')),
CONSTRAINT school_domain_active_check CHECK (status <> 'active' OR (is_primary AND verified_at IS NOT NULL AND provider_verified AND dns_ready AND tls_ready)),
CONSTRAINT school_domain_hostname_check CHECK (hostname = lower(hostname) AND length(hostname) <= 253 AND hostname ~ '^[a-z0-9][a-z0-9.-]+[a-z0-9]$')
);
CREATE UNIQUE INDEX school_domain_hostname_live_uq ON school_domain(hostname) WHERE status <> 'disconnected';
CREATE UNIQUE INDEX school_domain_primary_uq ON school_domain(school_id) WHERE is_primary AND status <> 'disconnected';
CREATE UNIQUE INDEX school_domain_candidate_uq ON school_domain(school_id) WHERE NOT is_primary AND status NOT IN ('disconnected','legacy_unverified');
CREATE INDEX school_domain_school_idx ON school_domain(school_id);
ALTER TABLE school_domain ENABLE ROW LEVEL SECURITY;
ALTER TABLE school_domain FORCE ROW LEVEL SECURITY;
CREATE POLICY school_domain_registrar_read ON school_domain FOR SELECT TO app_rls USING (app_can_manage_school(school_id));
REVOKE ALL ON school_domain FROM PUBLIC, app_rls;
GRANT SELECT ON school_domain TO app_rls;
GRANT ALL ON school_domain TO neon_service;

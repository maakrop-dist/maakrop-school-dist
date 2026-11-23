CREATE TABLE school_auth_handoff (
id uuid PRIMARY KEY DEFAULT uuidv7(),
flow_hash text NOT NULL UNIQUE,
code_hash text UNIQUE,
browser_hash text NOT NULL,
domain_id uuid NOT NULL REFERENCES school_domain(id) ON DELETE CASCADE,
school_id uuid NOT NULL REFERENCES school(id) ON DELETE CASCADE,
revision integer NOT NULL,
origin text NOT NULL,
next_path text NOT NULL,
purpose text NOT NULL DEFAULT 'login' CHECK (purpose = 'login'),
source_session_id text REFERENCES auth_session(id) ON DELETE CASCADE,
expires_at timestamptz NOT NULL,
code_expires_at timestamptz,
issued_at timestamptz,
consumed_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT school_auth_handoff_issue_check CHECK (
(code_hash IS NULL AND source_session_id IS NULL AND code_expires_at IS NULL AND issued_at IS NULL AND consumed_at IS NULL) OR
(code_hash IS NOT NULL AND source_session_id IS NOT NULL AND code_expires_at IS NOT NULL AND issued_at IS NOT NULL)
),
CONSTRAINT school_auth_handoff_hash_check CHECK (
flow_hash ~ '^[a-f0-9]{64}$' AND browser_hash ~ '^[a-f0-9]{64}$' AND
(code_hash IS NULL OR code_hash ~ '^[a-f0-9]{64}$')
)
);
CREATE INDEX school_auth_handoff_expiry_idx ON school_auth_handoff(expires_at);
CREATE TABLE auth_school_session (
session_id text PRIMARY KEY REFERENCES auth_session(id) ON DELETE CASCADE,
domain_id uuid NOT NULL REFERENCES school_domain(id) ON DELETE CASCADE,
school_id uuid NOT NULL REFERENCES school(id) ON DELETE CASCADE,
revision integer NOT NULL,
origin text NOT NULL,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX auth_school_session_domain_idx ON auth_school_session(domain_id);
ALTER TABLE school_auth_handoff ENABLE ROW LEVEL SECURITY;
ALTER TABLE school_auth_handoff FORCE ROW LEVEL SECURITY;
ALTER TABLE auth_school_session ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth_school_session FORCE ROW LEVEL SECURITY;
REVOKE ALL ON school_auth_handoff, auth_school_session FROM PUBLIC, app_rls;
GRANT ALL ON school_auth_handoff, auth_school_session TO neon_service;
CREATE FUNCTION revoke_deleted_school_session() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $$
BEGIN
DELETE FROM public.auth_session WHERE id = OLD.session_id;
RETURN OLD;
END;
$$;
REVOKE ALL ON FUNCTION revoke_deleted_school_session() FROM PUBLIC;
CREATE TRIGGER auth_school_session_revoke_deleted
AFTER DELETE ON auth_school_session FOR EACH ROW EXECUTE FUNCTION revoke_deleted_school_session();

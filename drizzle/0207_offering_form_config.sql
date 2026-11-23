ALTER TABLE offering_cycle ADD COLUMN field_config jsonb NOT NULL DEFAULT '{}'::jsonb;
--> statement-breakpoint
ALTER TABLE offering_cycle ADD CONSTRAINT offering_cycle_field_config_ck CHECK (jsonb_typeof(field_config) = 'object');
--> statement-breakpoint
CREATE TABLE offering_attachment (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
cycle_id uuid REFERENCES offering_cycle(id) ON DELETE CASCADE,
proposal_id uuid,
status text NOT NULL DEFAULT 'pending',
storage_key text NOT NULL,
filename text NOT NULL,
content_type text NOT NULL,
size_bytes integer NOT NULL,
uploaded_by uuid NOT NULL REFERENCES account(id),
upload_expires_at timestamptz NOT NULL,
deleted_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_attachment_proposal_fk FOREIGN KEY (proposal_id, school_id)
REFERENCES offering_proposal (id, school_id),
CONSTRAINT offering_attachment_owner_ck CHECK (num_nonnulls(cycle_id, proposal_id) = 1),
CONSTRAINT offering_attachment_status_ck CHECK (status IN ('pending', 'ready')),
CONSTRAINT offering_attachment_size_ck CHECK (size_bytes > 0),
CONSTRAINT offering_attachment_storage_key_uq UNIQUE (storage_key)
);
--> statement-breakpoint
CREATE INDEX offering_attachment_cycle_idx ON offering_attachment (cycle_id) WHERE cycle_id IS NOT NULL;
--> statement-breakpoint
CREATE INDEX offering_attachment_proposal_idx ON offering_attachment (proposal_id) WHERE proposal_id IS NOT NULL;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_attach_offering_proposal(p_proposal_id uuid, p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_proposal p
WHERE p.id = p_proposal_id
AND p.school_id = p_school_id
AND app_host_allows_school(p.school_id)
AND p.status IN ('draft', 'changes_requested')
AND p.proposer_account_id = app_current_account()
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_attach_offering_proposal(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_attach_offering_proposal(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_manage_offering_cycle(p_cycle_id uuid, p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_cycle c
WHERE c.id = p_cycle_id
AND c.school_id = p_school_id
AND app_has_school_capability(c.school_id, 'offering.manage', c.kind::text)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_manage_offering_cycle(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_manage_offering_cycle(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
ALTER TABLE offering_attachment ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_attachment FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON offering_attachment FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON offering_attachment TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_attachment TO neon_service;
--> statement-breakpoint
CREATE POLICY offering_attachment_read ON offering_attachment
FOR SELECT TO app_rls
USING (
(cycle_id IS NOT NULL AND EXISTS (SELECT 1 FROM offering_cycle c WHERE c.id = offering_attachment.cycle_id))
OR (proposal_id IS NOT NULL AND app_can_read_offering_proposal(proposal_id))
);
--> statement-breakpoint
CREATE POLICY offering_attachment_insert ON offering_attachment
FOR INSERT TO app_rls
WITH CHECK (
uploaded_by = app_current_account()
AND status = 'pending'
AND deleted_at IS NULL
AND (
(cycle_id IS NOT NULL AND app_can_manage_offering_cycle(cycle_id, school_id))
OR (proposal_id IS NOT NULL AND app_can_attach_offering_proposal(proposal_id, school_id))
)
);
--> statement-breakpoint
CREATE POLICY offering_attachment_update ON offering_attachment
FOR UPDATE TO app_rls
USING (
uploaded_by = app_current_account()
AND (
(cycle_id IS NOT NULL AND app_can_manage_offering_cycle(cycle_id, school_id))
OR (proposal_id IS NOT NULL AND app_can_attach_offering_proposal(proposal_id, school_id))
)
)
WITH CHECK (
uploaded_by = app_current_account()
AND (
(cycle_id IS NOT NULL AND app_can_manage_offering_cycle(cycle_id, school_id))
OR (proposal_id IS NOT NULL AND app_can_attach_offering_proposal(proposal_id, school_id))
)
);
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_attachment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_attachment.school_id))
WITH CHECK (app_host_allows_school(offering_attachment.school_id));
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_attachment_update()
RETURNS trigger LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
IF NEW.school_id IS DISTINCT FROM OLD.school_id
OR NEW.cycle_id IS DISTINCT FROM OLD.cycle_id
OR NEW.proposal_id IS DISTINCT FROM OLD.proposal_id
OR NEW.storage_key IS DISTINCT FROM OLD.storage_key
OR NEW.filename IS DISTINCT FROM OLD.filename
OR NEW.content_type IS DISTINCT FROM OLD.content_type
OR NEW.size_bytes IS DISTINCT FROM OLD.size_bytes
OR NEW.uploaded_by IS DISTINCT FROM OLD.uploaded_by THEN
RAISE EXCEPTION 'offering attachment identity is immutable' USING ERRCODE = 'check_violation';
END IF;
IF OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NULL THEN
RAISE EXCEPTION 'offering attachment cannot be restored' USING ERRCODE = 'check_violation';
END IF;
NEW.updated_at := now();
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_attachment_update_guard
BEFORE UPDATE ON offering_attachment
FOR EACH ROW EXECUTE FUNCTION public.app_guard_offering_attachment_update();

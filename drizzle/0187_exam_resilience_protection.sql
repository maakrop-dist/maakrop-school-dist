ALTER TABLE exam_delivery ADD COLUMN protection_enabled boolean NOT NULL DEFAULT false;
--> statement-breakpoint
ALTER TABLE exam_delivery ADD CONSTRAINT exam_delivery_protection_mode_ck CHECK (mode = 'online' OR NOT protection_enabled);
--> statement-breakpoint
ALTER TABLE exam_attempt ADD COLUMN offline_bootstrap jsonb;
--> statement-breakpoint
ALTER TABLE exam_attempt ADD COLUMN last_sync_receipt jsonb;
--> statement-breakpoint
ALTER TABLE exam_attempt ADD COLUMN submission_receipt jsonb;
--> statement-breakpoint
ALTER TABLE exam_attempt ADD CONSTRAINT exam_attempt_offline_metadata_ck CHECK (
(offline_bootstrap IS NULL OR (jsonb_typeof(offline_bootstrap) = 'object' AND octet_length(offline_bootstrap::text) < 4096)) AND
(last_sync_receipt IS NULL OR (jsonb_typeof(last_sync_receipt) = 'object' AND octet_length(last_sync_receipt::text) < 4096)) AND
(submission_receipt IS NULL OR (jsonb_typeof(submission_receipt) = 'object' AND octet_length(submission_receipt::text) < 4096)));
--> statement-breakpoint
CREATE TABLE exam_integrity_event (
id uuid PRIMARY KEY DEFAULT uuidv7(), workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id), teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
attempt_id uuid NOT NULL REFERENCES exam_attempt(id), client_event_id uuid NOT NULL,
observation jsonb NOT NULL CONSTRAINT exam_integrity_event_observation_ck CHECK (jsonb_typeof(observation) = 'object' AND octet_length(observation::text) <= 2048),
received_at timestamptz NOT NULL DEFAULT now(), CONSTRAINT exam_integrity_event_client_uq UNIQUE (attempt_id, client_event_id));
--> statement-breakpoint
CREATE INDEX exam_integrity_event_attempt_idx ON exam_integrity_event(attempt_id, received_at);
--> statement-breakpoint
CREATE INDEX exam_integrity_event_retention_idx ON exam_integrity_event(received_at);
--> statement-breakpoint
CREATE TABLE exam_attempt_recovery (
id uuid PRIMARY KEY DEFAULT uuidv7(), workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id), teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
attempt_id uuid NOT NULL REFERENCES exam_attempt(id), submission_id uuid NOT NULL,
revision_id uuid NOT NULL REFERENCES exam_revision(id), base_revision integer NOT NULL CONSTRAINT exam_attempt_recovery_base_revision_ck CHECK (base_revision >= 0),
answer_hash text NOT NULL CONSTRAINT exam_attempt_recovery_hash_ck CHECK (answer_hash ~ '^[0-9a-f]{64}$'), payload jsonb,
state text NOT NULL DEFAULT 'uploading' CONSTRAINT exam_attempt_recovery_state_ck CHECK (state IN ('uploading','needs_review','accepted','rejected')),
receipt jsonb, received_at timestamptz, decided_at timestamptz, decided_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_attempt_recovery_submission_uq UNIQUE (attempt_id, submission_id), CONSTRAINT exam_attempt_recovery_payload_ck CHECK (payload IS NULL OR jsonb_typeof(payload) = 'object'));
--> statement-breakpoint
CREATE INDEX exam_attempt_recovery_state_idx ON exam_attempt_recovery(state, updated_at);
--> statement-breakpoint
ALTER TABLE exam_integrity_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_integrity_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_attempt_recovery ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_attempt_recovery FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_integrity_event_teacher_owner ON exam_integrity_event FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_integrity_event.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_integrity_event.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_integrity_event.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_integrity_event.school_id));
--> statement-breakpoint
CREATE POLICY exam_attempt_recovery_teacher_owner ON exam_attempt_recovery FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_attempt_recovery.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_attempt_recovery.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_attempt_recovery.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_attempt_recovery.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_integrity_event, exam_attempt_recovery TO app_rls;
--> statement-breakpoint
CREATE FUNCTION exam_resilience_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE parent exam_attempt%ROWTYPE; delivery_revision uuid;
BEGIN
SELECT * INTO parent FROM exam_attempt WHERE id = NEW.attempt_id;
IF parent.id IS NULL OR parent.source <> 'online' OR parent.workspace_id <> NEW.workspace_id OR parent.teacher_membership_id <> NEW.teacher_membership_id OR parent.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'exam recovery scope mismatch'; END IF;
IF TG_OP = 'UPDATE' AND (NEW.attempt_id <> OLD.attempt_id OR NEW.workspace_id <> OLD.workspace_id OR NEW.teacher_membership_id <> OLD.teacher_membership_id OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN RAISE EXCEPTION 'exam recovery identity immutable'; END IF;
IF TG_TABLE_NAME = 'exam_attempt_recovery' THEN
SELECT revision_id INTO delivery_revision FROM exam_delivery WHERE id = parent.delivery_id;
IF NEW.revision_id <> delivery_revision THEN RAISE EXCEPTION 'exam recovery revision mismatch'; END IF;
IF TG_OP = 'UPDATE' AND (NEW.submission_id <> OLD.submission_id OR NEW.revision_id <> OLD.revision_id OR NEW.answer_hash <> OLD.answer_hash OR NEW.base_revision <> OLD.base_revision) THEN RAISE EXCEPTION 'exam recovery manifest immutable'; END IF;
IF TG_OP = 'UPDATE' AND OLD.state <> 'uploading' AND NEW.payload IS NOT NULL AND NEW.payload IS DISTINCT FROM OLD.payload THEN RAISE EXCEPTION 'exam recovery payload sealed'; END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER exam_integrity_scope BEFORE INSERT OR UPDATE ON exam_integrity_event FOR EACH ROW EXECUTE FUNCTION exam_resilience_scope_guard();
--> statement-breakpoint
CREATE TRIGGER exam_recovery_scope BEFORE INSERT OR UPDATE ON exam_attempt_recovery FOR EACH ROW EXECUTE FUNCTION exam_resilience_scope_guard();
--> statement-breakpoint
CREATE FUNCTION exam_protection_policy_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.protection_enabled IS DISTINCT FROM OLD.protection_enabled AND EXISTS (SELECT 1 FROM exam_attempt WHERE delivery_id = OLD.id) THEN RAISE EXCEPTION 'exam protection policy locked'; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER exam_protection_policy BEFORE UPDATE ON exam_delivery FOR EACH ROW EXECUTE FUNCTION exam_protection_policy_guard();
--> statement-breakpoint
CREATE FUNCTION exam_submission_receipt_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF OLD.submission_receipt IS NOT NULL AND NEW.submission_receipt IS DISTINCT FROM OLD.submission_receipt THEN RAISE EXCEPTION 'exam submission receipt immutable'; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER exam_submission_receipt BEFORE UPDATE ON exam_attempt FOR EACH ROW EXECUTE FUNCTION exam_submission_receipt_guard();

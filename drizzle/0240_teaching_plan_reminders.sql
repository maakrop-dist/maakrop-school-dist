ALTER TYPE notification_event_type ADD VALUE IF NOT EXISTS 'teaching_plan_due';
--> statement-breakpoint
CREATE TABLE teaching_plan_reminder (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL,cycle_id uuid NOT NULL,
offsets jsonb NOT NULL,created_by uuid NOT NULL REFERENCES account(id),created_at timestamptz NOT NULL DEFAULT now(),
cancelled_at timestamptz,run_id text,
CONSTRAINT teaching_plan_reminder_cycle_fk FOREIGN KEY(cycle_id,school_id) REFERENCES teaching_plan_cycle(id,school_id)
);
--> statement-breakpoint
CREATE UNIQUE INDEX teaching_plan_reminder_active_uq ON teaching_plan_reminder(cycle_id) WHERE cancelled_at IS NULL;
--> statement-breakpoint
CREATE INDEX teaching_plan_reminder_school_idx ON teaching_plan_reminder(school_id,cycle_id);
--> statement-breakpoint
CREATE FUNCTION app_plan_reminder_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE c teaching_plan_cycle; manager boolean;
BEGIN
manager:=app_plan_staff(NEW.school_id) AND NEW.school_id IN(SELECT app_registrar_school_ids());
IF TG_OP='INSERT' THEN
SELECT * INTO c FROM teaching_plan_cycle WHERE id=NEW.cycle_id AND school_id=NEW.school_id FOR UPDATE;
IF NOT manager OR c.id IS NULL OR c.closed_at IS NOT NULL OR c.due_date IS NULL OR NEW.created_by<>app_current_account() OR NEW.cancelled_at IS NOT NULL OR NEW.run_id IS NOT NULL THEN RAISE EXCEPTION 'reminder_forbidden'; END IF;
IF jsonb_typeof(NEW.offsets) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'reminder_invalid'; END IF;
IF jsonb_array_length(NEW.offsets) NOT BETWEEN 1 AND 3 OR EXISTS(SELECT 1 FROM jsonb_array_elements(NEW.offsets) x WHERE x NOT IN ('-3'::jsonb,'0'::jsonb,'1'::jsonb)) OR (SELECT count(DISTINCT x) FROM jsonb_array_elements(NEW.offsets) x)<>jsonb_array_length(NEW.offsets) THEN RAISE EXCEPTION 'reminder_invalid'; END IF;
NEW.created_at:=now();
ELSE
IF (to_jsonb(NEW)-ARRAY['cancelled_at','run_id'])<>(to_jsonb(OLD)-ARRAY['cancelled_at','run_id']) THEN RAISE EXCEPTION 'reminder_immutable'; END IF;
IF NEW.run_id IS DISTINCT FROM OLD.run_id AND current_user<>'maakrop_service' THEN RAISE EXCEPTION 'reminder_dispatch_forbidden'; END IF;
IF NEW.cancelled_at IS DISTINCT FROM OLD.cancelled_at AND (NOT manager OR OLD.cancelled_at IS NOT NULL OR NEW.cancelled_at IS NULL) THEN RAISE EXCEPTION 'reminder_cancel_forbidden'; END IF;
IF NEW.cancelled_at IS DISTINCT FROM OLD.cancelled_at THEN NEW.cancelled_at:=now(); END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_reminder_guard BEFORE INSERT OR UPDATE ON teaching_plan_reminder FOR EACH ROW EXECUTE FUNCTION app_plan_reminder_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_reminder ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_reminder FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY teaching_plan_reminder_host ON teaching_plan_reminder AS RESTRICTIVE FOR ALL TO app_rls USING(app_host_allows_school(school_id)) WITH CHECK(app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY teaching_plan_reminder_manager ON teaching_plan_reminder FOR ALL TO app_rls USING(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()));
--> statement-breakpoint
GRANT SELECT,INSERT,UPDATE ON teaching_plan_reminder TO app_rls,maakrop_service;
REVOKE ALL ON FUNCTION app_plan_reminder_guard() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_reminder_guard() TO app_rls,maakrop_service;

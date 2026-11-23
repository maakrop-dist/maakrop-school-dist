ALTER TYPE notification_event_type ADD VALUE IF NOT EXISTS 'teaching_plan_review_due';
--> statement-breakpoint
ALTER TABLE teaching_plan_review_deadline ADD CONSTRAINT teaching_plan_review_deadline_identity_uq UNIQUE(id,school_id);
--> statement-breakpoint
CREATE TABLE teaching_plan_review_reminder (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL,deadline_id uuid NOT NULL,
offsets jsonb NOT NULL,created_by uuid NOT NULL REFERENCES account(id),created_at timestamptz NOT NULL DEFAULT now(),
cancelled_at timestamptz,run_id text,
CONSTRAINT teaching_plan_review_reminder_deadline_fk FOREIGN KEY(deadline_id,school_id) REFERENCES teaching_plan_review_deadline(id,school_id)
);
--> statement-breakpoint
CREATE UNIQUE INDEX teaching_plan_review_reminder_active_uq ON teaching_plan_review_reminder(deadline_id) WHERE cancelled_at IS NULL;
CREATE INDEX teaching_plan_review_reminder_school_idx ON teaching_plan_review_reminder(school_id,deadline_id);
--> statement-breakpoint
CREATE FUNCTION app_plan_review_reminder_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE d teaching_plan_review_deadline; t teaching_plan_review_task; v teaching_plan_version; p teaching_plan; state jsonb; manager boolean;
BEGIN
manager:=app_plan_staff(NEW.school_id) AND app_host_allows_school(NEW.school_id) AND NEW.school_id IN(SELECT app_registrar_school_ids());
IF TG_OP='INSERT' THEN
SELECT * INTO d FROM teaching_plan_review_deadline WHERE id=NEW.deadline_id AND school_id=NEW.school_id;
SELECT * INTO t FROM teaching_plan_review_task WHERE id=d.task_id;
SELECT * INTO v FROM teaching_plan_version WHERE id=t.version_id;
SELECT * INTO p FROM teaching_plan WHERE id=v.plan_id FOR UPDATE;
SELECT * INTO t FROM teaching_plan_review_task WHERE id=d.task_id;
state:=app_plan_route_state(t.version_id);
IF NOT manager OR d.id IS NULL OR d.due_date IS NULL OR p.status<>'submitted'
OR v.version_no<>(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=p.id)
OR d.revision<>(SELECT max(revision) FROM teaching_plan_review_deadline WHERE task_id=d.task_id)
OR t.revoked_at IS NOT NULL OR EXISTS(SELECT 1 FROM teaching_plan_review WHERE task_id=t.id AND finalized_at IS NOT NULL)
OR state IS NULL OR state->>'outcome' IS NOT NULL
OR EXISTS(SELECT 1 FROM jsonb_array_elements(state->'stages') s WHERE s->>'id'=t.stage_id::text AND s->>'status' IN('passed','closed'))
OR NEW.created_by<>app_current_account() OR NEW.cancelled_at IS NOT NULL OR NEW.run_id IS NOT NULL
THEN RAISE EXCEPTION 'review_reminder_forbidden'; END IF;
IF jsonb_typeof(NEW.offsets) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'review_reminder_invalid'; END IF;
IF jsonb_array_length(NEW.offsets) NOT BETWEEN 1 AND 3
OR EXISTS(SELECT 1 FROM jsonb_array_elements(NEW.offsets) x WHERE x NOT IN('-3'::jsonb,'0'::jsonb,'1'::jsonb))
OR (SELECT count(DISTINCT x) FROM jsonb_array_elements(NEW.offsets) x)<>jsonb_array_length(NEW.offsets)
THEN RAISE EXCEPTION 'review_reminder_invalid'; END IF;
NEW.created_at:=now();
ELSE
IF (to_jsonb(NEW)-ARRAY['cancelled_at','run_id'])<>(to_jsonb(OLD)-ARRAY['cancelled_at','run_id']) THEN RAISE EXCEPTION 'review_reminder_immutable'; END IF;
IF NEW.run_id IS DISTINCT FROM OLD.run_id AND current_user<>'maakrop_service' THEN RAISE EXCEPTION 'review_reminder_dispatch_forbidden'; END IF;
IF NEW.cancelled_at IS DISTINCT FROM OLD.cancelled_at THEN
IF NOT manager OR OLD.cancelled_at IS NOT NULL OR NEW.cancelled_at IS NULL THEN RAISE EXCEPTION 'review_reminder_cancel_forbidden'; END IF;
NEW.cancelled_at:=now();
END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_review_reminder_guard BEFORE INSERT OR UPDATE ON teaching_plan_review_reminder FOR EACH ROW EXECUTE FUNCTION app_plan_review_reminder_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_review_reminder ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review_reminder FORCE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_review_reminder TO app_rls,maakrop_service;
--> statement-breakpoint
CREATE POLICY teaching_plan_review_reminder_read ON teaching_plan_review_reminder FOR SELECT TO app_rls USING(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_review_reminder_insert ON teaching_plan_review_reminder FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()) AND created_by=app_current_account());
CREATE POLICY teaching_plan_review_reminder_update ON teaching_plan_review_reminder FOR UPDATE TO app_rls USING(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_review_reminder
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_review_reminder_guard() FROM PUBLIC;

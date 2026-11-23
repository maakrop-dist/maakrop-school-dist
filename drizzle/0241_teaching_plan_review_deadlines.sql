CREATE TABLE teaching_plan_review_deadline (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL,version_id uuid NOT NULL,task_id uuid NOT NULL,
reviewer_account_id uuid NOT NULL,revision integer NOT NULL,due_date date,
created_by uuid NOT NULL REFERENCES account(id),created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_review_deadline_task_fk FOREIGN KEY(task_id,version_id,school_id,reviewer_account_id)
REFERENCES teaching_plan_review_task(id,version_id,school_id,reviewer_account_id),
CONSTRAINT teaching_plan_review_deadline_revision_ck CHECK(revision>0),
CONSTRAINT teaching_plan_review_deadline_revision_uq UNIQUE(task_id,revision)
);
--> statement-breakpoint
CREATE INDEX teaching_plan_review_deadline_school_idx ON teaching_plan_review_deadline(school_id,version_id);
--> statement-breakpoint
CREATE FUNCTION app_plan_review_deadline_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE t teaching_plan_review_task; v teaching_plan_version; p teaching_plan; state jsonb;
BEGIN
IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'plan_deadline_immutable'; END IF;
SELECT * INTO t FROM teaching_plan_review_task WHERE id=NEW.task_id;
SELECT * INTO v FROM teaching_plan_version WHERE id=t.version_id;
SELECT * INTO p FROM teaching_plan WHERE id=v.plan_id FOR UPDATE;
IF p.id IS NULL OR NOT app_plan_staff(NEW.school_id) OR NOT app_host_allows_school(NEW.school_id)
OR NEW.school_id NOT IN(SELECT app_registrar_school_ids()) OR NEW.created_by<>app_current_account()
OR (NEW.school_id,NEW.version_id,NEW.reviewer_account_id) IS DISTINCT FROM (t.school_id,t.version_id,t.reviewer_account_id)
THEN RAISE EXCEPTION 'plan_deadline_forbidden'; END IF;
SELECT * INTO t FROM teaching_plan_review_task WHERE id=NEW.task_id;
state:=app_plan_route_state(t.version_id);
IF p.status<>'submitted' OR v.version_no<>(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=p.id)
OR t.revoked_at IS NOT NULL OR EXISTS(SELECT 1 FROM teaching_plan_review WHERE task_id=t.id AND finalized_at IS NOT NULL)
OR state->>'outcome' IS NOT NULL OR EXISTS(SELECT 1 FROM jsonb_array_elements(state->'stages') s WHERE s->>'id'=t.stage_id::text AND s->>'status' IN('passed','closed'))
THEN RAISE EXCEPTION 'plan_deadline_closed'; END IF;
IF NEW.revision<>(SELECT coalesce(max(revision),0)+1 FROM teaching_plan_review_deadline WHERE task_id=t.id) THEN RAISE EXCEPTION 'plan_deadline_stale'; END IF;
IF NEW.due_date IS NOT NULL AND (NOT isfinite(NEW.due_date) OR NEW.due_date NOT BETWEEN DATE '0001-01-01' AND DATE '9999-12-31') THEN RAISE EXCEPTION 'plan_deadline_invalid'; END IF;
NEW.created_at:=now();
INSERT INTO teaching_plan_event(school_id,plan_id,actor_account_id,action,payload)
VALUES(NEW.school_id,p.id,NEW.created_by,'review_deadline_changed',jsonb_build_object('versionId',NEW.version_id,'taskId',NEW.task_id,'revision',NEW.revision,'dueDate',NEW.due_date));
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_review_deadline_guard BEFORE INSERT OR UPDATE OR DELETE ON teaching_plan_review_deadline FOR EACH ROW EXECUTE FUNCTION app_plan_review_deadline_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_review_deadline ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review_deadline FORCE ROW LEVEL SECURITY;
GRANT SELECT,INSERT ON teaching_plan_review_deadline TO app_rls,maakrop_service;
--> statement-breakpoint
CREATE POLICY teaching_plan_review_deadline_read ON teaching_plan_review_deadline FOR SELECT TO app_rls USING(app_plan_version_reader(version_id));
CREATE POLICY teaching_plan_review_deadline_insert ON teaching_plan_review_deadline FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()) AND created_by=app_current_account());
CREATE POLICY school_host_restriction ON public.teaching_plan_review_deadline
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_review_deadline_guard() FROM PUBLIC;

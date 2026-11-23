ALTER TABLE teaching_plan_review ADD CONSTRAINT teaching_plan_review_email_identity_uq UNIQUE(id,version_id,school_id);
--> statement-breakpoint
CREATE TABLE teaching_plan_email_policy (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL CONSTRAINT teaching_plan_email_policy_school_id_unique UNIQUE REFERENCES school(id),
enabled boolean NOT NULL DEFAULT false,locale text NOT NULL DEFAULT 'th' CHECK(locale IN('th','en')),
updated_by uuid NOT NULL REFERENCES account(id),updated_at timestamptz NOT NULL DEFAULT now()
);
--> statement-breakpoint
CREATE TABLE teaching_plan_email_outbox (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL,review_id uuid NOT NULL,version_id uuid NOT NULL,
recipient_account_id uuid NOT NULL REFERENCES account(id),status text NOT NULL DEFAULT 'pending' CHECK(status IN('pending','accepted','cancelled','needs_attention')),
created_at timestamptz NOT NULL DEFAULT now(),attempted_at timestamptz,accepted_at timestamptz,
lease_until timestamptz,lease_token uuid,attempts integer NOT NULL DEFAULT 0 CHECK(attempts>=0),payload jsonb,provider_id text,run_id text,
CONSTRAINT teaching_plan_email_outbox_review_fk FOREIGN KEY(review_id,version_id,school_id) REFERENCES teaching_plan_review(id,version_id,school_id),
CONSTRAINT teaching_plan_email_outbox_recipient_uq UNIQUE(review_id,recipient_account_id)
);
CREATE INDEX teaching_plan_email_outbox_school_idx ON teaching_plan_email_outbox(school_id,created_at,id);
--> statement-breakpoint
CREATE FUNCTION app_plan_email_policy_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
IF NOT(app_plan_staff(NEW.school_id) AND app_host_allows_school(NEW.school_id) AND NEW.school_id IN(SELECT app_registrar_school_ids())) OR NEW.updated_by<>app_current_account() THEN RAISE EXCEPTION 'plan_email_policy_forbidden'; END IF;
IF TG_OP='UPDATE' AND (NEW.id<>OLD.id OR NEW.school_id<>OLD.school_id) THEN RAISE EXCEPTION 'plan_email_policy_immutable'; END IF;
NEW.updated_at:=now(); RETURN NEW;
END $$;
CREATE TRIGGER teaching_plan_email_policy_guard BEFORE INSERT OR UPDATE ON teaching_plan_email_policy FOR EACH ROW EXECUTE FUNCTION app_plan_email_policy_guard();
--> statement-breakpoint
CREATE FUNCTION app_plan_email_outbox_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE r teaching_plan_review; v teaching_plan_version; p teaching_plan;
BEGIN
IF TG_OP='INSERT' THEN
SELECT * INTO r FROM teaching_plan_review WHERE id=NEW.review_id AND version_id=NEW.version_id AND school_id=NEW.school_id;
SELECT * INTO v FROM teaching_plan_version WHERE id=NEW.version_id AND school_id=NEW.school_id;
SELECT * INTO p FROM teaching_plan WHERE id=v.plan_id FOR UPDATE;
IF r.id IS NULL OR p.id IS NULL OR r.finalized_at IS NULL OR r.reviewer_account_id<>app_current_account()
OR NOT(app_plan_staff(NEW.school_id) AND app_host_allows_school(NEW.school_id))
OR NEW.recipient_account_id<>p.owner_account_id OR r.reviewer_account_id=p.owner_account_id
OR v.version_no<>(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=p.id)
OR NEW.status<>'pending' OR NEW.attempts<>0 OR NEW.payload IS NOT NULL OR NEW.attempted_at IS NOT NULL
OR NEW.accepted_at IS NOT NULL OR NEW.lease_until IS NOT NULL OR NEW.lease_token IS NOT NULL OR NEW.provider_id IS NOT NULL OR NEW.run_id IS NOT NULL
THEN RAISE EXCEPTION 'plan_email_enqueue_forbidden'; END IF;
IF NOT EXISTS(SELECT 1 FROM teaching_plan_email_policy WHERE school_id=NEW.school_id AND enabled) THEN RETURN NULL; END IF;
NEW.created_at:=now();
ELSE
IF current_user<>'maakrop_service' THEN RAISE EXCEPTION 'plan_email_delivery_forbidden'; END IF;
IF (to_jsonb(NEW)-ARRAY['status','attempted_at','accepted_at','lease_until','lease_token','attempts','payload','provider_id','run_id'])<>(to_jsonb(OLD)-ARRAY['status','attempted_at','accepted_at','lease_until','lease_token','attempts','payload','provider_id','run_id'])
OR (OLD.payload IS NOT NULL AND NEW.payload IS DISTINCT FROM OLD.payload AND NEW.payload IS NOT NULL)
OR (OLD.status<>'pending' AND NEW.payload IS NOT NULL AND NEW.payload IS DISTINCT FROM OLD.payload)
OR (OLD.attempted_at IS NOT NULL AND NEW.attempted_at IS DISTINCT FROM OLD.attempted_at)
OR OLD.status<>'pending' AND (to_jsonb(NEW)-'payload') IS DISTINCT FROM (to_jsonb(OLD)-'payload')
THEN RAISE EXCEPTION 'plan_email_outbox_immutable'; END IF;
END IF;
RETURN NEW;
END $$;
CREATE TRIGGER teaching_plan_email_outbox_guard BEFORE INSERT OR UPDATE ON teaching_plan_email_outbox FOR EACH ROW EXECUTE FUNCTION app_plan_email_outbox_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_email_policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_email_policy FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_email_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_email_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON teaching_plan_email_policy,teaching_plan_email_outbox FROM PUBLIC,app_rls,maakrop_service;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_email_policy TO app_rls,maakrop_service;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_email_outbox TO maakrop_service;
GRANT INSERT(id,school_id,review_id,version_id,recipient_account_id) ON teaching_plan_email_outbox TO app_rls;
GRANT SELECT(id,school_id,review_id,version_id,recipient_account_id,status,created_at,attempted_at,accepted_at,run_id) ON teaching_plan_email_outbox TO app_rls;
--> statement-breakpoint
CREATE POLICY teaching_plan_email_policy_read ON teaching_plan_email_policy FOR SELECT TO app_rls USING(app_plan_staff(school_id));
CREATE POLICY teaching_plan_email_policy_insert ON teaching_plan_email_policy FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_email_policy_update ON teaching_plan_email_policy FOR UPDATE TO app_rls USING(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_email_outbox_read ON teaching_plan_email_outbox FOR SELECT TO app_rls USING(app_plan_staff(school_id) AND (school_id IN(SELECT app_registrar_school_ids()) OR EXISTS(SELECT 1 FROM teaching_plan_review r WHERE r.id=review_id AND r.reviewer_account_id=app_current_account())));
CREATE POLICY teaching_plan_email_outbox_insert ON teaching_plan_email_outbox FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND EXISTS(SELECT 1 FROM teaching_plan_review r WHERE r.id=review_id AND r.reviewer_account_id=app_current_account() AND r.finalized_at IS NOT NULL));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_email_policy
AS RESTRICTIVE FOR ALL TO app_rls USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
CREATE POLICY school_host_restriction ON public.teaching_plan_email_outbox
AS RESTRICTIVE FOR ALL TO app_rls USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
REVOKE ALL ON FUNCTION app_plan_email_policy_guard(),app_plan_email_outbox_guard() FROM PUBLIC;

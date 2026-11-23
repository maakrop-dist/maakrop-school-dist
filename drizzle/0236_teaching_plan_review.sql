ALTER TYPE notification_event_type ADD VALUE IF NOT EXISTS 'teaching_plan_submitted';
--> statement-breakpoint
ALTER TYPE notification_event_type ADD VALUE IF NOT EXISTS 'teaching_plan_reviewed';
--> statement-breakpoint
CREATE TABLE teaching_plan (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id), owner_account_id uuid NOT NULL REFERENCES account(id),
draft jsonb NOT NULL, status text NOT NULL DEFAULT 'draft', revision integer NOT NULL DEFAULT 1,
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_school_uq UNIQUE(id,school_id),
CONSTRAINT teaching_plan_status_ck CHECK(status IN ('draft','submitted','changes_requested','completed'))
);
--> statement-breakpoint
CREATE INDEX teaching_plan_inbox_idx ON teaching_plan(school_id,status,updated_at,id);
--> statement-breakpoint
CREATE TABLE teaching_plan_version (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL, plan_id uuid NOT NULL, version_no integer NOT NULL,
snapshot jsonb NOT NULL, submitted_by uuid NOT NULL REFERENCES account(id), submitted_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_version_parent_fk FOREIGN KEY(plan_id,school_id) REFERENCES teaching_plan(id,school_id),
CONSTRAINT teaching_plan_version_no_uq UNIQUE(plan_id,version_no), CONSTRAINT teaching_plan_version_school_uq UNIQUE(id,school_id)
);
--> statement-breakpoint
CREATE TABLE teaching_plan_draft (plan_id uuid PRIMARY KEY, school_id uuid NOT NULL, data jsonb NOT NULL,
CONSTRAINT teaching_plan_draft_parent_fk FOREIGN KEY(plan_id,school_id) REFERENCES teaching_plan(id,school_id));
--> statement-breakpoint
CREATE TABLE teaching_plan_file (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL, plan_id uuid NOT NULL, version_id uuid,
filename text NOT NULL, content_type text NOT NULL, size_bytes integer NOT NULL, storage_key text NOT NULL,
digest text, page_count integer, status text NOT NULL DEFAULT 'pending', uploaded_by uuid NOT NULL REFERENCES account(id), expires_at timestamptz NOT NULL,
created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_file_parent_fk FOREIGN KEY(plan_id,school_id) REFERENCES teaching_plan(id,school_id),
CONSTRAINT teaching_plan_file_version_fk FOREIGN KEY(version_id,school_id) REFERENCES teaching_plan_version(id,school_id),
CONSTRAINT teaching_plan_file_key_uq UNIQUE(storage_key), CONSTRAINT teaching_plan_file_size_ck CHECK(size_bytes BETWEEN 1 AND 20971520),
CONSTRAINT teaching_plan_file_state_ck CHECK(status IN ('pending','ready') AND (status <> 'ready' OR (digest IS NOT NULL AND digest ~ '^[0-9a-f]{64}$' AND (content_type <> 'application/pdf' OR (page_count IS NOT NULL AND page_count BETWEEN 1 AND 500)))))
);
--> statement-breakpoint
CREATE INDEX teaching_plan_file_version_idx ON teaching_plan_file(plan_id,version_id);
--> statement-breakpoint
CREATE TABLE teaching_plan_grant (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL REFERENCES school(id),account_id uuid NOT NULL REFERENCES account(id),
scope jsonb NOT NULL,granted_by uuid NOT NULL REFERENCES account(id), revoked_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_grant_scope_ck CHECK(jsonb_typeof(scope)='object')
);
--> statement-breakpoint
CREATE INDEX teaching_plan_grant_actor_idx ON teaching_plan_grant(school_id,account_id,revoked_at);
--> statement-breakpoint
CREATE TABLE teaching_plan_review (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL,version_id uuid NOT NULL,reviewer_account_id uuid NOT NULL REFERENCES account(id),
data jsonb NOT NULL, revision integer NOT NULL DEFAULT 1,finalized_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_review_version_fk FOREIGN KEY(version_id,school_id) REFERENCES teaching_plan_version(id,school_id),
CONSTRAINT teaching_plan_review_actor_uq UNIQUE(version_id,reviewer_account_id)
);
--> statement-breakpoint
CREATE TABLE teaching_plan_event (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL,plan_id uuid NOT NULL,actor_account_id uuid NOT NULL REFERENCES account(id),
action text NOT NULL,payload jsonb NOT NULL DEFAULT '{}',created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_event_parent_fk FOREIGN KEY(plan_id,school_id) REFERENCES teaching_plan(id,school_id)
);
--> statement-breakpoint
CREATE INDEX teaching_plan_event_plan_idx ON teaching_plan_event(plan_id,created_at);
--> statement-breakpoint
CREATE FUNCTION public.app_plan_staff(p_school uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT app_host_allows_school(p_school) AND EXISTS(SELECT 1 FROM account a WHERE a.id=app_current_account() AND a.status='active')
AND (EXISTS(SELECT 1 FROM teacher_membership t WHERE t.school_id=p_school AND t.account_id=app_current_account() AND t.status='active')
OR p_school IN (SELECT app_registrar_school_ids()))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_scope_covers(s jsonb,p_id uuid,p_teacher uuid,contexts jsonb) RETURNS boolean LANGUAGE sql IMMUTABLE SET search_path=public,pg_temp AS $$
SELECT (jsonb_array_length(coalesce(s->'teacherIds','[]'))=0 OR s->'teacherIds' ? p_teacher::text)
AND (jsonb_array_length(coalesce(s->'planIds','[]'))=0 OR s->'planIds' ? p_id::text)
AND (jsonb_array_length(coalesce(contexts,'[]'))>0 OR
(jsonb_array_length(coalesce(s->'learningAreas','[]'))+jsonb_array_length(coalesce(s->'subjectIds','[]'))+
jsonb_array_length(coalesce(s->'classroomIds','[]'))+jsonb_array_length(coalesce(s->'grades','[]')))=0)
AND NOT EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(contexts,'[]')) c WHERE
NOT ((jsonb_array_length(coalesce(s->'learningAreas','[]'))=0 OR coalesce(s->'learningAreas' ? (c->>'learningArea'),false))
AND (jsonb_array_length(coalesce(s->'subjectIds','[]'))=0 OR coalesce(s->'subjectIds' ? (c->>'subjectId'),false))
AND (jsonb_array_length(coalesce(s->'classroomIds','[]'))=0 OR coalesce(s->'classroomIds' ? (c->>'classroomId'),false))
AND (jsonb_array_length(coalesce(s->'grades','[]'))=0 OR EXISTS(SELECT 1 FROM jsonb_array_elements(s->'grades') g
WHERE g->>'educationLevel'=c->>'educationLevel' AND g->>'gradeNumber'=c->>'gradeNumber'))))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_grants_cover(p_school uuid,p_id uuid,p_teacher uuid,contexts jsonb) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT CASE WHEN jsonb_array_length(coalesce(contexts,'[]'))=0 THEN EXISTS(
SELECT 1 FROM teaching_plan_grant g WHERE g.school_id=p_school AND g.account_id=app_current_account() AND g.revoked_at IS NULL
AND app_plan_scope_covers(g.scope,p_id,p_teacher,'[]'))
ELSE NOT EXISTS(SELECT 1 FROM jsonb_array_elements(contexts) c WHERE NOT EXISTS(
SELECT 1 FROM teaching_plan_grant g WHERE g.school_id=p_school AND g.account_id=app_current_account() AND g.revoked_at IS NULL
AND app_plan_scope_covers(g.scope,p_id,p_teacher,jsonb_build_array(c)))) END
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_reviewer(p_plan uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan p WHERE p.id=p_plan AND p.owner_account_id<>app_current_account()
AND p.status<>'draft' AND app_plan_staff(p.school_id) AND (
p.school_id IN (SELECT app_registrar_school_ids()) OR app_plan_grants_cover(p.school_id,p.id,p.teacher_membership_id,
(SELECT v.snapshot->'contexts' FROM teaching_plan_version v WHERE v.plan_id=p.id ORDER BY v.version_no DESC LIMIT 1))))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_reader(p_plan uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan p WHERE p.id=p_plan AND app_plan_staff(p.school_id)
AND (p.owner_account_id=app_current_account() OR app_plan_reviewer(p.id)))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_editable(p_plan uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan p WHERE p.id=p_plan AND app_plan_staff(p.school_id)
AND p.owner_account_id=app_current_account() AND p.status IN ('draft','changes_requested'))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_version_reader(p_version uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_version v JOIN teaching_plan p ON p.id=v.plan_id WHERE v.id=p_version
AND app_plan_reader(p.id) AND (p.owner_account_id=app_current_account() OR p.school_id IN (SELECT app_registrar_school_ids()) OR
app_plan_grants_cover(p.school_id,p.id,p.teacher_membership_id,v.snapshot->'contexts')))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE p teaching_plan; version_row teaching_plan_version; review_row teaching_plan_review;
BEGIN
IF TG_TABLE_NAME='teaching_plan' THEN
IF TG_OP='UPDATE' THEN
IF (NEW.id,NEW.school_id,NEW.teacher_membership_id,NEW.owner_account_id,NEW.created_at) IS DISTINCT FROM
(OLD.id,OLD.school_id,OLD.teacher_membership_id,OLD.owner_account_id,OLD.created_at) THEN RAISE EXCEPTION 'plan_identity_immutable'; END IF;
IF NEW.draft IS DISTINCT FROM OLD.draft AND NOT (app_plan_editable(OLD.id) AND NEW.status='submitted') THEN RAISE EXCEPTION 'plan_not_editable'; END IF;
IF NEW.status IS DISTINCT FROM OLD.status THEN
IF NEW.status='submitted' AND app_plan_editable(OLD.id) THEN
SELECT * INTO version_row FROM teaching_plan_version WHERE plan_id=OLD.id ORDER BY version_no DESC LIMIT 1;
IF version_row.id IS NULL OR version_row.snapshot<>NEW.draft OR EXISTS(SELECT 1 FROM teaching_plan_review WHERE version_id=version_row.id AND finalized_at IS NOT NULL) OR NOT EXISTS(SELECT 1 FROM teaching_plan_file WHERE version_id=version_row.id AND status='ready' AND content_type='application/pdf') THEN RAISE EXCEPTION 'plan_submission_incomplete'; END IF;
ELSIF OLD.status='submitted' AND NEW.status IN ('completed','changes_requested') AND app_plan_reviewer(OLD.id) THEN
SELECT * INTO review_row FROM teaching_plan_review WHERE reviewer_account_id=app_current_account() AND finalized_at IS NOT NULL
AND version_id=(SELECT id FROM teaching_plan_version WHERE plan_id=OLD.id ORDER BY version_no DESC LIMIT 1);
IF review_row.id IS NULL OR (NEW.status='changes_requested')<>(review_row.data->>'outcome'='changes_requested') THEN RAISE EXCEPTION 'plan_decision_invalid'; END IF;
ELSE RAISE EXCEPTION 'plan_transition_invalid'; END IF;
END IF;
NEW.revision:=OLD.revision+1; NEW.updated_at:=now();
END IF;
ELSIF TG_TABLE_NAME='teaching_plan_version' THEN
SELECT * INTO p FROM teaching_plan WHERE id=NEW.plan_id FOR UPDATE;
IF NOT app_plan_editable(p.id) OR NEW.snapshot<>(SELECT data FROM teaching_plan_draft WHERE plan_id=p.id) OR NEW.submitted_by<>app_current_account() OR
NEW.version_no<>(SELECT coalesce(max(version_no),0)+1 FROM teaching_plan_version WHERE plan_id=p.id) THEN RAISE EXCEPTION 'plan_version_invalid'; END IF;
ELSIF TG_TABLE_NAME='teaching_plan_file' THEN
IF TG_OP='UPDATE' THEN
IF (NEW.id,NEW.school_id,NEW.plan_id,NEW.filename,NEW.content_type,NEW.size_bytes,NEW.uploaded_by,NEW.expires_at,NEW.created_at) IS DISTINCT FROM
(OLD.id,OLD.school_id,OLD.plan_id,OLD.filename,OLD.content_type,OLD.size_bytes,OLD.uploaded_by,OLD.expires_at,OLD.created_at) OR OLD.version_id IS NOT NULL THEN RAISE EXCEPTION 'plan_file_immutable'; END IF;
IF OLD.status='ready' AND (NEW.status,NEW.storage_key,NEW.digest,NEW.page_count) IS DISTINCT FROM (OLD.status,OLD.storage_key,OLD.digest,OLD.page_count) THEN RAISE EXCEPTION 'plan_file_immutable'; END IF;
IF NEW.version_id IS NOT NULL AND (NEW.status<>'ready' OR NOT EXISTS(SELECT 1 FROM teaching_plan_version file_version WHERE file_version.id=NEW.version_id AND file_version.plan_id=NEW.plan_id AND file_version.school_id=NEW.school_id AND file_version.version_no=(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=NEW.plan_id)) OR EXISTS(SELECT 1 FROM teaching_plan_review WHERE version_id=NEW.version_id AND finalized_at IS NOT NULL)) THEN RAISE EXCEPTION 'plan_file_version_mismatch'; END IF;
END IF;
ELSIF TG_TABLE_NAME='teaching_plan_review' THEN
SELECT * INTO version_row FROM teaching_plan_version WHERE id=NEW.version_id;
SELECT * INTO p FROM teaching_plan WHERE id=version_row.plan_id FOR UPDATE;
IF p.status<>'submitted' OR version_row.version_no<>(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=p.id) THEN RAISE EXCEPTION 'plan_review_closed'; END IF;
IF TG_OP='UPDATE' THEN
IF OLD.finalized_at IS NOT NULL OR (NEW.id,NEW.school_id,NEW.version_id,NEW.reviewer_account_id,NEW.created_at) IS DISTINCT FROM (OLD.id,OLD.school_id,OLD.version_id,OLD.reviewer_account_id,OLD.created_at) THEN RAISE EXCEPTION 'plan_review_immutable'; END IF;
NEW.revision:=OLD.revision+1; NEW.updated_at:=now();
END IF;
IF NEW.finalized_at IS NOT NULL THEN NEW.finalized_at:=now(); END IF;
IF NEW.finalized_at IS NOT NULL AND (NEW.data->>'outcome' IS NULL OR NEW.data->>'outcome' NOT IN ('passed','passed_with_suggestions','changes_requested','failed') OR
(NEW.data->>'outcome' IN ('changes_requested','failed') AND length(btrim(coalesce(NEW.data->>'improvements','')))=0)) THEN RAISE EXCEPTION 'plan_review_incomplete'; END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_guard BEFORE INSERT OR UPDATE ON teaching_plan FOR EACH ROW EXECUTE FUNCTION app_plan_guard();
--> statement-breakpoint
CREATE TRIGGER teaching_plan_version_guard BEFORE INSERT ON teaching_plan_version FOR EACH ROW EXECUTE FUNCTION app_plan_guard();
--> statement-breakpoint
CREATE TRIGGER teaching_plan_file_guard BEFORE INSERT OR UPDATE ON teaching_plan_file FOR EACH ROW EXECUTE FUNCTION app_plan_guard();
--> statement-breakpoint
CREATE TRIGGER teaching_plan_review_guard BEFORE INSERT OR UPDATE ON teaching_plan_review FOR EACH ROW EXECUTE FUNCTION app_plan_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_draft ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_draft FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_version ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_version FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_file ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_file FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_grant ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_grant FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT,INSERT,UPDATE ON teaching_plan_draft,teaching_plan,teaching_plan_file,teaching_plan_grant,teaching_plan_review TO app_rls;
GRANT DELETE ON teaching_plan_file TO app_rls;
GRANT SELECT,INSERT ON teaching_plan_version,teaching_plan_event TO app_rls;
GRANT SELECT,INSERT,UPDATE,DELETE ON teaching_plan_draft,teaching_plan,teaching_plan_version,teaching_plan_file,teaching_plan_grant,teaching_plan_review,teaching_plan_event TO maakrop_service;
--> statement-breakpoint
CREATE POLICY teaching_plan_read ON teaching_plan FOR SELECT TO app_rls USING((owner_account_id=app_current_account() AND app_plan_staff(school_id)) OR app_plan_reviewer(id));
CREATE POLICY teaching_plan_insert ON teaching_plan FOR INSERT TO app_rls WITH CHECK(owner_account_id=app_current_account() AND status='draft' AND app_plan_staff(school_id)
AND EXISTS(SELECT 1 FROM teacher_membership t WHERE t.id=teacher_membership_id AND t.school_id=teaching_plan.school_id AND t.account_id=app_current_account() AND t.status='active'));
CREATE POLICY teaching_plan_update ON teaching_plan FOR UPDATE TO app_rls USING(app_plan_editable(id) OR app_plan_reviewer(id)) WITH CHECK(app_plan_reader(id));
CREATE POLICY teaching_plan_draft_read ON teaching_plan_draft FOR SELECT TO app_rls USING(EXISTS(SELECT 1 FROM teaching_plan p WHERE p.id=plan_id AND p.owner_account_id=app_current_account()));
CREATE POLICY teaching_plan_draft_insert ON teaching_plan_draft FOR INSERT TO app_rls WITH CHECK(app_plan_editable(plan_id));
CREATE POLICY teaching_plan_draft_update ON teaching_plan_draft FOR UPDATE TO app_rls USING(app_plan_editable(plan_id)) WITH CHECK(app_plan_editable(plan_id));
CREATE POLICY teaching_plan_version_read ON teaching_plan_version FOR SELECT TO app_rls USING(app_plan_version_reader(id));
CREATE POLICY teaching_plan_version_insert ON teaching_plan_version FOR INSERT TO app_rls WITH CHECK(app_plan_editable(plan_id) AND submitted_by=app_current_account());
CREATE POLICY teaching_plan_file_read ON teaching_plan_file FOR SELECT TO app_rls USING((version_id IS NOT NULL AND app_plan_version_reader(version_id)) OR (version_id IS NULL AND app_plan_editable(plan_id)));
CREATE POLICY teaching_plan_file_insert ON teaching_plan_file FOR INSERT TO app_rls WITH CHECK(app_plan_editable(plan_id) AND uploaded_by=app_current_account() AND version_id IS NULL AND status='pending');
CREATE POLICY teaching_plan_file_update ON teaching_plan_file FOR UPDATE TO app_rls USING(app_plan_editable(plan_id) AND version_id IS NULL AND uploaded_by=app_current_account()) WITH CHECK(app_plan_editable(plan_id) AND uploaded_by=app_current_account());
CREATE POLICY teaching_plan_file_delete ON teaching_plan_file FOR DELETE TO app_rls USING(app_plan_editable(plan_id) AND version_id IS NULL AND uploaded_by=app_current_account());
CREATE POLICY teaching_plan_grant_read ON teaching_plan_grant FOR SELECT TO app_rls USING(app_plan_staff(school_id) AND (account_id=app_current_account() OR school_id IN (SELECT app_registrar_school_ids())));
CREATE POLICY teaching_plan_grant_insert ON teaching_plan_grant FOR INSERT TO app_rls WITH CHECK(school_id IN (SELECT app_registrar_school_ids()) AND granted_by=app_current_account()
AND (EXISTS(SELECT 1 FROM teacher_membership t WHERE t.school_id=teaching_plan_grant.school_id AND t.account_id=teaching_plan_grant.account_id AND t.status='active') OR EXISTS(SELECT 1 FROM registrar_membership r WHERE r.school_id=teaching_plan_grant.school_id AND r.account_id=teaching_plan_grant.account_id AND r.status='active')));
CREATE POLICY teaching_plan_grant_update ON teaching_plan_grant FOR UPDATE TO app_rls USING(school_id IN (SELECT app_registrar_school_ids())) WITH CHECK(school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_review_read ON teaching_plan_review FOR SELECT TO app_rls USING(app_plan_version_reader(version_id) AND (finalized_at IS NOT NULL OR reviewer_account_id=app_current_account()));
CREATE POLICY teaching_plan_review_insert ON teaching_plan_review FOR INSERT TO app_rls WITH CHECK(reviewer_account_id=app_current_account() AND EXISTS(SELECT 1 FROM teaching_plan_version v WHERE v.id=version_id AND app_plan_reviewer(v.plan_id)));
CREATE POLICY teaching_plan_review_update ON teaching_plan_review FOR UPDATE TO app_rls USING(finalized_at IS NULL AND reviewer_account_id=app_current_account() AND EXISTS(SELECT 1 FROM teaching_plan_version v WHERE v.id=version_id AND app_plan_reviewer(v.plan_id))) WITH CHECK(reviewer_account_id=app_current_account());
CREATE POLICY teaching_plan_event_read ON teaching_plan_event FOR SELECT TO app_rls USING(app_plan_reader(plan_id) AND
CASE WHEN payload ? 'versionId' THEN CASE WHEN jsonb_typeof(payload->'versionId')='string' AND payload->>'versionId' ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
THEN app_plan_version_reader((payload->>'versionId')::uuid) ELSE false END ELSE true END);
CREATE POLICY teaching_plan_event_insert ON teaching_plan_event FOR INSERT TO app_rls WITH CHECK(actor_account_id=app_current_account() AND app_plan_reader(plan_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_draft
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_version
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_file
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_grant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_review
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_grants_cover(uuid,uuid,uuid,jsonb),app_plan_staff(uuid),app_plan_scope_covers(jsonb,uuid,uuid,jsonb),app_plan_reviewer(uuid),app_plan_reader(uuid),app_plan_editable(uuid),app_plan_version_reader(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_grants_cover(uuid,uuid,uuid,jsonb),app_plan_staff(uuid),app_plan_scope_covers(jsonb,uuid,uuid,jsonb),app_plan_reviewer(uuid),app_plan_reader(uuid),app_plan_editable(uuid),app_plan_version_reader(uuid) TO app_rls,maakrop_service;

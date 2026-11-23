CREATE TABLE teaching_plan_review_route (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL, version_id uuid NOT NULL,
definition jsonb NOT NULL, revision integer NOT NULL DEFAULT 1, source_version_id uuid,
created_by uuid NOT NULL REFERENCES account(id), created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_review_route_version_uq UNIQUE(version_id),
CONSTRAINT teaching_plan_review_route_identity_uq UNIQUE(id,version_id,school_id),
CONSTRAINT teaching_plan_review_route_version_fk FOREIGN KEY(version_id,school_id) REFERENCES teaching_plan_version(id,school_id),
CONSTRAINT teaching_plan_review_route_source_fk FOREIGN KEY(source_version_id,school_id) REFERENCES teaching_plan_version(id,school_id)
);
--> statement-breakpoint
CREATE TABLE teaching_plan_review_task (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL, version_id uuid NOT NULL,route_id uuid NOT NULL,stage_id uuid NOT NULL,
reviewer_account_id uuid NOT NULL REFERENCES account(id),assigned_by uuid NOT NULL REFERENCES account(id),revoked_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_review_task_route_fk FOREIGN KEY(route_id,version_id,school_id) REFERENCES teaching_plan_review_route(id,version_id,school_id),
CONSTRAINT teaching_plan_review_task_identity_uq UNIQUE(id,version_id,school_id,reviewer_account_id)
);
--> statement-breakpoint
CREATE UNIQUE INDEX teaching_plan_review_task_active_uq ON teaching_plan_review_task(route_id,stage_id,reviewer_account_id) WHERE revoked_at IS NULL;
CREATE INDEX teaching_plan_review_task_actor_idx ON teaching_plan_review_task(school_id,reviewer_account_id,revoked_at);
CREATE INDEX teaching_plan_review_task_stage_idx ON teaching_plan_review_task(version_id,stage_id,revoked_at);
--> statement-breakpoint
ALTER TABLE teaching_plan_review ADD COLUMN task_id uuid;
ALTER TABLE teaching_plan_review DROP CONSTRAINT teaching_plan_review_actor_uq;
CREATE UNIQUE INDEX teaching_plan_review_actor_legacy_uq ON teaching_plan_review(version_id,reviewer_account_id) WHERE task_id IS NULL;
ALTER TABLE teaching_plan_review ADD CONSTRAINT teaching_plan_review_task_uq UNIQUE(task_id);
CREATE INDEX teaching_plan_review_version_idx ON teaching_plan_review(version_id);
ALTER TABLE teaching_plan_review ADD CONSTRAINT teaching_plan_review_task_fk FOREIGN KEY(task_id,version_id,school_id,reviewer_account_id) REFERENCES teaching_plan_review_task(id,version_id,school_id,reviewer_account_id);
--> statement-breakpoint
CREATE FUNCTION public.app_plan_task_access(p_version uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_review_task t JOIN teaching_plan_version v ON v.id=t.version_id JOIN teaching_plan p ON p.id=v.plan_id
WHERE t.version_id=p_version AND t.reviewer_account_id=app_current_account() AND t.revoked_at IS NULL
AND p.owner_account_id<>app_current_account() AND app_plan_staff(p.school_id))
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_reviewer(p_plan uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan p WHERE p.id=p_plan AND p.owner_account_id<>app_current_account()
AND p.status<>'draft' AND app_plan_staff(p.school_id) AND (
p.school_id IN (SELECT app_registrar_school_ids()) OR app_plan_grants_cover(p.school_id,p.id,p.teacher_membership_id,
(SELECT v.snapshot->'contexts' FROM teaching_plan_version v WHERE v.plan_id=p.id ORDER BY v.version_no DESC LIMIT 1)) OR
app_plan_task_access((SELECT v.id FROM teaching_plan_version v WHERE v.plan_id=p.id ORDER BY v.version_no DESC LIMIT 1))))
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_version_reader(p_version uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_version v JOIN teaching_plan p ON p.id=v.plan_id WHERE v.id=p_version
AND app_plan_staff(p.school_id) AND (p.owner_account_id=app_current_account() OR p.school_id IN (SELECT app_registrar_school_ids()) OR
(app_plan_reader(p.id) AND app_plan_grants_cover(p.school_id,p.id,p.teacher_membership_id,v.snapshot->'contexts')) OR app_plan_task_access(v.id)))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_route_state(p_version uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE definition jsonb; stage jsonb; result jsonb='[]'; active_count integer; completed integer; negative text;
blocked boolean=false; current_stage uuid; decision text; state text;
BEGIN
IF NOT app_plan_version_reader(p_version) THEN RETURN NULL; END IF;
SELECT r.definition INTO definition FROM teaching_plan_review_route r WHERE r.version_id=p_version;
IF definition IS NULL THEN RETURN NULL; END IF;
FOR stage IN SELECT value FROM jsonb_array_elements(definition->'stages') LOOP
SELECT count(*),count(r.finalized_at)
INTO active_count,completed FROM teaching_plan_review_task t LEFT JOIN teaching_plan_review r ON r.task_id=t.id AND r.finalized_at IS NOT NULL
WHERE t.version_id=p_version AND t.stage_id=(stage->>'id')::uuid AND t.revoked_at IS NULL;
SELECT r.data->>'outcome' INTO negative FROM teaching_plan_review_task t JOIN teaching_plan_review r ON r.task_id=t.id
WHERE t.version_id=p_version AND t.stage_id=(stage->>'id')::uuid AND t.revoked_at IS NULL AND r.finalized_at IS NOT NULL
AND r.data->>'outcome' IN ('changes_requested','failed') ORDER BY r.finalized_at,r.id LIMIT 1;
IF blocked THEN state='waiting';
ELSIF negative IS NOT NULL THEN state='closed';decision=negative;blocked=true;
ELSIF active_count<>(stage->>'slots')::integer THEN state='unassigned';current_stage=(stage->>'id')::uuid;blocked=true;
ELSIF completed>=(stage->>'requiredReviews')::integer THEN state='passed';
ELSE state='active';current_stage=(stage->>'id')::uuid;blocked=true; END IF;
result=result||jsonb_build_array(jsonb_build_object('id',stage->>'id','status',state,'completed',completed,'required',(stage->>'requiredReviews')::integer));
END LOOP;
IF NOT blocked THEN
IF EXISTS(SELECT 1 FROM teaching_plan_review r JOIN teaching_plan_review_task t ON t.id=r.task_id WHERE t.version_id=p_version AND t.revoked_at IS NULL AND r.finalized_at IS NOT NULL AND r.data->>'outcome'='passed_with_suggestions') THEN decision='passed_with_suggestions'; ELSE decision='passed'; END IF;
END IF;
RETURN jsonb_build_object('currentStageId',current_stage,'outcome',decision,'stages',result);
END $$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_route_started(p_version uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT app_plan_version_reader(p_version) AND EXISTS(SELECT 1 FROM teaching_plan_review WHERE version_id=p_version)
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_task_writable(p_task uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_review_task t JOIN teaching_plan_version v ON v.id=t.version_id JOIN teaching_plan p ON p.id=v.plan_id
WHERE t.id=p_task AND t.reviewer_account_id=app_current_account() AND t.revoked_at IS NULL AND app_plan_task_access(v.id)
AND p.status='submitted' AND v.version_no=(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=p.id)
AND app_plan_route_state(v.id)->>'outcome' IS NULL AND EXISTS(SELECT 1 FROM jsonb_array_elements(app_plan_route_state(v.id)->'stages') s WHERE s->>'id'=t.stage_id::text AND s->>'status'='active'))
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_route_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE p teaching_plan; v teaching_plan_version; stage jsonb; stage_ids uuid[]='{}'; total integer=0; route teaching_plan_review_route;
inherited boolean=pg_trigger_depth()>1 AND current_user=(SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid='public.app_plan_copy_route()'::regprocedure);
BEGIN
SELECT * INTO v FROM teaching_plan_version WHERE id=NEW.version_id;
SELECT * INTO p FROM teaching_plan WHERE id=v.plan_id FOR UPDATE;
IF NOT inherited AND (NOT app_plan_staff(p.school_id) OR p.school_id NOT IN (SELECT app_registrar_school_ids()) OR p.status<>'submitted' OR v.version_no<>(SELECT max(version_no) FROM teaching_plan_version WHERE plan_id=p.id)) THEN RAISE EXCEPTION 'plan_route_forbidden'; END IF;
IF TG_TABLE_NAME='teaching_plan_review_route' THEN
IF TG_OP='UPDATE' THEN
IF (NEW.id,NEW.school_id,NEW.version_id,NEW.created_by,NEW.source_version_id,NEW.created_at) IS DISTINCT FROM (OLD.id,OLD.school_id,OLD.version_id,OLD.created_by,OLD.source_version_id,OLD.created_at) THEN RAISE EXCEPTION 'plan_route_immutable'; END IF;
IF NEW.definition IS DISTINCT FROM OLD.definition AND app_plan_route_started(NEW.version_id) THEN RAISE EXCEPTION 'plan_route_started'; END IF;
NEW.revision=OLD.revision+1;NEW.updated_at=now();
ELSE
IF NOT inherited AND (NEW.created_by<>app_current_account() OR NEW.source_version_id IS NOT NULL OR app_plan_route_started(NEW.version_id)) THEN RAISE EXCEPTION 'plan_route_started'; END IF;
NEW.revision=1;
END IF;
IF jsonb_typeof(NEW.definition) IS DISTINCT FROM 'object' OR octet_length(NEW.definition::text)>30000 OR jsonb_typeof(NEW.definition->'stages') IS DISTINCT FROM 'array' OR jsonb_array_length(NEW.definition->'stages') NOT BETWEEN 1 AND 10 THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
IF (SELECT count(*) FROM jsonb_object_keys(NEW.definition))<>1 THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
FOR stage IN SELECT value FROM jsonb_array_elements(NEW.definition->'stages') LOOP
IF jsonb_typeof(stage) IS DISTINCT FROM 'object' OR NOT stage ?& ARRAY['id','label','mode','slots','requiredReviews'] OR
length(btrim(stage->>'label')) NOT BETWEEN 1 AND 120 OR stage->>'mode' NOT IN ('all','quorum') OR
stage->>'slots' !~ '^[0-9]+$' OR stage->>'requiredReviews' !~ '^[0-9]+$' THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
IF (SELECT count(*) FROM jsonb_object_keys(stage))<>5 THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
IF jsonb_typeof(stage->'id') IS DISTINCT FROM 'string' OR jsonb_typeof(stage->'label') IS DISTINCT FROM 'string' OR jsonb_typeof(stage->'mode') IS DISTINCT FROM 'string' OR jsonb_typeof(stage->'slots') IS DISTINCT FROM 'number' OR jsonb_typeof(stage->'requiredReviews') IS DISTINCT FROM 'number' THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
IF (stage->>'id')::uuid=ANY(stage_ids) OR (stage->>'slots')::integer NOT BETWEEN 1 AND 30 OR (stage->>'requiredReviews')::integer NOT BETWEEN 1 AND (stage->>'slots')::integer OR
(stage->>'mode'='all' AND stage->>'requiredReviews'<>stage->>'slots') THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
stage_ids=array_append(stage_ids,(stage->>'id')::uuid);total=total+(stage->>'slots')::integer;
END LOOP;
IF total>100 OR EXISTS(SELECT 1 FROM teaching_plan_review_task t WHERE t.route_id=NEW.id AND t.revoked_at IS NULL AND NOT t.stage_id=ANY(stage_ids)) THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
IF TG_OP='INSERT' OR NEW.definition IS DISTINCT FROM OLD.definition THEN
INSERT INTO teaching_plan_event(school_id,plan_id,actor_account_id,action,payload) VALUES(NEW.school_id,p.id,app_current_account(),'review_route_defined',jsonb_build_object('versionId',NEW.version_id,'routeId',NEW.id,'definition',NEW.definition));
END IF;
ELSE
SELECT * INTO route FROM teaching_plan_review_route WHERE id=NEW.route_id;
SELECT value INTO stage FROM jsonb_array_elements(route.definition->'stages') WHERE value->>'id'=NEW.stage_id::text;
IF stage IS NULL OR NEW.school_id<>route.school_id OR NEW.version_id<>route.version_id THEN RAISE EXCEPTION 'plan_task_invalid'; END IF;
IF TG_OP='UPDATE' THEN
IF OLD.revoked_at IS NOT NULL OR NEW.revoked_at IS NULL OR (NEW.id,NEW.school_id,NEW.version_id,NEW.route_id,NEW.stage_id,NEW.reviewer_account_id,NEW.assigned_by,NEW.created_at) IS DISTINCT FROM (OLD.id,OLD.school_id,OLD.version_id,OLD.route_id,OLD.stage_id,OLD.reviewer_account_id,OLD.assigned_by,OLD.created_at) OR EXISTS(SELECT 1 FROM teaching_plan_review WHERE task_id=OLD.id AND finalized_at IS NOT NULL) THEN RAISE EXCEPTION 'plan_task_immutable'; END IF;
NEW.revoked_at=now();NEW.updated_at=now();
ELSE
IF NEW.revoked_at IS NOT NULL OR (NOT inherited AND NEW.assigned_by<>app_current_account()) OR NEW.reviewer_account_id=p.owner_account_id THEN RAISE EXCEPTION 'plan_task_invalid'; END IF;
IF NOT inherited AND NOT EXISTS(SELECT 1 FROM account a WHERE a.id=NEW.reviewer_account_id AND a.status='active' AND
(EXISTS(SELECT 1 FROM teacher_membership m WHERE m.school_id=NEW.school_id AND m.account_id=a.id AND m.status='active') OR EXISTS(SELECT 1 FROM registrar_membership m WHERE m.school_id=NEW.school_id AND m.account_id=a.id AND m.status='active'))) THEN RAISE EXCEPTION 'plan_task_invalid'; END IF;
IF (SELECT count(*) FROM teaching_plan_review_task WHERE route_id=NEW.route_id AND stage_id=NEW.stage_id AND revoked_at IS NULL)>=(stage->>'slots')::integer THEN RAISE EXCEPTION 'plan_task_full'; END IF;
END IF;
IF NOT inherited AND (app_plan_route_state(NEW.version_id)->>'outcome' IS NOT NULL OR EXISTS(SELECT 1 FROM jsonb_array_elements(app_plan_route_state(NEW.version_id)->'stages') s WHERE s->>'id'=NEW.stage_id::text AND s->>'status' IN ('passed','closed'))) THEN RAISE EXCEPTION 'plan_task_closed'; END IF;
UPDATE teaching_plan_review_route SET updated_at=now() WHERE id=NEW.route_id;
INSERT INTO teaching_plan_event(school_id,plan_id,actor_account_id,action,payload) VALUES(NEW.school_id,p.id,app_current_account(),CASE WHEN TG_OP='UPDATE' THEN 'reviewer_revoked' ELSE 'reviewer_assigned' END,jsonb_build_object('versionId',NEW.version_id,'taskId',NEW.id,'stageId',NEW.stage_id,'reviewerAccountId',NEW.reviewer_account_id));
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_review_route_guard BEFORE INSERT OR UPDATE ON teaching_plan_review_route FOR EACH ROW EXECUTE FUNCTION app_plan_route_guard();
CREATE TRIGGER teaching_plan_review_task_guard BEFORE INSERT OR UPDATE ON teaching_plan_review_task FOR EACH ROW EXECUTE FUNCTION app_plan_route_guard();
--> statement-breakpoint
CREATE FUNCTION public.app_plan_review_task_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE routed boolean;
BEGIN
IF TG_OP='UPDATE' AND NEW.task_id IS DISTINCT FROM OLD.task_id THEN RAISE EXCEPTION 'plan_review_immutable'; END IF;
SELECT EXISTS(SELECT 1 FROM teaching_plan_review_route WHERE version_id=NEW.version_id) INTO routed;
IF routed AND (NEW.task_id IS NULL OR NOT app_plan_task_writable(NEW.task_id)) THEN RAISE EXCEPTION 'plan_task_not_current'; END IF;
IF NOT routed AND NEW.task_id IS NOT NULL THEN RAISE EXCEPTION 'plan_task_invalid'; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_review_task_check BEFORE INSERT OR UPDATE ON teaching_plan_review FOR EACH ROW EXECUTE FUNCTION app_plan_review_task_guard();
--> statement-breakpoint
CREATE FUNCTION public.app_plan_copy_route() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE previous teaching_plan_version; source teaching_plan_review_route; new_route_id uuid=uuidv7();
BEGIN
SELECT * INTO previous FROM teaching_plan_version WHERE plan_id=NEW.plan_id AND version_no<NEW.version_no ORDER BY version_no DESC LIMIT 1;
SELECT * INTO source FROM teaching_plan_review_route WHERE version_id=previous.id;
IF source.id IS NULL THEN RETURN NEW; END IF;
INSERT INTO teaching_plan_review_route(id,school_id,version_id,definition,source_version_id,created_by) VALUES(new_route_id,NEW.school_id,NEW.id,source.definition,previous.id,source.created_by);
IF (NEW.snapshot->'contexts',NEW.snapshot->'kind',NEW.snapshot->'termId') IS NOT DISTINCT FROM (previous.snapshot->'contexts',previous.snapshot->'kind',previous.snapshot->'termId') THEN
INSERT INTO teaching_plan_review_task(school_id,version_id,route_id,stage_id,reviewer_account_id,assigned_by)
SELECT NEW.school_id,NEW.id,new_route_id,stage_id,reviewer_account_id,assigned_by FROM teaching_plan_review_task WHERE route_id=source.id AND revoked_at IS NULL;
END IF;
INSERT INTO teaching_plan_event(school_id,plan_id,actor_account_id,action,payload) VALUES(NEW.school_id,NEW.plan_id,app_current_account(),'review_route_carried',jsonb_build_object('versionId',NEW.id,'sourceVersionId',previous.id));
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_version_copy_route AFTER INSERT ON teaching_plan_version FOR EACH ROW EXECUTE FUNCTION app_plan_copy_route();
--> statement-breakpoint
ALTER TABLE teaching_plan_review_route ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review_route FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review_task ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_review_task FORCE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_review_route,teaching_plan_review_task TO app_rls;
GRANT SELECT,INSERT,UPDATE,DELETE ON teaching_plan_review_route,teaching_plan_review_task TO maakrop_service;
--> statement-breakpoint
CREATE POLICY teaching_plan_review_route_read ON teaching_plan_review_route FOR SELECT TO app_rls USING(app_plan_version_reader(version_id));
CREATE POLICY teaching_plan_review_route_insert ON teaching_plan_review_route FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()) AND created_by=app_current_account());
CREATE POLICY teaching_plan_review_route_update ON teaching_plan_review_route FOR UPDATE TO app_rls USING(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_review_task_read ON teaching_plan_review_task FOR SELECT TO app_rls USING(app_plan_version_reader(version_id));
CREATE POLICY teaching_plan_review_task_insert ON teaching_plan_review_task FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()) AND assigned_by=app_current_account());
CREATE POLICY teaching_plan_review_task_update ON teaching_plan_review_task FOR UPDATE TO app_rls USING(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_review_route
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_review_task
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_task_access(uuid),app_plan_route_state(uuid),app_plan_route_started(uuid),app_plan_task_writable(uuid),app_plan_route_guard(),app_plan_review_task_guard(),app_plan_copy_route() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_task_access(uuid),app_plan_route_state(uuid),app_plan_route_started(uuid),app_plan_task_writable(uuid) TO app_rls,maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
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
IF review_row.id IS NULL THEN RAISE EXCEPTION 'plan_decision_invalid'; END IF;
IF EXISTS(SELECT 1 FROM teaching_plan_review_route WHERE version_id=review_row.version_id) THEN
IF app_plan_route_state(review_row.version_id)->>'outcome' IS NULL OR (NEW.status='changes_requested')<>(app_plan_route_state(review_row.version_id)->>'outcome'='changes_requested') THEN RAISE EXCEPTION 'plan_decision_invalid'; END IF;
ELSIF (NEW.status='changes_requested')<>(review_row.data->>'outcome'='changes_requested') THEN RAISE EXCEPTION 'plan_decision_invalid'; END IF;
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

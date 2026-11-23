CREATE TABLE teaching_plan_policy (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
school_id uuid NOT NULL REFERENCES school(id),
revision integer NOT NULL,
definition jsonb NOT NULL,
created_by uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_policy_revision_uq UNIQUE(school_id,revision),
CONSTRAINT teaching_plan_policy_school_uq UNIQUE(id,school_id)
);
--> statement-breakpoint
ALTER TABLE teaching_plan_version ADD COLUMN policy_id uuid;
ALTER TABLE teaching_plan_version ADD CONSTRAINT teaching_plan_version_policy_fk FOREIGN KEY(policy_id,school_id) REFERENCES teaching_plan_policy(id,school_id);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_policy_valid(d jsonb)
RETURNS boolean
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE k text; v jsonb;
BEGIN
IF jsonb_typeof(d) IS DISTINCT FROM 'object' OR octet_length(d::text)>12000 THEN RETURN false; END IF;
IF (SELECT count(*) FROM jsonb_object_keys(d))<>3 OR NOT d ?& ARRAY['gates','labels','documents'] THEN RETURN false; END IF;
IF jsonb_typeof(d->'gates') IS DISTINCT FROM 'object' OR jsonb_typeof(d->'labels') IS DISTINCT FROM 'object' OR jsonb_typeof(d->'documents') IS DISTINCT FROM 'object' THEN RETURN false; END IF;
IF (SELECT count(*) FROM jsonb_object_keys(d->'gates'))<>2 OR NOT (d->'gates') ?& ARRAY['requestApproval','planAssignment'] OR (SELECT count(*) FROM jsonb_object_keys(d->'labels'))<>4 THEN RETURN false; END IF;
FOR k IN SELECT unnest(ARRAY['requestApproval','planAssignment']) LOOP
IF (d->'gates'->>k) IS NULL OR d->'gates'->>k NOT IN ('off','passed_or_suggestions','passed_only') THEN RETURN false; END IF;
END LOOP;
FOR k IN SELECT unnest(ARRAY['passed','passed_with_suggestions','changes_requested','failed']) LOOP
v=d->'labels'->k;
IF jsonb_typeof(v) IS DISTINCT FROM 'object' OR (SELECT count(*) FROM jsonb_object_keys(v))<>2 OR NOT v ?& ARRAY['th','en'] OR jsonb_typeof(v->'th') IS DISTINCT FROM 'string' OR jsonb_typeof(v->'en') IS DISTINCT FROM 'string' OR length(v->>'th')>80 OR length(v->>'en')>80 THEN RETURN false; END IF;
END LOOP;
v=d->'documents';
IF (SELECT count(*) FROM jsonb_object_keys(v))<>6 OR NOT v ?& ARRAY['kinds','requiredFields','maxFiles','maxFileMb','images','word'] THEN RETURN false; END IF;
IF jsonb_typeof(v->'kinds') IS DISTINCT FROM 'array' OR jsonb_typeof(v->'requiredFields') IS DISTINCT FROM 'array' OR jsonb_typeof(v->'images') IS DISTINCT FROM 'boolean' OR jsonb_typeof(v->'word') IS DISTINCT FROM 'boolean' OR jsonb_typeof(v->'maxFiles') IS DISTINCT FROM 'number' OR jsonb_typeof(v->'maxFileMb') IS DISTINCT FROM 'number' THEN RETURN false; END IF;
IF v->>'maxFiles' !~ '^[0-9]+$' OR v->>'maxFileMb' !~ '^[0-9]+$' OR (v->>'maxFiles')::numeric NOT BETWEEN 1 AND 10 OR (v->>'maxFileMb')::numeric NOT BETWEEN 1 AND 20 OR jsonb_array_length(v->'kinds') NOT BETWEEN 1 AND 6 OR jsonb_array_length(v->'requiredFields')>3 THEN RETURN false; END IF;
IF EXISTS(SELECT 1 FROM jsonb_array_elements_text(v->'kinds') x WHERE x NOT IN ('lesson','plan','unit','subject','term','bundle')) OR EXISTS(SELECT 1 FROM jsonb_array_elements_text(v->'requiredFields') x WHERE x NOT IN ('subject','grade','classroom')) OR (SELECT count(DISTINCT x) FROM jsonb_array_elements_text(v->'kinds') x)<>jsonb_array_length(v->'kinds') OR (SELECT count(DISTINCT x) FROM jsonb_array_elements_text(v->'requiredFields') x)<>jsonb_array_length(v->'requiredFields') THEN RETURN false; END IF;
RETURN true;
EXCEPTION WHEN others THEN RETURN false;
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_policy_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'plan_policy_immutable'; END IF;
IF NOT app_plan_rubric_manager(NEW.school_id) OR NEW.created_by IS DISTINCT FROM app_current_account() OR NOT app_plan_policy_valid(NEW.definition) THEN RAISE EXCEPTION 'plan_policy_invalid'; END IF;
PERFORM 1 FROM school WHERE id=NEW.school_id FOR UPDATE;
IF NEW.revision IS DISTINCT FROM coalesce((SELECT max(revision)+1 FROM teaching_plan_policy WHERE school_id=NEW.school_id),1) THEN RAISE EXCEPTION 'plan_policy_stale'; END IF;
NEW.created_at=now(); RETURN NEW;
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_policy_submission()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE d jsonb; p teaching_plan; c jsonb; n integer; invalid_files boolean; k text;
BEGIN
IF TG_TABLE_NAME='teaching_plan_version' THEN
SELECT * INTO p FROM teaching_plan WHERE id=NEW.plan_id AND school_id=NEW.school_id FOR UPDATE;
ELSE
IF NEW.version_id IS NOT NULL THEN RETURN NEW; END IF;
SELECT * INTO p FROM teaching_plan WHERE id=NEW.plan_id AND school_id=NEW.school_id FOR UPDATE;
END IF;
IF p.id IS NULL OR p.owner_account_id IS DISTINCT FROM app_current_account() OR NOT app_plan_staff(p.school_id) THEN RAISE EXCEPTION 'plan_policy_forbidden'; END IF;
PERFORM 1 FROM school WHERE id=p.school_id FOR SHARE;
IF TG_TABLE_NAME='teaching_plan_version' THEN
SELECT id,definition INTO NEW.policy_id,d FROM teaching_plan_policy WHERE school_id=p.school_id ORDER BY revision DESC LIMIT 1;
ELSE SELECT definition INTO d FROM teaching_plan_policy WHERE school_id=p.school_id ORDER BY revision DESC LIMIT 1; END IF;
IF d IS NULL THEN RETURN NEW; END IF;
IF TG_TABLE_NAME='teaching_plan_file' THEN
SELECT count(*) INTO n FROM teaching_plan_file WHERE plan_id=p.id AND version_id IS NULL;
IF n >= (d->'documents'->>'maxFiles')::integer OR NEW.size_bytes>(d->'documents'->>'maxFileMb')::integer*1048576 OR
(NEW.content_type IN ('image/png','image/jpeg') AND NOT (d->'documents'->>'images')::boolean) OR
(NEW.content_type='application/vnd.openxmlformats-officedocument.wordprocessingml.document' AND NOT (d->'documents'->>'word')::boolean) THEN RAISE EXCEPTION 'plan_policy_documents'; END IF;
ELSE
IF NOT (d->'documents'->'kinds') ? (NEW.snapshot->>'kind') THEN RAISE EXCEPTION 'plan_policy_documents'; END IF;
FOR k IN SELECT jsonb_array_elements_text(d->'documents'->'requiredFields') LOOP
IF jsonb_array_length(NEW.snapshot->'contexts')=0 THEN RAISE EXCEPTION 'plan_policy_documents'; END IF;
FOR c IN SELECT value FROM jsonb_array_elements(NEW.snapshot->'contexts') LOOP
IF (k='subject' AND nullif(c->>'subjectId','') IS NULL) OR (k='classroom' AND nullif(c->>'classroomId','') IS NULL) OR (k='grade' AND (nullif(c->>'educationLevel','') IS NULL OR nullif(c->>'gradeNumber','') IS NULL)) THEN RAISE EXCEPTION 'plan_policy_documents'; END IF;
END LOOP;
END LOOP;
SELECT count(*),coalesce(bool_or(status<>'ready' OR size_bytes>(d->'documents'->>'maxFileMb')::integer*1048576 OR (content_type IN ('image/png','image/jpeg') AND NOT (d->'documents'->>'images')::boolean) OR (content_type='application/vnd.openxmlformats-officedocument.wordprocessingml.document' AND NOT (d->'documents'->>'word')::boolean)),false) INTO n,invalid_files FROM teaching_plan_file WHERE plan_id=p.id AND version_id IS NULL;
IF n>(d->'documents'->>'maxFiles')::integer OR invalid_files THEN RAISE EXCEPTION 'plan_policy_documents'; END IF;
END IF;
RETURN NEW;
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_policy_integration()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE d jsonb; gate text; v uuid; outcome text;
BEGIN
IF TG_TABLE_NAME='teaching_assignment_request' THEN
IF OLD.status<>'pending' OR NEW.status<>'approved' THEN RETURN NEW; END IF;
END IF;
IF NOT app_plan_rubric_manager(NEW.school_id) THEN RAISE EXCEPTION 'plan_policy_forbidden'; END IF;
IF TG_TABLE_NAME='teaching_assignment_request' THEN SELECT version_id INTO v FROM teaching_plan_request_attachment WHERE request_id=NEW.id AND school_id=NEW.school_id;
ELSE v=NEW.version_id; END IF;
IF v IS NOT NULL THEN
IF NOT app_plan_version_reader(v) THEN RAISE EXCEPTION 'plan_policy_gate'; END IF;
PERFORM 1 FROM teaching_plan p JOIN teaching_plan_version ver ON ver.plan_id=p.id AND ver.school_id=p.school_id WHERE ver.id=v AND p.school_id=NEW.school_id FOR SHARE OF p;
END IF;
PERFORM 1 FROM school WHERE id=NEW.school_id FOR SHARE;
SELECT definition INTO d FROM teaching_plan_policy WHERE school_id=NEW.school_id ORDER BY revision DESC LIMIT 1;
gate=d->'gates'->>CASE WHEN TG_TABLE_NAME='teaching_assignment_request' THEN 'requestApproval' ELSE 'planAssignment' END;
IF gate IS NULL OR gate='off' THEN RETURN NEW; END IF;
IF v IS NULL THEN RAISE EXCEPTION 'plan_policy_gate'; END IF;
IF EXISTS(SELECT 1 FROM teaching_plan_review_route WHERE version_id=v) THEN outcome=app_plan_route_state(v)->>'outcome';
ELSE SELECT data->>'outcome' INTO outcome FROM teaching_plan_review WHERE version_id=v AND finalized_at IS NOT NULL ORDER BY finalized_at DESC,id DESC LIMIT 1; END IF;
IF outcome IS NULL OR (gate='passed_only' AND outcome<>'passed') OR (gate='passed_or_suggestions' AND outcome NOT IN ('passed','passed_with_suggestions')) THEN RAISE EXCEPTION 'plan_policy_gate'; END IF;
RETURN NEW;
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_route_state(p_version uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE definition jsonb; stage jsonb; result jsonb='[]'; active_count integer; completed integer; positives integer; negative text;
blocked boolean=false; current_stage uuid; decision text; state text;
BEGIN
IF NOT app_plan_version_reader(p_version) THEN RETURN NULL; END IF;
SELECT r.definition INTO definition FROM teaching_plan_review_route r WHERE r.version_id=p_version;
IF definition IS NULL THEN RETURN NULL; END IF;
FOR stage IN SELECT value FROM jsonb_array_elements(definition->'stages') LOOP
SELECT count(*),count(r.finalized_at),count(*) FILTER(WHERE r.finalized_at IS NOT NULL AND r.data->>'outcome' IN ('passed','passed_with_suggestions'))
INTO active_count,completed,positives FROM teaching_plan_review_task t LEFT JOIN teaching_plan_review r ON r.task_id=t.id AND r.finalized_at IS NOT NULL
WHERE t.version_id=p_version AND t.stage_id=(stage->>'id')::uuid AND t.revoked_at IS NULL;
SELECT r.data->>'outcome' INTO negative FROM teaching_plan_review_task t JOIN teaching_plan_review r ON r.task_id=t.id
WHERE t.version_id=p_version AND t.stage_id=(stage->>'id')::uuid AND t.revoked_at IS NULL AND r.finalized_at IS NOT NULL
AND r.data->>'outcome' IN ('changes_requested','failed') ORDER BY CASE WHEN coalesce(stage->>'negativePolicy','veto')='threshold' AND r.data->>'outcome'='failed' THEN 0 ELSE 1 END,r.finalized_at,r.id LIMIT 1;
IF blocked THEN state='waiting';
ELSIF negative IS NOT NULL AND coalesce(stage->>'negativePolicy','veto')='veto' THEN state='closed';decision=negative;blocked=true;
ELSIF active_count<>(stage->>'slots')::integer THEN state='unassigned';current_stage=(stage->>'id')::uuid;blocked=true;
ELSIF positives>=(stage->>'requiredReviews')::integer THEN state='passed';
ELSIF positives+(stage->>'slots')::integer-completed<(stage->>'requiredReviews')::integer THEN state='closed';decision=coalesce(negative,'changes_requested');blocked=true;
ELSE state='active';current_stage=(stage->>'id')::uuid;blocked=true; END IF;
result=result||jsonb_build_array(jsonb_build_object('id',stage->>'id','status',state,'completed',completed,'required',(stage->>'requiredReviews')::integer));
END LOOP;
IF NOT blocked THEN
IF EXISTS(SELECT 1 FROM teaching_plan_review r JOIN teaching_plan_review_task t ON t.id=r.task_id WHERE t.version_id=p_version AND t.revoked_at IS NULL AND r.finalized_at IS NOT NULL AND r.data->>'outcome'='passed_with_suggestions') THEN decision='passed_with_suggestions'; ELSE decision='passed'; END IF;
END IF;
RETURN jsonb_build_object('currentStageId',current_stage,'outcome',decision,'stages',result);
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_route_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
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
IF (SELECT count(*) FROM jsonb_object_keys(stage))<>(CASE WHEN stage ? 'negativePolicy' THEN 6 ELSE 5 END) OR (stage ? 'negativePolicy' AND (jsonb_typeof(stage->'negativePolicy') IS DISTINCT FROM 'string' OR stage->>'negativePolicy' NOT IN ('veto','threshold'))) THEN RAISE EXCEPTION 'plan_route_invalid'; END IF;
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
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_route_preset_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE stage jsonb; stage_ids uuid[]='{}'; total integer=0;
BEGIN
IF NOT app_plan_rubric_manager(NEW.school_id) THEN RAISE EXCEPTION 'plan_preset_forbidden'; END IF;
IF TG_OP='UPDATE' THEN
IF (NEW.id,NEW.school_id,NEW.title,NEW.definition,NEW.created_by,NEW.created_at) IS DISTINCT FROM
(OLD.id,OLD.school_id,OLD.title,OLD.definition,OLD.created_by,OLD.created_at) OR
OLD.archived_at IS NOT NULL OR NEW.archived_at IS NULL OR NEW.archived_by IS DISTINCT FROM app_current_account()
THEN RAISE EXCEPTION 'plan_preset_immutable'; END IF;
NEW.archived_at=now(); RETURN NEW;
END IF;
IF NEW.created_by IS DISTINCT FROM app_current_account() OR NEW.archived_by IS NOT NULL OR NEW.archived_at IS NOT NULL OR length(btrim(NEW.title)) NOT BETWEEN 1 AND 200 THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
NEW.created_at=now();
IF jsonb_typeof(NEW.definition) IS DISTINCT FROM 'object' OR octet_length(NEW.definition::text)>30000 OR jsonb_typeof(NEW.definition->'stages') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
IF jsonb_array_length(NEW.definition->'stages') NOT BETWEEN 1 AND 10 OR (SELECT count(*) FROM jsonb_object_keys(NEW.definition))<>1 THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
FOR stage IN SELECT value FROM jsonb_array_elements(NEW.definition->'stages') LOOP
IF jsonb_typeof(stage) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
IF NOT stage ?& ARRAY['id','label','mode','slots','requiredReviews'] OR (SELECT count(*) FROM jsonb_object_keys(stage))<>(CASE WHEN stage ? 'negativePolicy' THEN 6 ELSE 5 END) OR (stage ? 'negativePolicy' AND (jsonb_typeof(stage->'negativePolicy') IS DISTINCT FROM 'string' OR stage->>'negativePolicy' NOT IN ('veto','threshold'))) OR
jsonb_typeof(stage->'id') IS DISTINCT FROM 'string' OR jsonb_typeof(stage->'label') IS DISTINCT FROM 'string' OR
jsonb_typeof(stage->'mode') IS DISTINCT FROM 'string' OR jsonb_typeof(stage->'slots') IS DISTINCT FROM 'number' OR
jsonb_typeof(stage->'requiredReviews') IS DISTINCT FROM 'number' THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
IF length(btrim(stage->>'label')) NOT BETWEEN 1 AND 120 OR stage->>'mode' NOT IN ('all','quorum') OR
stage->>'slots' !~ '^[0-9]+$' OR stage->>'requiredReviews' !~ '^[0-9]+$' THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
IF (stage->>'id')::uuid=ANY(stage_ids) OR (stage->>'slots')::numeric NOT BETWEEN 1 AND 30 OR
(stage->>'requiredReviews')::numeric NOT BETWEEN 1 AND (stage->>'slots')::numeric OR
(stage->>'mode'='all' AND (stage->>'requiredReviews')::numeric<>(stage->>'slots')::numeric) THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
stage_ids=array_append(stage_ids,(stage->>'id')::uuid);total=total+(stage->>'slots')::integer;
END LOOP;
IF total>100 THEN RAISE EXCEPTION 'plan_preset_invalid'; END IF;
RETURN NEW;
END $function$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_policy_guard BEFORE INSERT OR UPDATE OR DELETE ON teaching_plan_policy FOR EACH ROW EXECUTE FUNCTION app_plan_policy_guard();
CREATE TRIGGER teaching_plan_version_policy BEFORE INSERT ON teaching_plan_version FOR EACH ROW EXECUTE FUNCTION app_plan_policy_submission();
CREATE TRIGGER teaching_plan_file_policy BEFORE INSERT ON teaching_plan_file FOR EACH ROW EXECUTE FUNCTION app_plan_policy_submission();
CREATE TRIGGER teaching_plan_request_approval_policy BEFORE UPDATE ON teaching_assignment_request FOR EACH ROW EXECUTE FUNCTION app_plan_policy_integration();
CREATE TRIGGER teaching_plan_assignment_link_policy BEFORE INSERT ON teaching_plan_assignment_link FOR EACH ROW EXECUTE FUNCTION app_plan_policy_integration();
ALTER TABLE teaching_plan_policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_policy FORCE ROW LEVEL SECURITY;
REVOKE ALL ON teaching_plan_policy FROM PUBLIC,app_rls,maakrop_service;
GRANT SELECT,INSERT ON teaching_plan_policy TO app_rls;
CREATE POLICY teaching_plan_policy_read ON teaching_plan_policy FOR SELECT TO app_rls USING(app_plan_staff(school_id));
CREATE POLICY teaching_plan_policy_insert ON teaching_plan_policy FOR INSERT TO app_rls WITH CHECK(app_plan_rubric_manager(school_id) AND created_by=app_current_account());
CREATE POLICY school_host_restriction ON public.teaching_plan_policy
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));
REVOKE ALL ON FUNCTION app_plan_policy_valid(jsonb),app_plan_policy_guard(),app_plan_policy_submission(),app_plan_policy_integration() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_policy_valid(jsonb) TO app_rls;

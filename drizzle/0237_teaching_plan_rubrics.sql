CREATE TABLE "teaching_plan_rubric" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"school_id" uuid NOT NULL,
"title" text NOT NULL,
"revision" integer DEFAULT 1 NOT NULL,
"archived_at" timestamp with time zone,
"created_by" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teaching_plan_rubric_school_uq" UNIQUE("id","school_id")
);
--> statement-breakpoint
CREATE TABLE "teaching_plan_rubric_version" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"school_id" uuid NOT NULL,
"rubric_id" uuid NOT NULL,
"version_no" integer NOT NULL,
"definition" jsonb NOT NULL,
"published_by" uuid NOT NULL,
"published_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teaching_plan_rubric_version_no_uq" UNIQUE("rubric_id","version_no"),
CONSTRAINT "teaching_plan_rubric_version_school_uq" UNIQUE("id","school_id")
);
--> statement-breakpoint
ALTER TABLE "teaching_plan_review" ADD COLUMN "rubric_version_id" uuid;
--> statement-breakpoint
ALTER TABLE "teaching_plan_rubric" ADD CONSTRAINT "teaching_plan_rubric_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_rubric" ADD CONSTRAINT "teaching_plan_rubric_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_rubric_version" ADD CONSTRAINT "teaching_plan_rubric_version_published_by_account_id_fk" FOREIGN KEY ("published_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_rubric_version" ADD CONSTRAINT "teaching_plan_rubric_version_parent_fk" FOREIGN KEY ("rubric_id","school_id") REFERENCES "public"."teaching_plan_rubric"("id","school_id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "teaching_plan_rubric_school_idx" ON "teaching_plan_rubric" USING btree ("school_id","archived_at");
--> statement-breakpoint
ALTER TABLE "teaching_plan_review" ADD CONSTRAINT "teaching_plan_review_rubric_fk" FOREIGN KEY ("rubric_version_id","school_id") REFERENCES "public"."teaching_plan_rubric_version"("id","school_id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "teaching_plan_review_rubric_idx" ON "teaching_plan_review" USING btree ("rubric_version_id");
--> statement-breakpoint
CREATE FUNCTION app_plan_rubric_manager(s uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT app_plan_staff(s) AND s IN (SELECT app_registrar_school_ids())
$$;
--> statement-breakpoint
CREATE FUNCTION app_plan_rubric_for_plan(r uuid,v uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_rubric_version rv JOIN teaching_plan_rubric root ON root.id=rv.rubric_id
JOIN teaching_plan_version pv ON pv.school_id=rv.school_id JOIN teaching_plan p ON p.id=pv.plan_id
WHERE rv.id=r AND pv.id=v AND root.archived_at IS NULL AND rv.version_no=root.revision AND app_plan_staff(rv.school_id)
AND app_plan_reviewer(p.id) AND app_plan_version_reader(pv.id)
AND app_plan_scope_covers(coalesce(rv.definition->'scope','{}'),p.id,p.teacher_membership_id,pv.snapshot->'contexts')
AND (jsonb_array_length(coalesce(rv.definition->'kinds','[]'))=0 OR rv.definition->'kinds' ? (pv.snapshot->>'kind')))
$$;
--> statement-breakpoint
CREATE FUNCTION app_plan_rubric_version_reader(r uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_rubric_version rv WHERE rv.id=r AND app_plan_staff(rv.school_id) AND
(app_plan_rubric_manager(rv.school_id) OR EXISTS(SELECT 1 FROM teaching_plan_review pr WHERE pr.rubric_version_id=rv.id
AND app_plan_version_reader(pr.version_id) AND (pr.finalized_at IS NOT NULL OR pr.reviewer_account_id=app_current_account()))
OR EXISTS(SELECT 1 FROM teaching_plan_version pv WHERE pv.school_id=rv.school_id AND app_plan_rubric_for_plan(rv.id,pv.id))))
$$;
--> statement-breakpoint
CREATE FUNCTION app_plan_rubric_reader(r uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT EXISTS(SELECT 1 FROM teaching_plan_rubric root WHERE root.id=r AND app_plan_staff(root.school_id) AND
(app_plan_rubric_manager(root.school_id) OR EXISTS(SELECT 1 FROM teaching_plan_rubric_version rv WHERE rv.rubric_id=r AND app_plan_rubric_version_reader(rv.id))))
$$;
--> statement-breakpoint
CREATE FUNCTION app_plan_rubric_definition_valid(d jsonb) RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path=public,pg_temp AS $$
DECLARE c jsonb; l jsonb; x jsonb; k text; n integer; ids text[]:='{}'; s jsonb;
BEGIN
IF jsonb_typeof(d) IS DISTINCT FROM 'object' OR octet_length(d::text)>150000 OR
jsonb_typeof(d->'title') IS DISTINCT FROM 'string' OR length(btrim(d->>'title')) NOT BETWEEN 1 AND 200 OR
jsonb_typeof(d->'criteria') IS DISTINCT FROM 'array' OR jsonb_array_length(d->'criteria') NOT BETWEEN 1 AND 100 THEN RETURN false; END IF;
IF d ? 'description' AND (jsonb_typeof(d->'description')<>'string' OR length(btrim(d->>'description'))>2000) THEN RETURN false; END IF;
FOREACH k IN ARRAY ARRAY['requireAllPass','enforcePassForApproval'] LOOP
IF d ? k AND jsonb_typeof(d->k) IS DISTINCT FROM 'boolean' THEN RETURN false; END IF;
END LOOP;
IF d ? 'minimumPercent' AND d->'minimumPercent'<>'null'::jsonb THEN
IF jsonb_typeof(d->'minimumPercent')<>'number' THEN RETURN false; END IF;
IF (d->>'minimumPercent')::numeric NOT BETWEEN 0 AND 100 OR round((d->>'minimumPercent')::numeric,2)<>(d->>'minimumPercent')::numeric THEN RETURN false; END IF;
END IF;
s:=coalesce(d->'scope','{}'); IF jsonb_typeof(s)<>'object' THEN RETURN false; END IF;
FOREACH k IN ARRAY ARRAY['learningAreas','subjectIds','classroomIds','teacherIds','planIds','grades'] LOOP
IF s ? k THEN
IF jsonb_typeof(s->k)<>'array' OR jsonb_array_length(s->k)>(CASE WHEN k IN ('grades','learningAreas') THEN 30 ELSE 100 END) THEN RETURN false; END IF;
FOR x IN SELECT value FROM jsonb_array_elements(s->k) LOOP
IF k='grades' THEN
IF jsonb_typeof(x)<>'object' OR jsonb_typeof(x->'educationLevel') IS DISTINCT FROM 'string' OR
jsonb_typeof(x->'gradeNumber') IS DISTINCT FROM 'number' OR length(x->>'educationLevel')>30 THEN RETURN false; END IF;
IF (x->>'gradeNumber')::numeric NOT BETWEEN 1 AND 12 OR trunc((x->>'gradeNumber')::numeric)<>(x->>'gradeNumber')::numeric THEN RETURN false; END IF;
ELSE
IF jsonb_typeof(x)<>'string' THEN RETURN false; END IF;
IF k='learningAreas' AND length(x#>>'{}')>60 THEN RETURN false; END IF;
IF k<>'learningAreas' AND x#>>'{}' !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN RETURN false; END IF;
END IF;
END LOOP;
END IF;
END LOOP;
IF d ? 'kinds' THEN
IF jsonb_typeof(d->'kinds')<>'array' OR jsonb_array_length(d->'kinds')>6 OR EXISTS(SELECT 1 FROM jsonb_array_elements(d->'kinds') kind WHERE jsonb_typeof(kind)<>'string' OR coalesce(kind#>>'{}','') NOT IN ('lesson','plan','unit','subject','term','bundle')) THEN RETURN false; END IF;
END IF;
FOR c IN SELECT value FROM jsonb_array_elements(d->'criteria') LOOP
IF jsonb_typeof(c)<>'object' OR coalesce(c->>'id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' OR (c->>'id')=ANY(ids) OR
jsonb_typeof(c->'label') IS DISTINCT FROM 'string' OR length(btrim(c->>'label')) NOT BETWEEN 1 AND 200 OR
coalesce(c->>'kind','') NOT IN ('numeric','quality','pass_fail','comment') THEN RETURN false; END IF;
ids:=array_append(ids,c->>'id');
IF c ? 'description' AND (jsonb_typeof(c->'description')<>'string' OR length(btrim(c->>'description'))>2000) THEN RETURN false; END IF;
IF c ? 'required' AND jsonb_typeof(c->'required')<>'boolean' THEN RETURN false; END IF;
IF c->>'kind'<>'comment' THEN
IF jsonb_typeof(c->'weight') IS DISTINCT FROM 'number' THEN RETURN false; END IF;
IF (c->>'weight')::numeric NOT BETWEEN 0.01 AND 100 OR round((c->>'weight')::numeric,2)<>(c->>'weight')::numeric THEN RETURN false; END IF;
END IF;
IF c->>'kind'='numeric' THEN
IF jsonb_typeof(c->'maximum') IS DISTINCT FROM 'number' THEN RETURN false; END IF;
IF (c->>'maximum')::numeric NOT BETWEEN 0.01 AND 10000 OR round((c->>'maximum')::numeric,2)<>(c->>'maximum')::numeric THEN RETURN false; END IF;
ELSIF c->>'kind'='quality' THEN
IF jsonb_typeof(c->'levels') IS DISTINCT FROM 'array' OR jsonb_array_length(c->'levels') NOT BETWEEN 4 AND 5 THEN RETURN false; END IF;
n:=0;
FOR l IN SELECT value FROM jsonb_array_elements(c->'levels') LOOP
n:=n+1;
IF jsonb_typeof(l->'value') IS DISTINCT FROM 'number' OR (l->>'value')::numeric<>n OR jsonb_typeof(l->'label') IS DISTINCT FROM 'string' OR length(btrim(l->>'label')) NOT BETWEEN 1 AND 100 THEN RETURN false; END IF;
IF l ? 'description' AND (jsonb_typeof(l->'description')<>'string' OR length(btrim(l->>'description'))>1000) THEN RETURN false; END IF;
END LOOP;
ELSIF c->>'kind'='pass_fail' AND c ? 'mustPass' AND jsonb_typeof(c->'mustPass')<>'boolean' THEN RETURN false;
END IF;
END LOOP;
IF d->>'minimumPercent' IS NOT NULL AND NOT EXISTS(SELECT 1 FROM jsonb_array_elements(d->'criteria') item WHERE item->>'kind'<>'comment') THEN RETURN false; END IF;
RETURN true;
END $$;
--> statement-breakpoint
CREATE FUNCTION app_plan_assessment_result(d jsonb,a jsonb) RETURNS jsonb LANGUAGE plpgsql IMMUTABLE SET search_path=public,pg_temp AS $$
DECLARE c jsonb; answer jsonb; val jsonb; entries jsonb; ids text[]:='{}'; complete boolean:=true; gates boolean:=true;
total numeric:=0; weights numeric:=0; ratio numeric; pct numeric; maximum numeric;
BEGIN
IF NOT app_plan_rubric_definition_valid(d) OR jsonb_typeof(a) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
entries:=coalesce(a->'answers','[]');
IF jsonb_typeof(entries)<>'array' OR jsonb_array_length(entries)>100 THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
FOR answer IN SELECT value FROM jsonb_array_elements(entries) LOOP
IF jsonb_typeof(answer)<>'object' OR (answer->>'criterionId')=ANY(ids) OR NOT EXISTS(SELECT 1 FROM jsonb_array_elements(d->'criteria') item WHERE item->>'id'=answer->>'criterionId') THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
ids:=array_append(ids,answer->>'criterionId');
IF answer ? 'comment' AND (jsonb_typeof(answer->'comment')<>'string' OR length(answer->>'comment')>2000) THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
END LOOP;
FOR c IN SELECT value FROM jsonb_array_elements(d->'criteria') LOOP
SELECT value INTO answer FROM jsonb_array_elements(entries) WHERE value->>'criterionId'=c->>'id';
val:=coalesce(answer->'value','null');
IF coalesce((c->>'required')::boolean,true) AND (CASE WHEN c->>'kind'='comment' THEN length(btrim(coalesce(answer->>'comment','')))=0 ELSE val='null'::jsonb END) THEN complete:=false; END IF;
IF c->>'kind'='comment' THEN
IF val<>'null'::jsonb THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
CONTINUE;
END IF;
IF c->>'kind'='pass_fail' THEN
IF val<>'null'::jsonb AND jsonb_typeof(val)<>'boolean' THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
IF (coalesce((c->>'mustPass')::boolean,false) OR coalesce((d->>'requireAllPass')::boolean,false)) AND val IS DISTINCT FROM 'true'::jsonb THEN gates:=false; END IF;
ratio:=CASE WHEN val='true'::jsonb THEN 1 ELSE 0 END;
ELSE
IF val<>'null'::jsonb THEN
IF jsonb_typeof(val)<>'number' THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
maximum:=CASE WHEN c->>'kind'='quality' THEN jsonb_array_length(c->'levels') ELSE (c->>'maximum')::numeric END;
IF (val#>>'{}')::numeric < (CASE WHEN c->>'kind'='quality' THEN 1 ELSE 0 END) OR (val#>>'{}')::numeric>maximum OR
(c->>'kind'='quality' AND trunc((val#>>'{}')::numeric)<>(val#>>'{}')::numeric) OR round((val#>>'{}')::numeric,2)<>(val#>>'{}')::numeric THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
ratio:=(val#>>'{}')::numeric/maximum;
END IF;
END IF;
IF val<>'null'::jsonb THEN total:=total+ratio*(c->>'weight')::numeric; weights:=weights+(c->>'weight')::numeric; END IF;
END LOOP;
pct:=CASE WHEN weights>0 THEN round(total/weights*100,2) ELSE NULL END;
RETURN jsonb_build_object('complete',complete,'percent',pct,'passes',CASE WHEN complete THEN gates AND (d->>'minimumPercent' IS NULL OR (pct IS NOT NULL AND pct>=(d->>'minimumPercent')::numeric)) ELSE NULL END);
END $$;
--> statement-breakpoint
CREATE FUNCTION app_plan_rubric_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE root teaching_plan_rubric; rv teaching_plan_rubric_version; result jsonb;
BEGIN
IF TG_TABLE_NAME='teaching_plan_rubric' THEN
IF TG_OP='UPDATE' AND ((NEW.id,NEW.school_id,NEW.created_by,NEW.created_at) IS DISTINCT FROM (OLD.id,OLD.school_id,OLD.created_by,OLD.created_at) OR OLD.archived_at IS NOT NULL OR NEW.revision<>OLD.revision+1) THEN RAISE EXCEPTION 'plan_rubric_immutable'; END IF;
ELSIF TG_TABLE_NAME='teaching_plan_rubric_version' THEN
IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'plan_rubric_version_immutable'; END IF;
SELECT * INTO root FROM teaching_plan_rubric WHERE id=NEW.rubric_id FOR UPDATE;
IF NOT FOUND OR root.archived_at IS NOT NULL OR NEW.version_no<>root.revision OR NEW.published_by<>app_current_account() OR NOT app_plan_rubric_definition_valid(NEW.definition) THEN RAISE EXCEPTION 'plan_rubric_invalid'; END IF;
ELSE
IF NEW.rubric_version_id IS NULL THEN
IF NEW.data->'assessment' IS NOT NULL AND NEW.data->'assessment'<>'null'::jsonb THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
ELSE
IF jsonb_typeof(NEW.data->'assessment') IS DISTINCT FROM 'object' OR lower(coalesce(NEW.data->'assessment'->>'rubricVersionId',''))<>NEW.rubric_version_id::text THEN RAISE EXCEPTION 'plan_assessment_invalid'; END IF;
SELECT * INTO rv FROM teaching_plan_rubric_version WHERE id=NEW.rubric_version_id AND school_id=NEW.school_id;
IF NOT FOUND OR (NOT app_plan_rubric_for_plan(rv.id,NEW.version_id) AND NOT (TG_OP='UPDATE' AND OLD.rubric_version_id=NEW.rubric_version_id)) THEN RAISE EXCEPTION 'plan_rubric_unavailable'; END IF;
result:=app_plan_assessment_result(rv.definition,NEW.data->'assessment');
IF NEW.finalized_at IS NOT NULL AND (NOT (result->>'complete')::boolean OR
(coalesce((rv.definition->>'enforcePassForApproval')::boolean,false) AND NEW.data->>'outcome' IN ('passed','passed_with_suggestions') AND NOT (result->>'passes')::boolean)) THEN RAISE EXCEPTION 'plan_assessment_incomplete'; END IF;
END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_rubric_guard BEFORE INSERT OR UPDATE ON teaching_plan_rubric FOR EACH ROW EXECUTE FUNCTION app_plan_rubric_guard();
CREATE TRIGGER teaching_plan_rubric_version_guard BEFORE INSERT OR UPDATE OR DELETE ON teaching_plan_rubric_version FOR EACH ROW EXECUTE FUNCTION app_plan_rubric_guard();
CREATE TRIGGER teaching_plan_review_rubric_guard BEFORE INSERT OR UPDATE ON teaching_plan_review FOR EACH ROW EXECUTE FUNCTION app_plan_rubric_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_rubric ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_rubric FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_rubric_version ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_rubric_version FORCE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_rubric TO app_rls,maakrop_service;
GRANT SELECT,INSERT ON teaching_plan_rubric_version TO app_rls,maakrop_service;
CREATE POLICY teaching_plan_rubric_read ON teaching_plan_rubric FOR SELECT TO app_rls USING(app_plan_rubric_manager(school_id) OR app_plan_rubric_reader(id));
CREATE POLICY teaching_plan_rubric_insert ON teaching_plan_rubric FOR INSERT TO app_rls WITH CHECK(app_plan_rubric_manager(school_id) AND created_by=app_current_account() AND revision=1 AND archived_at IS NULL);
CREATE POLICY teaching_plan_rubric_update ON teaching_plan_rubric FOR UPDATE TO app_rls USING(app_plan_rubric_manager(school_id)) WITH CHECK(app_plan_rubric_manager(school_id));
CREATE POLICY teaching_plan_rubric_version_read ON teaching_plan_rubric_version FOR SELECT TO app_rls USING(app_plan_rubric_manager(school_id) OR app_plan_rubric_version_reader(id));
CREATE POLICY teaching_plan_rubric_version_insert ON teaching_plan_rubric_version FOR INSERT TO app_rls WITH CHECK(app_plan_rubric_manager(school_id) AND published_by=app_current_account());
CREATE POLICY school_host_restriction ON public.teaching_plan_rubric
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_rubric_version
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_rubric_manager(uuid),app_plan_rubric_for_plan(uuid,uuid),app_plan_rubric_version_reader(uuid),app_plan_rubric_reader(uuid),app_plan_rubric_definition_valid(jsonb),app_plan_assessment_result(jsonb,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_rubric_manager(uuid),app_plan_rubric_for_plan(uuid,uuid),app_plan_rubric_version_reader(uuid),app_plan_rubric_reader(uuid),app_plan_rubric_definition_valid(jsonb),app_plan_assessment_result(jsonb,jsonb) TO app_rls,maakrop_service;

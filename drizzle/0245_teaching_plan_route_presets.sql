CREATE TABLE teaching_plan_route_preset (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL,
title text NOT NULL, definition jsonb NOT NULL,
created_by uuid NOT NULL, created_at timestamptz NOT NULL DEFAULT now(),
archived_by uuid, archived_at timestamptz,
CONSTRAINT teaching_plan_route_preset_school_id_school_id_fk FOREIGN KEY(school_id) REFERENCES school(id),
CONSTRAINT teaching_plan_route_preset_created_by_account_id_fk FOREIGN KEY(created_by) REFERENCES account(id),
CONSTRAINT teaching_plan_route_preset_archived_by_account_id_fk FOREIGN KEY(archived_by) REFERENCES account(id)
);
--> statement-breakpoint
CREATE INDEX teaching_plan_route_preset_school_idx ON teaching_plan_route_preset(school_id,archived_at,title,id);
--> statement-breakpoint
CREATE FUNCTION app_plan_route_preset_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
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
IF NOT stage ?& ARRAY['id','label','mode','slots','requiredReviews'] OR (SELECT count(*) FROM jsonb_object_keys(stage))<>5 OR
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
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_route_preset_guard BEFORE INSERT OR UPDATE ON teaching_plan_route_preset FOR EACH ROW EXECUTE FUNCTION app_plan_route_preset_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_route_preset ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_route_preset FORCE ROW LEVEL SECURITY;
REVOKE ALL ON teaching_plan_route_preset FROM PUBLIC,app_rls,maakrop_service;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_route_preset TO app_rls;
CREATE POLICY teaching_plan_route_preset_read ON teaching_plan_route_preset FOR SELECT TO app_rls USING(app_plan_rubric_manager(school_id));
CREATE POLICY teaching_plan_route_preset_insert ON teaching_plan_route_preset FOR INSERT TO app_rls WITH CHECK(app_plan_rubric_manager(school_id) AND created_by=app_current_account());
CREATE POLICY teaching_plan_route_preset_update ON teaching_plan_route_preset FOR UPDATE TO app_rls USING(app_plan_rubric_manager(school_id)) WITH CHECK(app_plan_rubric_manager(school_id));
CREATE POLICY school_host_restriction ON public.teaching_plan_route_preset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_route_preset_guard() FROM PUBLIC;

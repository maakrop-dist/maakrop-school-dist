CREATE OR REPLACE FUNCTION public.app_plan_cycle_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE c teaching_plan_cycle; fields jsonb; kinds jsonb;
BEGIN
IF TG_TABLE_NAME='teaching_plan_cycle' THEN
IF TG_OP='INSERT' THEN
NEW.creation_xid:=pg_current_xact_id()::text::bigint;
IF NEW.created_by<>app_current_account() OR NOT app_plan_staff(NEW.school_id) OR NEW.school_id NOT IN (SELECT app_registrar_school_ids()) OR NEW.closed_at IS NOT NULL THEN RAISE EXCEPTION 'cycle_forbidden'; END IF;
IF length(btrim(NEW.title)) NOT BETWEEN 1 AND 200 OR jsonb_typeof(NEW.requirements) IS DISTINCT FROM 'object' OR
(NEW.requirements - ARRAY['termId','kinds','requiredFields','instructions'])<>'{}' OR NOT (NEW.requirements ?& ARRAY['termId','kinds','requiredFields','instructions']) OR
jsonb_typeof(NEW.requirements->'instructions') IS DISTINCT FROM 'string' OR length(NEW.requirements->>'instructions')>4000 OR
jsonb_typeof(NEW.requirements->'kinds') IS DISTINCT FROM 'array' OR jsonb_typeof(NEW.requirements->'requiredFields') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'cycle_invalid'; END IF;
kinds:=NEW.requirements->'kinds'; fields:=NEW.requirements->'requiredFields';
IF jsonb_array_length(kinds) NOT BETWEEN 1 AND 6 OR jsonb_array_length(fields)>3 OR
EXISTS(SELECT 1 FROM jsonb_array_elements(kinds) k WHERE jsonb_typeof(k)<>'string' OR k#>>'{}' NOT IN ('lesson','plan','unit','subject','term','bundle')) OR
EXISTS(SELECT 1 FROM jsonb_array_elements(fields) f WHERE jsonb_typeof(f)<>'string' OR f#>>'{}' NOT IN ('subject','grade','classroom')) OR
(SELECT count(DISTINCT k) FROM jsonb_array_elements(kinds) k)<>jsonb_array_length(kinds) OR
(SELECT count(DISTINCT f) FROM jsonb_array_elements(fields) f)<>jsonb_array_length(fields) THEN RAISE EXCEPTION 'cycle_invalid'; END IF;
IF NEW.requirements->'termId'<>'null'::jsonb AND NOT EXISTS(SELECT 1 FROM academic_term t WHERE t.school_id=NEW.school_id AND t.id::text=NEW.requirements->>'termId') THEN RAISE EXCEPTION 'cycle_term_invalid'; END IF;
ELSE
IF (NEW.id,NEW.school_id,NEW.title,NEW.requirements,NEW.creation_xid,NEW.due_date,NEW.created_by,NEW.created_at) IS DISTINCT FROM (OLD.id,OLD.school_id,OLD.title,OLD.requirements,OLD.creation_xid,OLD.due_date,OLD.created_by,OLD.created_at) OR OLD.closed_at IS NOT NULL OR NEW.closed_at IS NULL THEN RAISE EXCEPTION 'cycle_immutable'; END IF;
NEW.closed_at:=now(); NEW.updated_at:=now();
END IF;
ELSE
IF TG_OP='INSERT' THEN
SELECT * INTO c FROM teaching_plan_cycle WHERE id=NEW.cycle_id AND school_id=NEW.school_id FOR UPDATE;
IF c.creation_xid IS DISTINCT FROM pg_current_xact_id()::text::bigint OR c.id IS NULL OR c.closed_at IS NOT NULL OR NOT app_plan_staff(NEW.school_id) OR NEW.school_id NOT IN (SELECT app_registrar_school_ids()) OR NEW.plan_id IS NOT NULL OR NEW.exempt_reason IS NOT NULL OR NEW.exempted_at IS NOT NULL OR
NOT EXISTS(SELECT 1 FROM teacher_membership m JOIN account a ON a.id=m.account_id WHERE m.id=NEW.teacher_membership_id AND m.school_id=NEW.school_id AND m.status='active' AND a.status='active') THEN RAISE EXCEPTION 'obligation_invalid'; END IF;
IF (SELECT count(*) FROM teaching_plan_obligation WHERE cycle_id=NEW.cycle_id)>=2000 OR jsonb_typeof(NEW.seed) IS DISTINCT FROM 'object' OR length(NEW.seed::text)>30000 THEN RAISE EXCEPTION 'obligation_invalid'; END IF;
ELSE
IF (NEW.id,NEW.school_id,NEW.cycle_id,NEW.teacher_membership_id,NEW.seed,NEW.created_at) IS DISTINCT FROM (OLD.id,OLD.school_id,OLD.cycle_id,OLD.teacher_membership_id,OLD.seed,OLD.created_at) THEN RAISE EXCEPTION 'obligation_immutable'; END IF;
IF NEW.plan_id IS DISTINCT FROM OLD.plan_id THEN
IF current_user<>(SELECT pg_get_userbyid(proowner) FROM pg_proc WHERE oid='public.app_plan_obligation_bind()'::regprocedure) OR OLD.plan_id IS NOT NULL OR NEW.plan_id IS NULL OR (NEW.exempt_reason,NEW.exempted_at) IS DISTINCT FROM (OLD.exempt_reason,OLD.exempted_at) THEN RAISE EXCEPTION 'obligation_binding_forbidden'; END IF;
ELSE
IF NOT app_plan_staff(NEW.school_id) OR NEW.school_id NOT IN (SELECT app_registrar_school_ids()) OR OLD.plan_id IS NOT NULL OR OLD.exempted_at IS NOT NULL OR length(btrim(coalesce(NEW.exempt_reason,''))) NOT BETWEEN 1 AND 2000 OR NEW.exempted_at IS NULL THEN RAISE EXCEPTION 'obligation_exemption_invalid'; END IF;
NEW.exempted_at:=now();
END IF;
NEW.updated_at:=now();
END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_cycle_guard() FROM PUBLIC;

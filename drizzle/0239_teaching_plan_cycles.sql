CREATE TABLE teaching_plan_cycle (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL REFERENCES school(id), title text NOT NULL,
requirements jsonb NOT NULL, creation_xid bigint NOT NULL DEFAULT (pg_current_xact_id()::text::bigint), due_date date, closed_at timestamptz, created_by uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_cycle_school_uq UNIQUE(id,school_id)
);
--> statement-breakpoint
CREATE INDEX teaching_plan_cycle_school_idx ON teaching_plan_cycle(school_id,created_at,id);
--> statement-breakpoint
CREATE TABLE teaching_plan_obligation (
id uuid PRIMARY KEY DEFAULT uuidv7(), school_id uuid NOT NULL, cycle_id uuid NOT NULL,
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id), seed jsonb NOT NULL,
plan_id uuid, exempt_reason text, exempted_at timestamptz,
created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teaching_plan_obligation_cycle_fk FOREIGN KEY(cycle_id,school_id) REFERENCES teaching_plan_cycle(id,school_id),
CONSTRAINT teaching_plan_obligation_plan_fk FOREIGN KEY(plan_id,school_id) REFERENCES teaching_plan(id,school_id),
CONSTRAINT teaching_plan_obligation_target_uq UNIQUE(cycle_id,teacher_membership_id),
CONSTRAINT teaching_plan_obligation_plan_uq UNIQUE(plan_id)
);
--> statement-breakpoint
CREATE INDEX teaching_plan_obligation_actor_idx ON teaching_plan_obligation(school_id,teacher_membership_id,cycle_id);
--> statement-breakpoint
CREATE FUNCTION public.app_plan_classroom_directory(p_school uuid) RETURNS TABLE(
id uuid, term_id uuid, education_level text, grade_number integer, room_number integer, name text
) LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT c.id,c.academic_term_id,c.education_level::text,c.grade_number,c.room_number,c.name
FROM classroom c JOIN academic_term t ON t.id=c.academic_term_id
WHERE c.school_id=p_school AND t.school_id=p_school AND app_plan_staff(p_school)
ORDER BY c.academic_term_id,c.education_level,c.grade_number,c.room_number,c.id LIMIT 1000
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_plan_cycle_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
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
IF (SELECT count(*) FROM teaching_plan_obligation WHERE cycle_id=NEW.cycle_id)>=200 OR jsonb_typeof(NEW.seed) IS DISTINCT FROM 'object' OR length(NEW.seed::text)>30000 THEN RAISE EXCEPTION 'obligation_invalid'; END IF;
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
CREATE TRIGGER teaching_plan_cycle_guard BEFORE INSERT OR UPDATE ON teaching_plan_cycle FOR EACH ROW EXECUTE FUNCTION app_plan_cycle_guard();
CREATE TRIGGER teaching_plan_obligation_guard BEFORE INSERT OR UPDATE ON teaching_plan_obligation FOR EACH ROW EXECUTE FUNCTION app_plan_cycle_guard();
--> statement-breakpoint
CREATE FUNCTION public.app_plan_obligation_bind() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE o teaching_plan_obligation; c teaching_plan_cycle; previous jsonb; context jsonb; candidate jsonb; owner_id uuid; membership_id uuid; plan_uuid uuid;
BEGIN
IF TG_TABLE_NAME='teaching_plan_version' THEN
candidate:=NEW.snapshot; plan_uuid:=NEW.plan_id;
SELECT owner_account_id,teacher_membership_id INTO owner_id,membership_id FROM teaching_plan WHERE id=NEW.plan_id;
SELECT snapshot INTO previous FROM teaching_plan_version WHERE plan_id=NEW.plan_id ORDER BY version_no DESC LIMIT 1;
ELSE
IF NEW.status<>'submitted' OR OLD.status='submitted' THEN RETURN NEW; END IF;
candidate:=NEW.draft; plan_uuid:=NEW.id; owner_id:=NEW.owner_account_id; membership_id:=NEW.teacher_membership_id;
END IF;
IF owner_id<>app_current_account() OR NOT app_plan_staff(NEW.school_id) THEN RAISE EXCEPTION 'obligation_actor_invalid'; END IF;
IF TG_TABLE_NAME='teaching_plan_version' AND previous IS NOT NULL AND coalesce(previous->>'obligationId','')<>coalesce(candidate->>'obligationId','') THEN RAISE EXCEPTION 'obligation_link_immutable'; END IF;
IF candidate->>'obligationId' IS NULL THEN RETURN NEW; END IF;
SELECT * INTO o FROM teaching_plan_obligation WHERE id=(candidate->>'obligationId')::uuid AND school_id=NEW.school_id FOR UPDATE;
IF o.id IS NULL OR o.teacher_membership_id<>membership_id OR o.exempted_at IS NOT NULL OR (o.plan_id IS NOT NULL AND o.plan_id<>plan_uuid) THEN RAISE EXCEPTION 'obligation_invalid'; END IF;
SELECT * INTO c FROM teaching_plan_cycle WHERE id=o.cycle_id FOR SHARE;
IF o.plan_id IS NULL AND c.closed_at IS NOT NULL THEN RAISE EXCEPTION 'cycle_closed'; END IF;
IF NOT (c.requirements->'kinds' ? (candidate->>'kind')) OR (c.requirements->>'termId' IS NOT NULL AND c.requirements->>'termId' IS DISTINCT FROM candidate->>'termId') THEN RAISE EXCEPTION 'cycle_requirements'; END IF;
IF jsonb_typeof(candidate->'contexts') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'cycle_requirements'; END IF;
IF jsonb_array_length(c.requirements->'requiredFields')>0 AND jsonb_array_length(candidate->'contexts')=0 THEN RAISE EXCEPTION 'cycle_requirements'; END IF;
FOR context IN SELECT value FROM jsonb_array_elements(candidate->'contexts') LOOP
IF jsonb_typeof(context)<>'object' OR (c.requirements->'requiredFields' ? 'grade' AND (coalesce(context->>'educationLevel','') NOT IN ('kindergarten','primary','secondary','other') OR coalesce(context->>'gradeNumber','') !~ '^([1-9]|1[0-2])$')) THEN RAISE EXCEPTION 'cycle_requirements'; END IF;
IF (c.requirements->'requiredFields' ? 'subject' AND context->>'subjectId' IS NULL) OR
(c.requirements->'requiredFields' ? 'classroom' AND context->>'classroomId' IS NULL) OR
(c.requirements->'requiredFields' ? 'grade' AND (context->>'educationLevel' IS NULL OR context->>'gradeNumber' IS NULL)) THEN RAISE EXCEPTION 'cycle_requirements'; END IF;
IF context->>'subjectId' IS NOT NULL AND NOT EXISTS(SELECT 1 FROM subject s WHERE s.id::text=context->>'subjectId' AND s.school_id=NEW.school_id AND s.name IS NOT DISTINCT FROM context->>'subjectName' AND s.learning_area::text IS NOT DISTINCT FROM context->>'learningArea') THEN RAISE EXCEPTION 'cycle_context_invalid'; END IF;
IF context->>'classroomId' IS NOT NULL AND NOT EXISTS(SELECT 1 FROM classroom cl JOIN academic_term t ON t.id=cl.academic_term_id WHERE cl.id::text=context->>'classroomId' AND cl.school_id=NEW.school_id AND t.school_id=NEW.school_id AND cl.academic_term_id::text=candidate->>'termId' AND cl.education_level::text IS NOT DISTINCT FROM context->>'educationLevel' AND cl.grade_number::text IS NOT DISTINCT FROM context->>'gradeNumber') THEN RAISE EXCEPTION 'cycle_context_invalid'; END IF;
END LOOP;
IF TG_TABLE_NAME='teaching_plan' AND o.plan_id IS NULL THEN UPDATE teaching_plan_obligation SET plan_id=NEW.id WHERE id=o.id; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER z_teaching_plan_obligation_version BEFORE INSERT ON teaching_plan_version FOR EACH ROW EXECUTE FUNCTION app_plan_obligation_bind();
CREATE TRIGGER z_teaching_plan_obligation_submit AFTER UPDATE ON teaching_plan FOR EACH ROW EXECUTE FUNCTION app_plan_obligation_bind();
--> statement-breakpoint
ALTER TABLE teaching_plan_cycle ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_cycle FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_obligation ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_obligation FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT,INSERT,UPDATE ON teaching_plan_cycle,teaching_plan_obligation TO app_rls,maakrop_service;
CREATE POLICY teaching_plan_cycle_read ON teaching_plan_cycle FOR SELECT TO app_rls USING(app_plan_staff(school_id) AND (school_id IN (SELECT app_registrar_school_ids()) OR EXISTS(SELECT 1 FROM teaching_plan_obligation o JOIN teacher_membership m ON m.id=o.teacher_membership_id WHERE o.cycle_id=teaching_plan_cycle.id AND m.account_id=app_current_account() AND m.status='active')));
CREATE POLICY teaching_plan_cycle_insert ON teaching_plan_cycle FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()) AND created_by=app_current_account());
CREATE POLICY teaching_plan_cycle_update ON teaching_plan_cycle FOR UPDATE TO app_rls USING(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_obligation_read ON teaching_plan_obligation FOR SELECT TO app_rls USING(app_plan_staff(school_id) AND (school_id IN (SELECT app_registrar_school_ids()) OR EXISTS(SELECT 1 FROM teacher_membership m WHERE m.id=teacher_membership_id AND m.school_id=teaching_plan_obligation.school_id AND m.account_id=app_current_account() AND m.status='active')));
CREATE POLICY teaching_plan_obligation_insert ON teaching_plan_obligation FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()));
CREATE POLICY teaching_plan_obligation_update ON teaching_plan_obligation FOR UPDATE TO app_rls USING(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids())) WITH CHECK(app_plan_staff(school_id) AND school_id IN (SELECT app_registrar_school_ids()));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_cycle AS RESTRICTIVE FOR ALL TO app_rls USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
CREATE POLICY school_host_restriction ON public.teaching_plan_obligation AS RESTRICTIVE FOR ALL TO app_rls USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_classroom_directory(uuid),app_plan_cycle_guard(),app_plan_obligation_bind() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_classroom_directory(uuid) TO app_rls,maakrop_service;

CREATE TABLE teaching_plan_request_attachment (
id uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
school_id uuid NOT NULL REFERENCES school(id),
request_id uuid NOT NULL,
version_id uuid NOT NULL,
context_index integer NOT NULL,
created_by uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT plan_request_attachment_request_uq UNIQUE(request_id),
CONSTRAINT plan_request_attachment_request_fk FOREIGN KEY(request_id) REFERENCES teaching_assignment_request(id),
CONSTRAINT plan_request_attachment_version_fk FOREIGN KEY(version_id,school_id) REFERENCES teaching_plan_version(id,school_id)
);
--> statement-breakpoint
CREATE INDEX plan_request_attachment_school_idx ON teaching_plan_request_attachment(school_id,version_id,created_at,id);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_request_attachment_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE r record; v record; ctx jsonb;
BEGIN
IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'plan_request_attachment_immutable'; END IF;
IF NEW.created_by IS DISTINCT FROM app_current_account() OR NOT app_plan_staff(NEW.school_id) OR NEW.context_index NOT BETWEEN 0 AND 29 THEN
RAISE EXCEPTION 'plan_request_attachment_forbidden';
END IF;
SELECT req.* INTO r FROM teaching_assignment_request req
JOIN teacher_membership tm ON tm.id=req.teacher_membership_id AND tm.school_id=req.school_id AND tm.status='active'
JOIN school s ON s.id=req.school_id AND s.status='active' AND s.allow_teacher_self_assign
WHERE req.id=NEW.request_id AND req.school_id=NEW.school_id AND req.status='pending' AND tm.account_id=app_current_account()
FOR UPDATE OF req;
IF NOT FOUND THEN RAISE EXCEPTION 'plan_request_attachment_request'; END IF;
SELECT ver.snapshot,p.teacher_membership_id,p.owner_account_id INTO v FROM teaching_plan_version ver
JOIN teaching_plan p ON p.id=ver.plan_id AND p.school_id=ver.school_id
WHERE ver.id=NEW.version_id AND ver.school_id=NEW.school_id;
IF NOT FOUND OR v.owner_account_id IS DISTINCT FROM app_current_account() OR v.teacher_membership_id IS DISTINCT FROM r.teacher_membership_id OR
NEW.context_index>=greatest(1,jsonb_array_length(v.snapshot->'contexts')) THEN
RAISE EXCEPTION 'plan_request_attachment_source';
END IF;
ctx=v.snapshot->'contexts'->NEW.context_index;
IF (nullif(v.snapshot->>'termId','') IS NOT NULL AND (v.snapshot->>'termId')::uuid IS DISTINCT FROM r.academic_term_id) OR
(EXISTS(SELECT 1 FROM subject WHERE id=nullif(ctx->>'subjectId','')::uuid AND school_id=NEW.school_id) AND nullif(ctx->>'subjectId','')::uuid IS DISTINCT FROM r.subject_id) OR
(EXISTS(SELECT 1 FROM classroom WHERE id=nullif(ctx->>'classroomId','')::uuid AND school_id=NEW.school_id) AND nullif(ctx->>'classroomId','')::uuid IS DISTINCT FROM r.classroom_id) THEN
RAISE EXCEPTION 'plan_request_attachment_context';
END IF;
NEW.created_at=now(); RETURN NEW;
END $function$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_attached_request_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
IF ROW(NEW.id,NEW.school_id,NEW.teacher_membership_id,NEW.subject_id,NEW.classroom_id,NEW.academic_term_id) IS DISTINCT FROM
ROW(OLD.id,OLD.school_id,OLD.teacher_membership_id,OLD.subject_id,OLD.classroom_id,OLD.academic_term_id)
AND EXISTS(SELECT 1 FROM teaching_plan_request_attachment WHERE request_id=OLD.id) THEN
RAISE EXCEPTION 'plan_attached_request_identity';
END IF;
RETURN NEW;
END $function$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_request_attachment_guard BEFORE INSERT OR UPDATE OR DELETE ON teaching_plan_request_attachment FOR EACH ROW EXECUTE FUNCTION app_plan_request_attachment_guard();
CREATE TRIGGER teaching_plan_attached_request_guard BEFORE UPDATE ON teaching_assignment_request FOR EACH ROW EXECUTE FUNCTION app_plan_attached_request_guard();
ALTER TABLE teaching_plan_request_attachment ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_request_attachment FORCE ROW LEVEL SECURITY;
REVOKE ALL ON teaching_plan_request_attachment FROM PUBLIC,app_rls,maakrop_service;
GRANT SELECT,INSERT ON teaching_plan_request_attachment TO app_rls;
CREATE POLICY teaching_plan_request_attachment_read ON teaching_plan_request_attachment FOR SELECT TO app_rls USING(app_plan_rubric_manager(school_id) OR (app_plan_staff(school_id) AND created_by=app_current_account()));
CREATE POLICY teaching_plan_request_attachment_insert ON teaching_plan_request_attachment FOR INSERT TO app_rls WITH CHECK(app_plan_staff(school_id) AND created_by=app_current_account());
CREATE POLICY school_host_restriction ON public.teaching_plan_request_attachment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));
REVOKE ALL ON FUNCTION app_plan_request_attachment_guard(),app_plan_attached_request_guard() FROM PUBLIC;

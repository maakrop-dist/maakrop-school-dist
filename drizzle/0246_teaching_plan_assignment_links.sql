CREATE TABLE "teaching_plan_assignment_link" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"school_id" uuid NOT NULL,
"version_id" uuid NOT NULL,
"context_index" integer NOT NULL,
"assignment_id" uuid,
"assignment_identity" uuid NOT NULL,
"target" jsonb DEFAULT '{}'::jsonb NOT NULL,
"created_by" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"revoked_by" uuid,
"revoked_at" timestamp with time zone,
"revoke_reason" text,
CONSTRAINT "teaching_plan_assignment_link_identity_uq" UNIQUE("version_id","context_index","assignment_identity")
);
--> statement-breakpoint
ALTER TABLE "teaching_plan_assignment_link" ADD CONSTRAINT "teaching_plan_assignment_link_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_assignment_link" ADD CONSTRAINT "plan_assignment_link_target_fk" FOREIGN KEY ("assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE set null ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_assignment_link" ADD CONSTRAINT "teaching_plan_assignment_link_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_assignment_link" ADD CONSTRAINT "teaching_plan_assignment_link_revoked_by_account_id_fk" FOREIGN KEY ("revoked_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "teaching_plan_assignment_link" ADD CONSTRAINT "teaching_plan_assignment_link_version_fk" FOREIGN KEY ("version_id","school_id") REFERENCES "public"."teaching_plan_version"("id","school_id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "teaching_plan_assignment_link_school_idx" ON "teaching_plan_assignment_link" USING btree ("school_id","version_id","created_at","id");
--> statement-breakpoint
CREATE INDEX "teaching_plan_assignment_link_target_idx" ON "teaching_plan_assignment_link" USING btree ("assignment_id");
--> statement-breakpoint
CREATE FUNCTION app_plan_assignment_link_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE v record; target_row record; ctx jsonb;
BEGIN
IF TG_OP='UPDATE' THEN
IF pg_trigger_depth()>1 AND OLD.assignment_id IS NOT NULL AND NEW.assignment_id IS NULL AND
(to_jsonb(NEW)-'assignment_id')=(to_jsonb(OLD)-'assignment_id') THEN RETURN NEW; END IF;
IF NOT app_plan_rubric_manager(OLD.school_id) OR
(to_jsonb(NEW)-ARRAY['revoked_by','revoked_at','revoke_reason']) IS DISTINCT FROM
(to_jsonb(OLD)-ARRAY['revoked_by','revoked_at','revoke_reason']) OR
OLD.revoked_at IS NOT NULL OR NEW.revoked_at IS NULL OR NEW.revoked_by IS DISTINCT FROM app_current_account() OR
length(btrim(coalesce(NEW.revoke_reason,''))) NOT BETWEEN 1 AND 1000 THEN
RAISE EXCEPTION 'plan_assignment_link_immutable';
END IF;
NEW.revoked_at=now(); NEW.revoke_reason=btrim(NEW.revoke_reason); RETURN NEW;
END IF;
IF NOT app_plan_rubric_manager(NEW.school_id) OR NEW.created_by IS DISTINCT FROM app_current_account() THEN
RAISE EXCEPTION 'plan_assignment_link_forbidden';
END IF;
IF NEW.revoked_at IS NOT NULL OR NEW.revoked_by IS NOT NULL OR NEW.revoke_reason IS NOT NULL OR
NEW.assignment_id IS NULL OR NEW.assignment_identity IS DISTINCT FROM NEW.assignment_id OR NEW.context_index NOT BETWEEN 0 AND 29 THEN
RAISE EXCEPTION 'plan_assignment_link_invalid';
END IF;
SELECT ver.snapshot,p.teacher_membership_id INTO v FROM teaching_plan_version ver JOIN teaching_plan p ON p.id=ver.plan_id AND p.school_id=ver.school_id
WHERE ver.id=NEW.version_id AND ver.school_id=NEW.school_id;
IF NOT FOUND OR NEW.context_index>=greatest(1,jsonb_array_length(v.snapshot->'contexts')) THEN
RAISE EXCEPTION 'plan_assignment_link_source';
END IF;
ctx=v.snapshot->'contexts'->NEW.context_index;
PERFORM 1 FROM teaching_assignment WHERE id=NEW.assignment_id FOR SHARE;
SELECT ta.teacher_membership_id,ta.subject_id,ta.classroom_id,c.academic_term_id,
s.name AS subject_name,t.label AS term_label,c.education_level,c.grade_number,c.room_number,c.name AS room_name
INTO target_row FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id=ta.teacher_membership_id AND tm.school_id=NEW.school_id AND tm.status='active'
JOIN account a ON a.id=tm.account_id AND a.status='active'
JOIN subject s ON s.id=ta.subject_id AND s.school_id=NEW.school_id
JOIN classroom c ON c.id=ta.classroom_id AND c.school_id=NEW.school_id
JOIN academic_term t ON t.id=c.academic_term_id AND t.school_id=NEW.school_id
JOIN scheduling_requirement r ON r.teaching_assignment_id=ta.id AND r.school_id=NEW.school_id AND r.academic_term_id=t.id AND r.confirmed_at IS NOT NULL
WHERE ta.id=NEW.assignment_id;
IF NOT FOUND OR target_row.teacher_membership_id IS DISTINCT FROM v.teacher_membership_id OR
(nullif(v.snapshot->>'termId','') IS NOT NULL AND (v.snapshot->>'termId')::uuid IS DISTINCT FROM target_row.academic_term_id) OR
(EXISTS(SELECT 1 FROM subject WHERE id=nullif(ctx->>'subjectId','')::uuid AND school_id=NEW.school_id) AND nullif(ctx->>'subjectId','')::uuid IS DISTINCT FROM target_row.subject_id) OR
(EXISTS(SELECT 1 FROM classroom WHERE id=nullif(ctx->>'classroomId','')::uuid AND school_id=NEW.school_id) AND nullif(ctx->>'classroomId','')::uuid IS DISTINCT FROM target_row.classroom_id) THEN
RAISE EXCEPTION 'plan_assignment_link_target';
END IF;
NEW.target=jsonb_build_object('teacherMembershipId',target_row.teacher_membership_id,'subjectId',target_row.subject_id,'subjectName',target_row.subject_name,
'classroomId',target_row.classroom_id,'classroom',jsonb_build_object('educationLevel',target_row.education_level,'gradeNumber',target_row.grade_number,'roomNumber',target_row.room_number,'name',target_row.room_name),
'termId',target_row.academic_term_id,'termLabel',target_row.term_label);
NEW.created_at=now(); RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teaching_plan_assignment_link_guard BEFORE INSERT OR UPDATE ON teaching_plan_assignment_link FOR EACH ROW EXECUTE FUNCTION app_plan_assignment_link_guard();
ALTER TABLE teaching_plan_assignment_link ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_assignment_link FORCE ROW LEVEL SECURITY;
REVOKE ALL ON teaching_plan_assignment_link FROM PUBLIC,app_rls,maakrop_service;
GRANT SELECT,INSERT ON teaching_plan_assignment_link TO app_rls;
GRANT UPDATE(revoked_by,revoked_at,revoke_reason) ON teaching_plan_assignment_link TO app_rls;
CREATE POLICY teaching_plan_assignment_link_read ON teaching_plan_assignment_link FOR SELECT TO app_rls USING(
app_plan_rubric_manager(school_id) OR EXISTS(SELECT 1 FROM teaching_plan_version v JOIN teaching_plan p ON p.id=v.plan_id AND p.school_id=v.school_id WHERE v.id=teaching_plan_assignment_link.version_id AND v.school_id=teaching_plan_assignment_link.school_id AND p.owner_account_id=app_current_account())
);
CREATE POLICY teaching_plan_assignment_link_insert ON teaching_plan_assignment_link FOR INSERT TO app_rls WITH CHECK(app_plan_rubric_manager(school_id) AND created_by=app_current_account());
CREATE POLICY teaching_plan_assignment_link_update ON teaching_plan_assignment_link FOR UPDATE TO app_rls USING(app_plan_rubric_manager(school_id)) WITH CHECK(app_plan_rubric_manager(school_id));
CREATE POLICY school_host_restriction ON public.teaching_plan_assignment_link
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_assignment_link_guard() FROM PUBLIC;

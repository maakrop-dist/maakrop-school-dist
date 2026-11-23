CREATE TABLE IF NOT EXISTS "public"."classwork" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teaching_assignment_id" uuid NOT NULL REFERENCES "public"."teaching_assignment"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"assessment_id" uuid REFERENCES "public"."assessment"("id") ON DELETE SET NULL,
"exam_delivery_id" uuid REFERENCES "public"."exam_delivery"("id") ON DELETE SET NULL,
"type" text DEFAULT 'assignment' NOT NULL,
"title" text NOT NULL,
"instructions_html" text,
"topic" text,
"status" text DEFAULT 'draft' NOT NULL,
"publish_at" timestamp with time zone,
"published_at" timestamp with time zone,
"due_date" date,
"due_time" text,
"allow_late" boolean DEFAULT true NOT NULL,
"allow_resubmit" boolean DEFAULT true NOT NULL,
"allowed_submission_types" text[] DEFAULT ARRAY['file','text','link']::text[] NOT NULL,
"assign_to_all" boolean DEFAULT true NOT NULL,
"max_score_cache" numeric(7, 2),
"sort_order" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL)),
CONSTRAINT "classwork_type_check" CHECK ("type" IN ('assignment', 'material')),
CONSTRAINT "classwork_status_check" CHECK ("status" IN ('draft', 'scheduled', 'published', 'archived')),
CONSTRAINT "classwork_due_time_check" CHECK ("due_time" IS NULL OR "due_time" ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
CONSTRAINT "classwork_due_time_requires_date_check" CHECK ("due_time" IS NULL OR "due_date" IS NOT NULL),
CONSTRAINT "classwork_submission_types_check" CHECK ("allowed_submission_types" <@ ARRAY['file','text','link','pdf_annotate']::text[] AND ("type" = 'material' OR cardinality("allowed_submission_types") >= 1))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_ta_status_sort_idx" ON "public"."classwork" ("teaching_assignment_id", "status", "sort_order");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_teacher_idx" ON "public"."classwork" ("teacher_membership_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_workspace_idx" ON "public"."classwork" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_school_idx" ON "public"."classwork" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_scheduled_idx" ON "public"."classwork" ("status", "publish_at") WHERE "status" = 'scheduled';
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "classwork_assessment_unique_idx" ON "public"."classwork" ("assessment_id") WHERE "assessment_id" IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "classwork_exam_delivery_unique_idx" ON "public"."classwork" ("exam_delivery_id") WHERE "exam_delivery_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "public"."classwork_attachment" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"classwork_id" uuid NOT NULL REFERENCES "public"."classwork"("id") ON DELETE CASCADE,
"kind" text DEFAULT 'file' NOT NULL,
"title" text NOT NULL,
"storage_key" text,
"url" text,
"mime_type" text,
"size_bytes" bigint DEFAULT 0 NOT NULL,
"teacher_asset_id" uuid REFERENCES "public"."teacher_asset"("id") ON DELETE SET NULL,
"subject_material_id" uuid REFERENCES "public"."teaching_material"("id") ON DELETE SET NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_attachment_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL)),
CONSTRAINT "classwork_attachment_kind_check" CHECK ("kind" IN ('file', 'link', 'video', 'annotatable', 'asset_ref', 'material_ref')),
CONSTRAINT "classwork_attachment_size_check" CHECK ("size_bytes" >= 0 AND "size_bytes" <= 52428800),
CONSTRAINT "classwork_attachment_annotatable_pdf_check" CHECK ("kind" <> 'annotatable' OR ("mime_type" = 'application/pdf' AND "storage_key" IS NOT NULL))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_attachment_cw_idx" ON "public"."classwork_attachment" ("classwork_id", "sort_order");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_attachment_workspace_idx" ON "public"."classwork_attachment" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_attachment_school_idx" ON "public"."classwork_attachment" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_attachment_teacher_idx" ON "public"."classwork_attachment" ("teacher_membership_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_attachment_teacher_asset_idx" ON "public"."classwork_attachment" ("teacher_asset_id") WHERE "teacher_asset_id" IS NOT NULL;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_attachment_subject_material_idx" ON "public"."classwork_attachment" ("subject_material_id") WHERE "subject_material_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "public"."classwork_recipient" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"classwork_id" uuid NOT NULL REFERENCES "public"."classwork"("id") ON DELETE CASCADE,
"student_id" uuid NOT NULL REFERENCES "public"."student"("id") ON DELETE CASCADE,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_recipient_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "classwork_recipient_unique_idx" ON "public"."classwork_recipient" ("classwork_id", "student_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_recipient_student_idx" ON "public"."classwork_recipient" ("student_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_recipient_workspace_idx" ON "public"."classwork_recipient" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_recipient_school_idx" ON "public"."classwork_recipient" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_recipient_teacher_idx" ON "public"."classwork_recipient" ("teacher_membership_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "public"."classwork_submission" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"classwork_id" uuid NOT NULL REFERENCES "public"."classwork"("id") ON DELETE CASCADE,
"student_id" uuid NOT NULL REFERENCES "public"."student"("id") ON DELETE CASCADE,
"status" text DEFAULT 'assigned' NOT NULL,
"text_response" text,
"links" jsonb DEFAULT '[]'::jsonb NOT NULL,
"submitted_at" timestamp with time zone,
"last_unsubmitted_at" timestamp with time zone,
"is_late" boolean DEFAULT false NOT NULL,
"resubmission_count" integer DEFAULT 0 NOT NULL,
"returned_at" timestamp with time zone,
"returned_by_membership_id" uuid REFERENCES "public"."teacher_membership"("id") ON DELETE SET NULL,
"draft_numeric_score" numeric(7, 2),
"draft_enum_score" text,
"feedback_text" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_submission_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL)),
CONSTRAINT "classwork_submission_status_check" CHECK ("status" IN ('assigned', 'in_progress', 'submitted', 'returned')),
CONSTRAINT "classwork_submission_resubmit_count_check" CHECK ("resubmission_count" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "classwork_submission_unique_idx" ON "public"."classwork_submission" ("classwork_id", "student_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_cw_status_idx" ON "public"."classwork_submission" ("classwork_id", "status");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_student_idx" ON "public"."classwork_submission" ("student_id", "status");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_workspace_idx" ON "public"."classwork_submission" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_school_idx" ON "public"."classwork_submission" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_teacher_idx" ON "public"."classwork_submission" ("teacher_membership_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_returned_by_idx" ON "public"."classwork_submission" ("returned_by_membership_id") WHERE "returned_by_membership_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "public"."classwork_submission_file" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"submission_id" uuid NOT NULL REFERENCES "public"."classwork_submission"("id") ON DELETE CASCADE,
"student_id" uuid NOT NULL REFERENCES "public"."student"("id") ON DELETE CASCADE,
"file_name" text NOT NULL,
"storage_key" text NOT NULL,
"mime_type" text NOT NULL,
"size_bytes" bigint DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_submission_file_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL)),
CONSTRAINT "classwork_submission_file_size_check" CHECK ("size_bytes" >= 0 AND "size_bytes" <= 52428800)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_file_sub_idx" ON "public"."classwork_submission_file" ("submission_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_file_student_idx" ON "public"."classwork_submission_file" ("student_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_file_workspace_idx" ON "public"."classwork_submission_file" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_file_school_idx" ON "public"."classwork_submission_file" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_submission_file_teacher_idx" ON "public"."classwork_submission_file" ("teacher_membership_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "public"."classwork_pdf_layer" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"submission_id" uuid NOT NULL REFERENCES "public"."classwork_submission"("id") ON DELETE CASCADE,
"attachment_id" uuid NOT NULL REFERENCES "public"."classwork_attachment"("id") ON DELETE CASCADE,
"student_id" uuid NOT NULL REFERENCES "public"."student"("id") ON DELETE CASCADE,
"pages_json" jsonb DEFAULT '{}'::jsonb NOT NULL,
"teacher_pages_json" jsonb DEFAULT '{}'::jsonb NOT NULL,
"flattened_storage_key" text,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_pdf_layer_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "classwork_pdf_layer_unique_idx" ON "public"."classwork_pdf_layer" ("submission_id", "attachment_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_pdf_layer_attachment_idx" ON "public"."classwork_pdf_layer" ("attachment_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_pdf_layer_student_idx" ON "public"."classwork_pdf_layer" ("student_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_pdf_layer_workspace_idx" ON "public"."classwork_pdf_layer" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_pdf_layer_school_idx" ON "public"."classwork_pdf_layer" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_pdf_layer_teacher_idx" ON "public"."classwork_pdf_layer" ("teacher_membership_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "public"."classwork_comment" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "public"."workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "public"."school"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "public"."teacher_membership"("id") ON DELETE RESTRICT,
"submission_id" uuid NOT NULL REFERENCES "public"."classwork_submission"("id") ON DELETE CASCADE,
"student_id" uuid NOT NULL REFERENCES "public"."student"("id") ON DELETE CASCADE,
"author_user_id" uuid NOT NULL REFERENCES "public"."account"("id") ON DELETE CASCADE,
"author_role" text NOT NULL,
"body" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classwork_comment_owner_check" CHECK (("workspace_id" IS NOT NULL AND "school_id" IS NULL) OR ("workspace_id" IS NULL AND "school_id" IS NOT NULL)),
CONSTRAINT "classwork_comment_role_check" CHECK ("author_role" IN ('teacher', 'student')),
CONSTRAINT "classwork_comment_body_check" CHECK (char_length("body") BETWEEN 1 AND 2000)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_comment_sub_idx" ON "public"."classwork_comment" ("submission_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_comment_student_idx" ON "public"."classwork_comment" ("student_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_comment_author_idx" ON "public"."classwork_comment" ("author_user_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_comment_workspace_idx" ON "public"."classwork_comment" ("workspace_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_comment_school_idx" ON "public"."classwork_comment" ("school_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "classwork_comment_teacher_idx" ON "public"."classwork_comment" ("teacher_membership_id");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_self_student_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT sa.student_id
FROM public.student_account sa
WHERE sa.account_id = public.app_current_account();
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_self_student_ids() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_self_student_ids() TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_classwork_is_owner(
p_workspace_id uuid,
p_school_id uuid,
p_teacher_membership_id uuid
) RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM public.teacher_membership tm
JOIN public.workspace w ON w.id = tm.workspace_id
WHERE tm.id = p_teacher_membership_id
AND tm.account_id = public.app_current_account()
AND tm.status = 'active'
AND (
(
p_workspace_id IS NOT NULL
AND p_school_id IS NULL
AND tm.workspace_id = p_workspace_id
AND tm.school_id IS NULL
AND w.owner_account_id = public.app_current_account()
)
OR (
p_school_id IS NOT NULL
AND p_workspace_id IS NULL
AND tm.school_id = p_school_id
)
)
);
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_classwork_is_owner(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_classwork_is_owner(uuid, uuid, uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_classwork_visible_to_student(
p_classwork_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM public.classwork cw
JOIN public.teaching_assignment ta ON ta.id = cw.teaching_assignment_id
JOIN public.enrollment e ON e.classroom_id = ta.classroom_id
AND e.student_id = p_student_id
AND e.status = 'active'
WHERE cw.id = p_classwork_id
AND (cw.status = 'published' OR (cw.status = 'scheduled' AND cw.publish_at <= now()))
AND (
cw.assign_to_all = true
OR EXISTS (
SELECT 1 FROM public.classwork_recipient cr
WHERE cr.classwork_id = cw.id
AND cr.student_id = p_student_id
)
)
);
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_classwork_visible_to_student(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_classwork_visible_to_student(uuid, uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.classwork_validate_scope()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_ta_teacher_id uuid;
v_ta_classroom_id uuid;
v_ta_subject_id uuid;
v_c_workspace_id uuid;
v_c_school_id uuid;
v_tm_workspace_id uuid;
v_tm_school_id uuid;
v_cw record;
v_sub record;
v_att record;
BEGIN
IF TG_TABLE_NAME = 'classwork' THEN
SELECT ta.teacher_membership_id, ta.classroom_id, ta.subject_id, c.workspace_id, c.school_id
INTO v_ta_teacher_id, v_ta_classroom_id, v_ta_subject_id, v_c_workspace_id, v_c_school_id
FROM public.teaching_assignment ta
JOIN public.classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
IF v_ta_teacher_id IS NULL THEN
RAISE EXCEPTION 'classwork_scope_invalid_teaching_assignment';
END IF;
IF v_ta_teacher_id <> NEW.teacher_membership_id
OR v_c_workspace_id IS DISTINCT FROM NEW.workspace_id
OR v_c_school_id IS DISTINCT FROM NEW.school_id THEN
RAISE EXCEPTION 'classwork_scope_mismatch_teaching_assignment';
END IF;
SELECT tm.workspace_id, tm.school_id
INTO v_tm_workspace_id, v_tm_school_id
FROM public.teacher_membership tm
WHERE tm.id = NEW.teacher_membership_id;
IF v_tm_workspace_id IS NULL THEN
RAISE EXCEPTION 'classwork_scope_invalid_teacher_membership';
END IF;
IF (NEW.school_id IS NOT NULL AND v_tm_school_id IS DISTINCT FROM NEW.school_id)
OR (NEW.workspace_id IS NOT NULL AND (v_tm_workspace_id IS DISTINCT FROM NEW.workspace_id OR v_tm_school_id IS NOT NULL)) THEN
RAISE EXCEPTION 'classwork_scope_mismatch_teacher_membership';
END IF;
IF NEW.assessment_id IS NOT NULL THEN
IF NOT EXISTS (
SELECT 1 FROM public.assessment a
WHERE a.id = NEW.assessment_id
AND a.teacher_membership_id = NEW.teacher_membership_id
AND a.classroom_id = v_ta_classroom_id
AND a.subject_id = v_ta_subject_id
) THEN
RAISE EXCEPTION 'classwork_scope_mismatch_assessment';
END IF;
END IF;
IF NEW.exam_delivery_id IS NOT NULL THEN
IF NOT EXISTS (
SELECT 1 FROM public.exam_delivery ed
WHERE ed.id = NEW.exam_delivery_id
AND ed.teacher_membership_id = NEW.teacher_membership_id
AND ed.teaching_assignment_id = NEW.teaching_assignment_id
AND ed.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN
RAISE EXCEPTION 'classwork_scope_mismatch_exam_delivery';
END IF;
END IF;
RETURN NEW;
END IF;
IF TG_TABLE_NAME IN ('classwork_attachment', 'classwork_recipient', 'classwork_submission') THEN
SELECT cw.id, cw.workspace_id, cw.school_id, cw.teacher_membership_id, cw.teaching_assignment_id
INTO v_cw
FROM public.classwork cw
WHERE cw.id = NEW.classwork_id;
IF v_cw.id IS NULL THEN
RAISE EXCEPTION 'classwork_child_invalid_parent';
END IF;
IF v_cw.workspace_id IS DISTINCT FROM NEW.workspace_id
OR v_cw.school_id IS DISTINCT FROM NEW.school_id
OR v_cw.teacher_membership_id IS DISTINCT FROM NEW.teacher_membership_id THEN
RAISE EXCEPTION 'classwork_child_scope_mismatch';
END IF;
IF TG_TABLE_NAME IN ('classwork_recipient', 'classwork_submission') THEN
IF NOT EXISTS (
SELECT 1
FROM public.teaching_assignment ta
JOIN public.enrollment e ON e.classroom_id = ta.classroom_id
WHERE ta.id = v_cw.teaching_assignment_id
AND e.student_id = NEW.student_id
) THEN
RAISE EXCEPTION 'classwork_student_not_enrolled_in_classroom';
END IF;
END IF;
IF TG_TABLE_NAME = 'classwork_submission' AND TG_OP = 'UPDATE' THEN
IF public.app_current_account() IS NOT NULL
AND NOT (NEW.student_id IN (SELECT public.app_self_student_ids())) THEN
IF NEW.text_response IS DISTINCT FROM OLD.text_response
OR NEW.links IS DISTINCT FROM OLD.links THEN
RAISE EXCEPTION 'classwork_teacher_cannot_modify_student_work';
END IF;
END IF;
END IF;
RETURN NEW;
END IF;
IF TG_TABLE_NAME IN ('classwork_submission_file', 'classwork_pdf_layer', 'classwork_comment') THEN
SELECT cs.id, cs.workspace_id, cs.school_id, cs.teacher_membership_id, cs.student_id, cs.classwork_id
INTO v_sub
FROM public.classwork_submission cs
WHERE cs.id = NEW.submission_id;
IF v_sub.id IS NULL THEN
RAISE EXCEPTION 'classwork_subchild_invalid_submission';
END IF;
IF v_sub.workspace_id IS DISTINCT FROM NEW.workspace_id
OR v_sub.school_id IS DISTINCT FROM NEW.school_id
OR v_sub.teacher_membership_id IS DISTINCT FROM NEW.teacher_membership_id
OR v_sub.student_id IS DISTINCT FROM NEW.student_id THEN
RAISE EXCEPTION 'classwork_subchild_scope_mismatch';
END IF;
IF TG_TABLE_NAME = 'classwork_pdf_layer' THEN
SELECT ca.id, ca.classwork_id, ca.kind
INTO v_att
FROM public.classwork_attachment ca
WHERE ca.id = NEW.attachment_id;
IF v_att.id IS NULL OR v_att.classwork_id <> v_sub.classwork_id OR v_att.kind <> 'annotatable' THEN
RAISE EXCEPTION 'classwork_pdf_layer_invalid_attachment';
END IF;
IF TG_OP = 'UPDATE' AND public.app_current_account() IS NOT NULL THEN
IF NOT (NEW.student_id IN (SELECT public.app_self_student_ids())) THEN
IF NEW.pages_json IS DISTINCT FROM OLD.pages_json THEN
RAISE EXCEPTION 'classwork_teacher_cannot_modify_student_pdf_layer';
END IF;
END IF;
END IF;
END IF;
RETURN NEW;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.classwork_validate_scope() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.classwork_validate_scope() TO app_rls, maakrop_service;
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_validate_scope_trg ON public.classwork;
--> statement-breakpoint
CREATE TRIGGER classwork_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_attachment_validate_scope_trg ON public.classwork_attachment;
--> statement-breakpoint
CREATE TRIGGER classwork_attachment_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork_attachment
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_recipient_validate_scope_trg ON public.classwork_recipient;
--> statement-breakpoint
CREATE TRIGGER classwork_recipient_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork_recipient
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_submission_validate_scope_trg ON public.classwork_submission;
--> statement-breakpoint
CREATE TRIGGER classwork_submission_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork_submission
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_submission_file_validate_scope_trg ON public.classwork_submission_file;
--> statement-breakpoint
CREATE TRIGGER classwork_submission_file_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork_submission_file
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_pdf_layer_validate_scope_trg ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE TRIGGER classwork_pdf_layer_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork_pdf_layer
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
DROP TRIGGER IF EXISTS classwork_comment_validate_scope_trg ON public.classwork_comment;
--> statement-breakpoint
CREATE TRIGGER classwork_comment_validate_scope_trg
BEFORE INSERT OR UPDATE ON public.classwork_comment
FOR EACH ROW EXECUTE FUNCTION public.classwork_validate_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_portal_submission_status(p_student_id uuid)
RETURNS TABLE(assessment_id uuid, submitted boolean)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT DISTINCT
a.id AS assessment_id,
(
s.id IS NOT NULL
AND (
s.numeric_value IS NOT NULL
OR s.retake_value IS NOT NULL
OR NULLIF(s.enum_value, '') IS NOT NULL
OR s.is_submitted_work
)
) AS submitted
FROM public.assessment a
JOIN public.enrollment e
ON e.classroom_id = a.classroom_id
AND e.student_id = p_student_id
LEFT JOIN public.score s
ON s.assessment_id = a.id
AND s.student_id = p_student_id
WHERE p_student_id IN (SELECT public.app_linked_student_ids())
AND a.is_published
AND public.app_portal_visibility_allowed(
p_student_id,
a.teacher_membership_id,
a.subject_id,
'submission_status'::public.visibility_data_type
);
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_portal_submission_status(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_portal_submission_status(uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_portal_classwork_status(p_student_id uuid)
RETURNS TABLE (
classwork_id uuid,
teaching_assignment_id uuid,
assessment_id uuid,
type text,
title text,
topic text,
due_date date,
due_time text,
allow_late boolean,
max_score_cache numeric(7, 2),
submission_status text,
submitted_at timestamptz,
is_late boolean,
returned_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT
cw.id AS classwork_id,
cw.teaching_assignment_id,
cw.assessment_id,
cw.type,
cw.title,
cw.topic,
cw.due_date,
cw.due_time,
cw.allow_late,
cw.max_score_cache,
COALESCE(cs.status, 'assigned') AS submission_status,
cs.submitted_at,
COALESCE(cs.is_late, false) AS is_late,
cs.returned_at
FROM public.classwork cw
JOIN public.teaching_assignment ta ON ta.id = cw.teaching_assignment_id
JOIN public.enrollment e ON e.classroom_id = ta.classroom_id
AND e.student_id = p_student_id
AND e.status = 'active'
LEFT JOIN public.classwork_submission cs
ON cs.classwork_id = cw.id
AND cs.student_id = p_student_id
WHERE p_student_id IN (SELECT public.app_linked_student_ids())
AND (cw.status = 'published' OR (cw.status = 'scheduled' AND cw.publish_at <= now()))
AND (
cw.assign_to_all = true
OR EXISTS (
SELECT 1 FROM public.classwork_recipient cr
WHERE cr.classwork_id = cw.id
AND cr.student_id = p_student_id
)
);
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_portal_classwork_status(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_portal_classwork_status(uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_classwork_gradebook_locked(
p_teaching_assignment_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_ta record;
v_fin_ta_id uuid;
v_sub_locked boolean := false;
v_r1_id uuid;
v_r2_id uuid;
v_free_mode boolean := false;
v_remediable boolean := false;
v_fix_window_open boolean := false;
BEGIN
SELECT
ta.id,
ta.teacher_membership_id,
ta.subject_id,
c.school_id,
c.workspace_id,
c.cohort_id,
c.education_level,
c.academic_term_id,
t.year AS term_year,
t.semester AS term_semester
INTO v_ta
FROM public.teaching_assignment ta
JOIN public.classroom c ON c.id = ta.classroom_id
JOIN public.academic_term t ON t.id = c.academic_term_id
WHERE ta.id = p_teaching_assignment_id;
IF v_ta.id IS NULL THEN
RETURN true;
END IF;
IF v_ta.cohort_id IS NOT NULL AND v_ta.education_level IN ('kindergarten', 'primary') THEN
IF v_ta.term_semester = 2 THEN
v_fin_ta_id := v_ta.id;
ELSE
SELECT ta2.id INTO v_fin_ta_id
FROM public.teaching_assignment ta2
JOIN public.classroom c2 ON c2.id = ta2.classroom_id
JOIN public.academic_term t2 ON t2.id = c2.academic_term_id
WHERE ta2.teacher_membership_id = v_ta.teacher_membership_id
AND ta2.subject_id = v_ta.subject_id
AND c2.cohort_id = v_ta.cohort_id
AND t2.year = v_ta.term_year
AND t2.semester = 2
AND c2.school_id IS NOT DISTINCT FROM v_ta.school_id
AND c2.workspace_id IS NOT DISTINCT FROM v_ta.workspace_id
LIMIT 1;
END IF;
ELSE
v_fin_ta_id := v_ta.id;
END IF;
IF v_fin_ta_id IS NULL THEN
RETURN false;
END IF;
SELECT id INTO v_r1_id
FROM public.grade_finalization
WHERE teaching_assignment_id = v_fin_ta_id AND round = 1
LIMIT 1;
SELECT id INTO v_r2_id
FROM public.grade_finalization
WHERE teaching_assignment_id = v_fin_ta_id AND round = 2
LIMIT 1;
IF v_ta.school_id IS NOT NULL THEN
SELECT COALESCE(s.is_locked, false) INTO v_sub_locked
FROM public.submission s
WHERE s.school_id = v_ta.school_id
AND s.ref_type = 'score'
AND s.ref_id = v_fin_ta_id
ORDER BY s.version DESC
LIMIT 1;
IF v_r2_id IS NOT NULL THEN
RETURN true;
END IF;
IF NOT COALESCE(v_sub_locked, false) AND v_r1_id IS NULL THEN
RETURN false;
END IF;
IF v_r1_id IS NULL THEN
RETURN true;
END IF;
SELECT COALESCE(gfr.remediable, false) INTO v_remediable
FROM public.grade_finalization_result gfr
WHERE gfr.finalization_id = v_r1_id
AND gfr.student_id = p_student_id
LIMIT 1;
IF NOT COALESCE(v_remediable, false) THEN
RETURN true;
END IF;
SELECT EXISTS (
SELECT 1 FROM public.grading_window gw
WHERE gw.school_id = v_ta.school_id
AND gw.academic_term_id = v_ta.academic_term_id
AND gw.kind = 'fix'
AND (
gw.mode = 'open'
OR (gw.mode = 'scheduled' AND gw.opens_at <= now() AND gw.closes_at >= now())
)
) OR EXISTS (
SELECT 1 FROM public.grading_window_exception gwe
WHERE gwe.school_id = v_ta.school_id
AND gwe.academic_term_id = v_ta.academic_term_id
AND gwe.kind = 'fix'
AND gwe.teacher_membership_id = v_ta.teacher_membership_id
AND gwe.revoked_at IS NULL
AND gwe.opens_at <= now()
AND gwe.closes_at >= now()
AND (gwe.ref_type IS NULL OR (gwe.ref_type = 'score' AND gwe.ref_id = v_fin_ta_id))
) INTO v_fix_window_open;
RETURN NOT COALESCE(v_fix_window_open, false);
ELSE
SELECT COALESCE(sp.free_mode, false) INTO v_free_mode
FROM public.score_policy sp
WHERE sp.teaching_assignment_id = v_fin_ta_id
LIMIT 1;
IF COALESCE(v_free_mode, false) THEN
RETURN false;
END IF;
IF v_r2_id IS NOT NULL THEN
RETURN true;
END IF;
IF v_r1_id IS NULL THEN
RETURN false;
END IF;
SELECT COALESCE(gfr.remediable, false) INTO v_remediable
FROM public.grade_finalization_result gfr
WHERE gfr.finalization_id = v_r1_id
AND gfr.student_id = p_student_id
LIMIT 1;
RETURN NOT COALESCE(v_remediable, false);
END IF;
END;
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_classwork_gradebook_locked(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_classwork_gradebook_locked(uuid, uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_classwork_mark_submitted(p_submission_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_sub record;
BEGIN
SELECT
cs.id,
cs.student_id,
cs.status,
cw.assessment_id,
cw.teaching_assignment_id,
cw.status AS cw_status,
cw.publish_at AS cw_publish_at
INTO v_sub
FROM public.classwork_submission cs
JOIN public.classwork cw ON cw.id = cs.classwork_id
WHERE cs.id = p_submission_id;
IF v_sub.id IS NULL THEN
RAISE EXCEPTION 'classwork_submission_not_found';
END IF;
IF NOT (v_sub.student_id IN (SELECT public.app_self_student_ids())) THEN
RAISE EXCEPTION 'classwork_mark_submitted_forbidden';
END IF;
IF v_sub.status <> 'submitted'
OR NOT (v_sub.cw_status = 'published' OR (v_sub.cw_status = 'scheduled' AND v_sub.cw_publish_at <= now())) THEN
RAISE EXCEPTION 'classwork_mark_submitted_invalid_state';
END IF;
IF v_sub.assessment_id IS NULL THEN
RETURN;
END IF;
IF public.app_classwork_gradebook_locked(v_sub.teaching_assignment_id, v_sub.student_id) THEN
RETURN;
END IF;
INSERT INTO public.score (
assessment_id,
student_id,
is_submitted_work
) VALUES (
v_sub.assessment_id,
v_sub.student_id,
true
)
ON CONFLICT (assessment_id, student_id)
DO UPDATE SET
is_submitted_work = true,
updated_at = now();
END;
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_classwork_mark_submitted(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_classwork_mark_submitted(uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_classwork_unmark_submitted(p_submission_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
v_sub record;
BEGIN
SELECT
cs.id,
cs.student_id,
cs.status,
cs.returned_at,
cw.assessment_id,
cw.teaching_assignment_id
INTO v_sub
FROM public.classwork_submission cs
JOIN public.classwork cw ON cw.id = cs.classwork_id
WHERE cs.id = p_submission_id;
IF v_sub.id IS NULL THEN
RAISE EXCEPTION 'classwork_submission_not_found';
END IF;
IF NOT (v_sub.student_id IN (SELECT public.app_self_student_ids())) THEN
RAISE EXCEPTION 'classwork_unmark_submitted_forbidden';
END IF;
IF v_sub.status <> 'in_progress' OR v_sub.returned_at IS NOT NULL THEN
RAISE EXCEPTION 'classwork_unmark_submitted_invalid_state';
END IF;
IF v_sub.assessment_id IS NULL THEN
RETURN;
END IF;
IF public.app_classwork_gradebook_locked(v_sub.teaching_assignment_id, v_sub.student_id) THEN
RETURN;
END IF;
UPDATE public.score s
SET
is_submitted_work = false,
updated_at = now()
WHERE s.assessment_id = v_sub.assessment_id
AND s.student_id = v_sub.student_id
AND s.numeric_value IS NULL
AND s.enum_value IS NULL
AND s.retake_value IS NULL
AND s.graded_at IS NULL;
END;
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_classwork_unmark_submitted(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_classwork_unmark_submitted(uuid) TO app_rls, maakrop_service;
--> statement-breakpoint
ALTER TABLE "classwork" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_attachment" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_attachment" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_recipient" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_recipient" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_submission" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_submission" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_submission_file" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_submission_file" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_pdf_layer" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_pdf_layer" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_comment" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "classwork_comment" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_teacher_all ON public.classwork;
--> statement-breakpoint
CREATE POLICY classwork_teacher_all ON public.classwork
FOR ALL TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id))
WITH CHECK (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_student_select ON public.classwork;
--> statement-breakpoint
CREATE POLICY classwork_student_select ON public.classwork
FOR SELECT TO app_rls
USING (
status = 'published'
AND EXISTS (
SELECT 1
FROM public.teaching_assignment ta
JOIN public.enrollment e ON e.classroom_id = ta.classroom_id
WHERE ta.id = classwork.teaching_assignment_id
AND e.student_id IN (SELECT public.app_self_student_ids())
AND e.status = 'active'
AND (
classwork.assign_to_all = true
OR EXISTS (
SELECT 1 FROM public.classwork_recipient cr
WHERE cr.classwork_id = classwork.id
AND cr.student_id = e.student_id
)
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork.school_id))
WITH CHECK (app_host_allows_school(classwork.school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_attachment_teacher_all ON public.classwork_attachment;
--> statement-breakpoint
CREATE POLICY classwork_attachment_teacher_all ON public.classwork_attachment
FOR ALL TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id))
WITH CHECK (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_attachment_student_select ON public.classwork_attachment;
--> statement-breakpoint
CREATE POLICY classwork_attachment_student_select ON public.classwork_attachment
FOR SELECT TO app_rls
USING (
EXISTS (
SELECT 1 FROM (SELECT public.app_self_student_ids() AS sid) s
WHERE public.app_classwork_visible_to_student(classwork_attachment.classwork_id, s.sid)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork_attachment;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork_attachment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork_attachment.school_id))
WITH CHECK (app_host_allows_school(classwork_attachment.school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_recipient_teacher_all ON public.classwork_recipient;
--> statement-breakpoint
CREATE POLICY classwork_recipient_teacher_all ON public.classwork_recipient
FOR ALL TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id))
WITH CHECK (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_recipient_student_select ON public.classwork_recipient;
--> statement-breakpoint
CREATE POLICY classwork_recipient_student_select ON public.classwork_recipient
FOR SELECT TO app_rls
USING (student_id IN (SELECT public.app_self_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork_recipient;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork_recipient
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork_recipient.school_id))
WITH CHECK (app_host_allows_school(classwork_recipient.school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_teacher_select ON public.classwork_submission;
--> statement-breakpoint
CREATE POLICY classwork_submission_teacher_select ON public.classwork_submission
FOR SELECT TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_teacher_update ON public.classwork_submission;
--> statement-breakpoint
CREATE POLICY classwork_submission_teacher_update ON public.classwork_submission
FOR UPDATE TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id))
WITH CHECK (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_student_select ON public.classwork_submission;
--> statement-breakpoint
CREATE POLICY classwork_submission_student_select ON public.classwork_submission
FOR SELECT TO app_rls
USING (
student_id IN (SELECT public.app_self_student_ids())
AND public.app_classwork_visible_to_student(classwork_id, student_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_student_insert ON public.classwork_submission;
--> statement-breakpoint
CREATE POLICY classwork_submission_student_insert ON public.classwork_submission
FOR INSERT TO app_rls
WITH CHECK (
student_id IN (SELECT public.app_self_student_ids())
AND public.app_classwork_visible_to_student(classwork_id, student_id)
AND status IN ('in_progress', 'submitted')
);
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_student_update ON public.classwork_submission;
--> statement-breakpoint
CREATE POLICY classwork_submission_student_update ON public.classwork_submission
FOR UPDATE TO app_rls
USING (
student_id IN (SELECT public.app_self_student_ids())
AND public.app_classwork_visible_to_student(classwork_id, student_id)
)
WITH CHECK (
student_id IN (SELECT public.app_self_student_ids())
AND public.app_classwork_visible_to_student(classwork_id, student_id)
AND status IN ('in_progress', 'submitted')
);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork_submission;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork_submission
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork_submission.school_id))
WITH CHECK (app_host_allows_school(classwork_submission.school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_file_teacher_select ON public.classwork_submission_file;
--> statement-breakpoint
CREATE POLICY classwork_submission_file_teacher_select ON public.classwork_submission_file
FOR SELECT TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_file_student_select ON public.classwork_submission_file;
--> statement-breakpoint
CREATE POLICY classwork_submission_file_student_select ON public.classwork_submission_file
FOR SELECT TO app_rls
USING (student_id IN (SELECT public.app_self_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_file_student_insert ON public.classwork_submission_file;
--> statement-breakpoint
CREATE POLICY classwork_submission_file_student_insert ON public.classwork_submission_file
FOR INSERT TO app_rls
WITH CHECK (
student_id IN (SELECT public.app_self_student_ids())
AND EXISTS (
SELECT 1 FROM public.classwork_submission cs
WHERE cs.id = classwork_submission_file.submission_id
AND cs.student_id = classwork_submission_file.student_id
AND cs.status IN ('assigned', 'in_progress')
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_submission_file_student_delete ON public.classwork_submission_file;
--> statement-breakpoint
CREATE POLICY classwork_submission_file_student_delete ON public.classwork_submission_file
FOR DELETE TO app_rls
USING (
student_id IN (SELECT public.app_self_student_ids())
AND EXISTS (
SELECT 1 FROM public.classwork_submission cs
WHERE cs.id = classwork_submission_file.submission_id
AND cs.student_id = classwork_submission_file.student_id
AND cs.status IN ('assigned', 'in_progress')
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork_submission_file;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork_submission_file
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork_submission_file.school_id))
WITH CHECK (app_host_allows_school(classwork_submission_file.school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_pdf_layer_teacher_select ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE POLICY classwork_pdf_layer_teacher_select ON public.classwork_pdf_layer
FOR SELECT TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_pdf_layer_teacher_update ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE POLICY classwork_pdf_layer_teacher_update ON public.classwork_pdf_layer
FOR UPDATE TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id))
WITH CHECK (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_pdf_layer_student_select ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE POLICY classwork_pdf_layer_student_select ON public.classwork_pdf_layer
FOR SELECT TO app_rls
USING (student_id IN (SELECT public.app_self_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_pdf_layer_student_insert ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE POLICY classwork_pdf_layer_student_insert ON public.classwork_pdf_layer
FOR INSERT TO app_rls
WITH CHECK (
student_id IN (SELECT public.app_self_student_ids())
AND EXISTS (
SELECT 1 FROM public.classwork_submission cs
WHERE cs.id = classwork_pdf_layer.submission_id
AND cs.student_id = classwork_pdf_layer.student_id
AND cs.status IN ('assigned', 'in_progress')
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_pdf_layer_student_update ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE POLICY classwork_pdf_layer_student_update ON public.classwork_pdf_layer
FOR UPDATE TO app_rls
USING (
student_id IN (SELECT public.app_self_student_ids())
AND EXISTS (
SELECT 1 FROM public.classwork_submission cs
WHERE cs.id = classwork_pdf_layer.submission_id
AND cs.student_id = classwork_pdf_layer.student_id
AND cs.status IN ('assigned', 'in_progress')
)
)
WITH CHECK (
student_id IN (SELECT public.app_self_student_ids())
AND EXISTS (
SELECT 1 FROM public.classwork_submission cs
WHERE cs.id = classwork_pdf_layer.submission_id
AND cs.student_id = classwork_pdf_layer.student_id
AND cs.status IN ('assigned', 'in_progress')
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork_pdf_layer;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork_pdf_layer
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork_pdf_layer.school_id))
WITH CHECK (app_host_allows_school(classwork_pdf_layer.school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_comment_teacher_select ON public.classwork_comment;
--> statement-breakpoint
CREATE POLICY classwork_comment_teacher_select ON public.classwork_comment
FOR SELECT TO app_rls
USING (public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_comment_teacher_insert ON public.classwork_comment;
--> statement-breakpoint
CREATE POLICY classwork_comment_teacher_insert ON public.classwork_comment
FOR INSERT TO app_rls
WITH CHECK (
public.app_classwork_is_owner(workspace_id, school_id, teacher_membership_id)
AND author_user_id = public.app_current_account()
AND author_role = 'teacher'
);
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_comment_student_select ON public.classwork_comment;
--> statement-breakpoint
CREATE POLICY classwork_comment_student_select ON public.classwork_comment
FOR SELECT TO app_rls
USING (student_id IN (SELECT public.app_self_student_ids()));
--> statement-breakpoint
DROP POLICY IF EXISTS classwork_comment_student_insert ON public.classwork_comment;
--> statement-breakpoint
CREATE POLICY classwork_comment_student_insert ON public.classwork_comment
FOR INSERT TO app_rls
WITH CHECK (
student_id IN (SELECT public.app_self_student_ids())
AND author_user_id = public.app_current_account()
AND author_role = 'student'
);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.classwork_comment;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.classwork_comment
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(classwork_comment.school_id))
WITH CHECK (app_host_allows_school(classwork_comment.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON
public.classwork,
public.classwork_attachment,
public.classwork_recipient,
public.classwork_submission,
public.classwork_submission_file,
public.classwork_pdf_layer,
public.classwork_comment
TO app_rls, maakrop_service;
--> statement-breakpoint
INSERT INTO feature_definition (
key,
category,
value_type,
unit_key,
restriction_mode,
scopes,
sort_order
) VALUES
('classwork.core', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 185),
('classwork.storage_bytes', 'teaching', 'quota', 'bytes', 'create_only', '["personal", "school"]'::jsonb, 186),
('classwork.file_max_bytes', 'teaching', 'quota', 'bytes', 'create_only', '["personal", "school"]'::jsonb, 187),
('classwork.multi_room_post', 'teaching', 'state', NULL, 'hard', '["personal", "school"]'::jsonb, 188)
ON CONFLICT (key) DO UPDATE SET
category = EXCLUDED.category,
value_type = EXCLUDED.value_type,
unit_key = EXCLUDED.unit_key,
restriction_mode = EXCLUDED.restriction_mode,
scopes = EXCLUDED.scopes,
sort_order = EXCLUDED.sort_order,
updated_at = now();
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (
plan_key,
feature_id,
state,
limit_value
)
SELECT
profile.plan_key,
fd.id,
profile.state,
profile.limit_value
FROM (
VALUES
('free', 'classwork.core', 'on', NULL::bigint),
('teacher_pro', 'classwork.core', 'on', NULL::bigint),
('teacher_pro_plus', 'classwork.core', 'on', NULL::bigint),
('teacher_max', 'classwork.core', 'on', NULL::bigint),
('school_annual', 'classwork.core', 'on', NULL::bigint),
('free', 'classwork.storage_bytes', 'on', 1073741824::bigint),
('teacher_pro', 'classwork.storage_bytes', 'on', 21474836480::bigint),
('teacher_pro_plus', 'classwork.storage_bytes', 'on', 53687091200::bigint),
('teacher_max', 'classwork.storage_bytes', 'on', 214748364800::bigint),
('school_annual', 'classwork.storage_bytes', 'on', 214748364800::bigint),
('free', 'classwork.file_max_bytes', 'on', 10485760::bigint),
('teacher_pro', 'classwork.file_max_bytes', 'on', 52428800::bigint),
('teacher_pro_plus', 'classwork.file_max_bytes', 'on', 52428800::bigint),
('teacher_max', 'classwork.file_max_bytes', 'on', 52428800::bigint),
('school_annual', 'classwork.file_max_bytes', 'on', 52428800::bigint),
('free', 'classwork.multi_room_post', 'off', NULL::bigint),
('teacher_pro', 'classwork.multi_room_post', 'on', NULL::bigint),
('teacher_pro_plus', 'classwork.multi_room_post', 'on', NULL::bigint),
('teacher_max', 'classwork.multi_room_post', 'on', NULL::bigint),
('school_annual', 'classwork.multi_room_post', 'on', NULL::bigint)
) AS profile(plan_key, feature_key, state, limit_value)
JOIN feature_definition fd ON fd.key = profile.feature_key
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (
subscription_id,
feature_id,
state,
limit_value
)
SELECT
existing.subscription_id,
fd.id,
pfe.state,
pfe.limit_value
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
JOIN plan_feature_entitlement pfe ON pfe.plan_key = 'school_annual'
JOIN feature_definition fd ON fd.id = pfe.feature_id
WHERE fd.key IN (
'classwork.core',
'classwork.storage_bytes',
'classwork.file_max_bytes',
'classwork.multi_room_post'
)
ON CONFLICT (subscription_id, feature_id) DO NOTHING;

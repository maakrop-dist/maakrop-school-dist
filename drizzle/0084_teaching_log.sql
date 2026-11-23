CREATE TYPE "teaching_log_capture_method" AS ENUM ('text', 'quick_tag');
--> statement-breakpoint
CREATE TYPE "teaching_log_status" AS ENUM ('draft', 'confirmed');
--> statement-breakpoint
CREATE TABLE "teaching_log" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"academic_term_id" uuid NOT NULL REFERENCES "academic_term"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "teacher_membership"("id") ON DELETE CASCADE,
"teaching_assignment_id" uuid NOT NULL REFERENCES "teaching_assignment"("id") ON DELETE CASCADE,
"attendance_session_id" uuid REFERENCES "attendance_session"("id") ON DELETE SET NULL,
"lesson_date" date NOT NULL,
"period_start_no" integer NOT NULL,
"period_end_no" integer NOT NULL,
"source_slot_ids" uuid[] DEFAULT '{}'::uuid[] NOT NULL,
"is_override" boolean DEFAULT false NOT NULL,
"capture_method" "teaching_log_capture_method" DEFAULT 'text' NOT NULL,
"note_text" text DEFAULT '' NOT NULL,
"quick_tags" text[] DEFAULT '{}'::text[] NOT NULL,
"status" "teaching_log_status" DEFAULT 'confirmed' NOT NULL,
"confirmed_at" timestamp with time zone,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teaching_log_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teaching_log_period_ck" CHECK ("period_start_no" > 0 AND "period_end_no" >= "period_start_no"),
CONSTRAINT "teaching_log_content_ck" CHECK (length(btrim("note_text")) > 0 OR cardinality("quick_tags") > 0),
CONSTRAINT "teaching_log_capture_method_ck" CHECK (("capture_method" = 'text' AND length(btrim("note_text")) > 0) OR ("capture_method" = 'quick_tag' AND length(btrim("note_text")) = 0 AND cardinality("quick_tags") > 0)),
CONSTRAINT "teaching_log_note_length_ck" CHECK (length("note_text") <= 4000),
CONSTRAINT "teaching_log_tag_count_ck" CHECK (cardinality("quick_tags") <= 6),
CONSTRAINT "teaching_log_confirmed_ck" CHECK (("status" = 'confirmed' AND "confirmed_at" IS NOT NULL) OR "status" = 'draft')
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teaching_log_canonical_uq" ON "teaching_log" ("teacher_membership_id", "teaching_assignment_id", "lesson_date", "period_start_no", "period_end_no");
--> statement-breakpoint
CREATE INDEX "teaching_log_owner_timeline_idx" ON "teaching_log" ("teacher_membership_id", "academic_term_id", "lesson_date", "period_start_no");
--> statement-breakpoint
CREATE INDEX "teaching_log_assignment_continuity_idx" ON "teaching_log" ("teacher_membership_id", "teaching_assignment_id", "lesson_date", "period_start_no");
--> statement-breakpoint
ALTER TABLE "teaching_log" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teaching_log" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teaching_log_owner" ON "teaching_log"
FOR ALL TO app_rls
USING (
"created_by" = app_current_account()
AND EXISTS (
SELECT 1 FROM "teacher_membership" tm
WHERE tm."id" = "teaching_log"."teacher_membership_id"
AND tm."account_id" = app_current_account()
AND tm."status" = 'active'
AND (("teaching_log"."workspace_id" IS NOT NULL AND tm."workspace_id" = "teaching_log"."workspace_id" AND tm."school_id" IS NULL)
OR ("teaching_log"."school_id" IS NOT NULL AND tm."school_id" = "teaching_log"."school_id"))
)
)
WITH CHECK (
"created_by" = app_current_account()
AND EXISTS (
SELECT 1 FROM "teacher_membership" tm
JOIN "teaching_assignment" ta ON ta."teacher_membership_id" = tm."id"
JOIN "classroom" c ON c."id" = ta."classroom_id"
WHERE tm."id" = "teaching_log"."teacher_membership_id"
AND ta."id" = "teaching_log"."teaching_assignment_id"
AND tm."account_id" = app_current_account()
AND tm."status" = 'active'
AND c."academic_term_id" = "teaching_log"."academic_term_id"
AND (("teaching_log"."workspace_id" IS NOT NULL AND tm."workspace_id" = "teaching_log"."workspace_id" AND tm."school_id" IS NULL AND c."workspace_id" = "teaching_log"."workspace_id")
OR ("teaching_log"."school_id" IS NOT NULL AND tm."school_id" = "teaching_log"."school_id" AND c."school_id" = "teaching_log"."school_id"))
)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teaching_log" TO app_rls;

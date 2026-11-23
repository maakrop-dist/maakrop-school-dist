CREATE TABLE "exam" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"title" text NOT NULL,
"description" text,
"status" text DEFAULT 'draft' NOT NULL,
"default_strictness" text DEFAULT 'normal' NOT NULL,
"choice_label_style" text DEFAULT 'thai' NOT NULL,
"archived_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_status_ck" CHECK ("exam"."status" IN ('draft', 'active', 'archived')),
CONSTRAINT "exam_strictness_ck" CHECK ("exam"."default_strictness" IN ('lenient', 'normal', 'strict')),
CONSTRAINT "exam_choice_label_style_ck" CHECK ("exam"."choice_label_style" IN ('thai', 'arabic', 'upper_latin', 'lower_latin', 'thai_digits', 'custom'))
);
--> statement-breakpoint
CREATE TABLE "exam_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"object_key" text NOT NULL,
"mime_type" text NOT NULL,
"byte_size" integer NOT NULL,
"alt_text" text,
"retain_until" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_asset_size_ck" CHECK ("exam_asset"."byte_size" > 0)
);
--> statement-breakpoint
CREATE TABLE "exam_attempt" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"delivery_id" uuid NOT NULL,
"student_id" uuid,
"source" text NOT NULL,
"status" text DEFAULT 'in_progress' NOT NULL,
"identity_claim" jsonb,
"identity_review" text DEFAULT 'unmatched' NOT NULL,
"resume_token_hash" text,
"answer_revision" integer DEFAULT 0 NOT NULL,
"started_at" timestamp with time zone DEFAULT now() NOT NULL,
"submitted_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_attempt_source_ck" CHECK ("exam_attempt"."source" IN ('online', 'paper', 'import')),
CONSTRAINT "exam_attempt_status_ck" CHECK ("exam_attempt"."status" IN ('in_progress', 'submitted', 'void')),
CONSTRAINT "exam_attempt_identity_ck" CHECK ("exam_attempt"."identity_review" IN ('unmatched', 'matched', 'ambiguous', 'rejected'))
);
--> statement-breakpoint
CREATE TABLE "exam_check_case" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"question_id" uuid NOT NULL,
"sample_answer" jsonb NOT NULL,
"expected_points" numeric(8, 2) NOT NULL,
"last_result" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "exam_delivery" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"revision_id" uuid NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"assessment_id" uuid,
"status" text DEFAULT 'draft' NOT NULL,
"public_token_hash" text,
"opens_at" timestamp with time zone,
"closes_at" timestamp with time zone,
"allow_guest" boolean DEFAULT true NOT NULL,
"max_attempts" integer DEFAULT 1 NOT NULL,
"release_results" boolean DEFAULT false NOT NULL,
"release_key" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_delivery_status_ck" CHECK ("exam_delivery"."status" IN ('draft', 'open', 'closed', 'archived')),
CONSTRAINT "exam_delivery_attempt_limit_ck" CHECK ("exam_delivery"."max_attempts" >= 1),
CONSTRAINT "exam_delivery_window_ck" CHECK ("exam_delivery"."closes_at" IS NULL OR "exam_delivery"."opens_at" IS NULL OR "exam_delivery"."closes_at" > "exam_delivery"."opens_at"),
CONSTRAINT "exam_delivery_open_assessment_ck" CHECK ("exam_delivery"."status" <> 'open' OR "exam_delivery"."assessment_id" IS NOT NULL)
);
--> statement-breakpoint
CREATE TABLE "exam_draft_section" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"title" text NOT NULL,
"instructions" jsonb,
"position" integer NOT NULL,
"default_points" numeric(8, 2) DEFAULT '1' NOT NULL,
"choice_label_style" text,
"revision" integer DEFAULT 1 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_draft_section_points_ck" CHECK ("exam_draft_section"."default_points" >= 0),
CONSTRAINT "exam_draft_section_revision_ck" CHECK ("exam_draft_section"."revision" >= 1),
CONSTRAINT "exam_draft_section_choice_label_style_ck" CHECK ("exam_draft_section"."choice_label_style" IS NULL OR "exam_draft_section"."choice_label_style" IN ('thai', 'arabic', 'upper_latin', 'lower_latin', 'thai_digits', 'custom'))
);
--> statement-breakpoint
CREATE TABLE "exam_draft_question" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"section_id" uuid NOT NULL,
"position" integer NOT NULL,
"kind" text NOT NULL,
"content" jsonb NOT NULL,
"options" jsonb,
"points" numeric(8, 2) DEFAULT '1' NOT NULL,
"grading_mode" text DEFAULT 'teacher' NOT NULL,
"strictness_override" text,
"answer_key" jsonb,
"rubric" jsonb,
"page_break_before" boolean DEFAULT false NOT NULL,
"revision" integer DEFAULT 1 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_draft_question_points_ck" CHECK ("exam_draft_question"."points" >= 0),
CONSTRAINT "exam_draft_question_revision_ck" CHECK ("exam_draft_question"."revision" >= 1),
CONSTRAINT "exam_draft_question_kind_ck" CHECK ("exam_draft_question"."kind" IN ('single', 'multiple', 'matching', 'short_text', 'long_text')),
CONSTRAINT "exam_draft_question_mode_ck" CHECK ("exam_draft_question"."grading_mode" IN ('exact', 'jev', 'llm', 'teacher')),
CONSTRAINT "exam_draft_question_strictness_ck" CHECK ("exam_draft_question"."strictness_override" IS NULL OR "exam_draft_question"."strictness_override" IN ('lenient', 'normal', 'strict'))
);
--> statement-breakpoint
CREATE TABLE "exam_grade_item" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"attempt_id" uuid NOT NULL,
"question_id" uuid NOT NULL,
"response_revision" integer NOT NULL,
"points" numeric(8, 2) NOT NULL,
"max_points" numeric(8, 2) NOT NULL,
"source" text NOT NULL,
"state" text DEFAULT 'needs_review' NOT NULL,
"rubric_snapshot" jsonb,
"decision_trace" jsonb,
"model_id" text,
"route_version" integer,
"reason" text,
"graded_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_grade_item_response_uq" UNIQUE("attempt_id","question_id","response_revision"),
CONSTRAINT "exam_grade_item_points_ck" CHECK ("exam_grade_item"."points" >= 0 AND "exam_grade_item"."points" <= "exam_grade_item"."max_points"),
CONSTRAINT "exam_grade_item_source_ck" CHECK ("exam_grade_item"."source" IN ('rule', 'jev', 'llm', 'teacher'))
);
--> statement-breakpoint
CREATE TABLE "exam_grade_run" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"delivery_id" uuid NOT NULL,
"mode" text NOT NULL,
"lane" text NOT NULL,
"status" text DEFAULT 'pending' NOT NULL,
"profile" text DEFAULT 'standard' NOT NULL,
"route_version" integer,
"requested_by_account_id" uuid NOT NULL,
"total_count" integer DEFAULT 0 NOT NULL,
"completed_count" integer DEFAULT 0 NOT NULL,
"review_count" integer DEFAULT 0 NOT NULL,
"stopped_reason" text,
"usage" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_grade_run_mode_ck" CHECK ("exam_grade_run"."mode" IN ('question', 'student', 'class')),
CONSTRAINT "exam_grade_run_lane_ck" CHECK ("exam_grade_run"."lane" IN ('direct', 'queue', 'workflow')),
CONSTRAINT "exam_grade_run_profile_ck" CHECK ("exam_grade_run"."profile" IN ('economy', 'standard', 'detailed'))
);
--> statement-breakpoint
CREATE TABLE "exam_grade_work_item" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"run_id" uuid NOT NULL,
"attempt_id" uuid NOT NULL,
"question_id" uuid NOT NULL,
"response_revision" integer NOT NULL,
"status" text DEFAULT 'pending' NOT NULL,
"operation_id" text NOT NULL,
"lease_until" timestamp with time zone,
"attempt_count" integer DEFAULT 0 NOT NULL,
"route_snapshot" jsonb,
"usage" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_grade_work_item_target_uq" UNIQUE("run_id","attempt_id","question_id","response_revision"),
CONSTRAINT "exam_grade_work_item_operation_uq" UNIQUE("operation_id")
);
--> statement-breakpoint
CREATE TABLE "exam_grading_route" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"profile" text NOT NULL,
"engine" text NOT NULL,
"version" integer NOT NULL,
"candidates" jsonb NOT NULL,
"enabled" boolean DEFAULT false NOT NULL,
"benchmark_status" text DEFAULT 'pending' NOT NULL,
"updated_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_grading_route_version_uq" UNIQUE("profile","engine","version"),
CONSTRAINT "exam_grading_route_profile_ck" CHECK ("exam_grading_route"."profile" IN ('economy', 'standard', 'detailed')),
CONSTRAINT "exam_grading_route_engine_ck" CHECK ("exam_grading_route"."engine" IN ('jev', 'llm'))
);
--> statement-breakpoint
CREATE TABLE "exam_import_batch" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"delivery_id" uuid,
"kind" text NOT NULL,
"filename" text,
"checksum" text NOT NULL,
"mapping" jsonb,
"preview" jsonb,
"status" text DEFAULT 'preview' NOT NULL,
"imported_count" integer DEFAULT 0 NOT NULL,
"error_count" integer DEFAULT 0 NOT NULL,
"actor_account_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "exam_response" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"attempt_id" uuid NOT NULL,
"question_id" uuid NOT NULL,
"answer" jsonb,
"saved_revision" integer DEFAULT 1 NOT NULL,
"flagged" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_response_attempt_question_uq" UNIQUE("attempt_id","question_id"),
CONSTRAINT "exam_response_revision_ck" CHECK ("exam_response"."saved_revision" >= 1)
);
--> statement-breakpoint
CREATE TABLE "exam_revision" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"revision_no" integer NOT NULL,
"public_snapshot" jsonb NOT NULL,
"checksum" text NOT NULL,
"total_points" numeric(8, 2) NOT NULL,
"frozen_at" timestamp with time zone DEFAULT now() NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_revision_number_uq" UNIQUE("exam_id","revision_no"),
CONSTRAINT "exam_revision_number_ck" CHECK ("exam_revision"."revision_no" >= 1),
CONSTRAINT "exam_revision_total_ck" CHECK ("exam_revision"."total_points" >= 0)
);
--> statement-breakpoint
CREATE TABLE "exam_revision_key" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"revision_id" uuid NOT NULL,
"key_snapshot" jsonb NOT NULL,
"checksum" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_revision_key_revision_uq" UNIQUE("revision_id")
);
--> statement-breakpoint
CREATE TABLE "exam_score_sync" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"delivery_id" uuid NOT NULL,
"assessment_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"attempt_id" uuid NOT NULL,
"score_id" uuid,
"grade_hash" text NOT NULL,
"before_value" numeric(8, 2),
"after_value" numeric(8, 2),
"conflict" text,
"synced_by_account_id" uuid NOT NULL,
"synced_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam" ADD CONSTRAINT "exam_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam" ADD CONSTRAINT "exam_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam" ADD CONSTRAINT "exam_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_asset" ADD CONSTRAINT "exam_asset_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_asset" ADD CONSTRAINT "exam_asset_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_asset" ADD CONSTRAINT "exam_asset_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_asset" ADD CONSTRAINT "exam_asset_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_delivery_id_exam_delivery_id_fk" FOREIGN KEY ("delivery_id") REFERENCES "public"."exam_delivery"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_revision_id_exam_revision_id_fk" FOREIGN KEY ("revision_id") REFERENCES "public"."exam_revision"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_teaching_assignment_id_teaching_assignment_id_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_section" ADD CONSTRAINT "exam_draft_section_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_section" ADD CONSTRAINT "exam_draft_section_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_section" ADD CONSTRAINT "exam_draft_section_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_section" ADD CONSTRAINT "exam_draft_section_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_section_id_exam_draft_section_id_fk" FOREIGN KEY ("section_id") REFERENCES "public"."exam_draft_section"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_item" ADD CONSTRAINT "exam_grade_item_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_item" ADD CONSTRAINT "exam_grade_item_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_item" ADD CONSTRAINT "exam_grade_item_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_item" ADD CONSTRAINT "exam_grade_item_attempt_id_exam_attempt_id_fk" FOREIGN KEY ("attempt_id") REFERENCES "public"."exam_attempt"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_item" ADD CONSTRAINT "exam_grade_item_graded_by_account_id_account_id_fk" FOREIGN KEY ("graded_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_run" ADD CONSTRAINT "exam_grade_run_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_run" ADD CONSTRAINT "exam_grade_run_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_run" ADD CONSTRAINT "exam_grade_run_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_run" ADD CONSTRAINT "exam_grade_run_delivery_id_exam_delivery_id_fk" FOREIGN KEY ("delivery_id") REFERENCES "public"."exam_delivery"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_run" ADD CONSTRAINT "exam_grade_run_requested_by_account_id_account_id_fk" FOREIGN KEY ("requested_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_work_item" ADD CONSTRAINT "exam_grade_work_item_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_work_item" ADD CONSTRAINT "exam_grade_work_item_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_work_item" ADD CONSTRAINT "exam_grade_work_item_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_work_item" ADD CONSTRAINT "exam_grade_work_item_run_id_exam_grade_run_id_fk" FOREIGN KEY ("run_id") REFERENCES "public"."exam_grade_run"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grade_work_item" ADD CONSTRAINT "exam_grade_work_item_attempt_id_exam_attempt_id_fk" FOREIGN KEY ("attempt_id") REFERENCES "public"."exam_attempt"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_grading_route" ADD CONSTRAINT "exam_grading_route_updated_by_account_id_account_id_fk" FOREIGN KEY ("updated_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_import_batch" ADD CONSTRAINT "exam_import_batch_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_import_batch" ADD CONSTRAINT "exam_import_batch_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_import_batch" ADD CONSTRAINT "exam_import_batch_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_import_batch" ADD CONSTRAINT "exam_import_batch_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_import_batch" ADD CONSTRAINT "exam_import_batch_delivery_id_exam_delivery_id_fk" FOREIGN KEY ("delivery_id") REFERENCES "public"."exam_delivery"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_import_batch" ADD CONSTRAINT "exam_import_batch_actor_account_id_account_id_fk" FOREIGN KEY ("actor_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_response" ADD CONSTRAINT "exam_response_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_response" ADD CONSTRAINT "exam_response_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_response" ADD CONSTRAINT "exam_response_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_response" ADD CONSTRAINT "exam_response_attempt_id_exam_attempt_id_fk" FOREIGN KEY ("attempt_id") REFERENCES "public"."exam_attempt"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision" ADD CONSTRAINT "exam_revision_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision" ADD CONSTRAINT "exam_revision_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision" ADD CONSTRAINT "exam_revision_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision" ADD CONSTRAINT "exam_revision_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision_key" ADD CONSTRAINT "exam_revision_key_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision_key" ADD CONSTRAINT "exam_revision_key_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision_key" ADD CONSTRAINT "exam_revision_key_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_revision_key" ADD CONSTRAINT "exam_revision_key_revision_id_exam_revision_id_fk" FOREIGN KEY ("revision_id") REFERENCES "public"."exam_revision"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_delivery_id_exam_delivery_id_fk" FOREIGN KEY ("delivery_id") REFERENCES "public"."exam_delivery"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_attempt_id_exam_attempt_id_fk" FOREIGN KEY ("attempt_id") REFERENCES "public"."exam_attempt"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_score_id_score_id_fk" FOREIGN KEY ("score_id") REFERENCES "public"."score"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "exam_score_sync" ADD CONSTRAINT "exam_score_sync_synced_by_account_id_account_id_fk" FOREIGN KEY ("synced_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "exam_teacher_subject_idx" ON "exam" USING btree ("teacher_membership_id","subject_id");
CREATE INDEX "exam_attempt_delivery_status_idx" ON "exam_attempt" USING btree ("delivery_id","status");
CREATE INDEX "exam_attempt_student_idx" ON "exam_attempt" USING btree ("student_id");
CREATE UNIQUE INDEX "exam_attempt_resume_hash_uq" ON "exam_attempt" USING btree ("resume_token_hash") WHERE "exam_attempt"."resume_token_hash" IS NOT NULL;
CREATE INDEX "exam_check_case_question_idx" ON "exam_check_case" USING btree ("exam_id","question_id");
CREATE UNIQUE INDEX "exam_delivery_assessment_uq" ON "exam_delivery" USING btree ("assessment_id") WHERE "exam_delivery"."assessment_id" IS NOT NULL;
CREATE UNIQUE INDEX "exam_delivery_token_hash_uq" ON "exam_delivery" USING btree ("public_token_hash") WHERE "exam_delivery"."public_token_hash" IS NOT NULL;
CREATE INDEX "exam_delivery_assignment_idx" ON "exam_delivery" USING btree ("teaching_assignment_id","status");
CREATE INDEX "exam_draft_section_order_idx" ON "exam_draft_section" USING btree ("exam_id","position");
CREATE INDEX "exam_draft_question_order_idx" ON "exam_draft_question" USING btree ("exam_id","section_id","position");
CREATE INDEX "exam_grade_run_delivery_status_idx" ON "exam_grade_run" USING btree ("delivery_id","status");
CREATE INDEX "exam_grade_work_item_queue_idx" ON "exam_grade_work_item" USING btree ("status","lease_until");
CREATE INDEX "exam_import_batch_exam_idx" ON "exam_import_batch" USING btree ("exam_id","status");
CREATE INDEX "exam_score_sync_delivery_student_idx" ON "exam_score_sync" USING btree ("delivery_id","student_id","synced_at");
--> statement-breakpoint
ALTER TABLE exam ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_asset ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_asset FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_attempt ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_attempt FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_check_case ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_check_case FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_delivery ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_delivery FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_draft_question ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_draft_question FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_draft_section ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_draft_section FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_grade_item ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_grade_item FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_grade_run ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_grade_run FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_grade_work_item ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_grade_work_item FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_grading_route ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_grading_route FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_import_batch ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_import_batch FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_response ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_response FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_revision ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_revision FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_revision_key ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_revision_key FORCE ROW LEVEL SECURITY;
ALTER TABLE exam_score_sync ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_score_sync FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DO $$
DECLARE table_name text;
BEGIN
FOREACH table_name IN ARRAY ARRAY[
'exam', 'exam_asset', 'exam_attempt', 'exam_check_case',
'exam_delivery', 'exam_draft_question', 'exam_draft_section', 'exam_grade_item',
'exam_grade_run', 'exam_grade_work_item', 'exam_import_batch',
'exam_response', 'exam_revision', 'exam_revision_key', 'exam_score_sync'
] LOOP
EXECUTE format(
'CREATE POLICY %I ON %I FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = %2$I.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = ''active''
AND tm.workspace_id = %2$I.workspace_id
AND tm.school_id IS NOT DISTINCT FROM %2$I.school_id)
) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = %2$I.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = ''active''
AND tm.workspace_id = %2$I.workspace_id
AND tm.school_id IS NOT DISTINCT FROM %2$I.school_id)
)',
table_name || '_teacher_owner', table_name
);
EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %I TO app_rls', table_name);
END LOOP;
END $$;
--> statement-breakpoint
REVOKE ALL ON exam_grading_route FROM app_rls;
--> statement-breakpoint
CREATE FUNCTION exam_validate_scope() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE root_exam exam%ROWTYPE;
DECLARE parent_exam_id uuid;
DECLARE assignment_subject_id uuid;
DECLARE assignment_teacher_id uuid;
DECLARE assignment_classroom_id uuid;
DECLARE assignment_workspace_id uuid;
DECLARE assignment_school_id uuid;
BEGIN
IF TG_TABLE_NAME = 'exam' THEN
IF NOT EXISTS (
SELECT 1 FROM teacher_membership tm JOIN subject s ON s.id = NEW.subject_id
WHERE tm.id = NEW.teacher_membership_id
AND tm.workspace_id = NEW.workspace_id
AND tm.school_id IS NOT DISTINCT FROM NEW.school_id
AND ((NEW.school_id IS NULL AND s.workspace_id = NEW.workspace_id)
OR (NEW.school_id IS NOT NULL AND s.school_id = NEW.school_id))
) THEN RAISE EXCEPTION 'exam owner/subject scope mismatch'; END IF;
IF TG_OP = 'UPDATE' AND (NEW.teacher_membership_id <> OLD.teacher_membership_id
OR NEW.workspace_id <> OLD.workspace_id
OR NEW.school_id IS DISTINCT FROM OLD.school_id
OR NEW.subject_id <> OLD.subject_id)
AND EXISTS (SELECT 1 FROM exam_revision r WHERE r.exam_id = NEW.id)
THEN RAISE EXCEPTION 'cannot change owner or subject after revision'; END IF;
RETURN NEW;
END IF;
IF TG_TABLE_NAME IN ('exam_asset', 'exam_check_case', 'exam_delivery',
'exam_draft_question', 'exam_draft_section', 'exam_import_batch', 'exam_revision') THEN
parent_exam_id := (to_jsonb(NEW)->>'exam_id')::uuid;
ELSIF TG_TABLE_NAME = 'exam_revision_key' THEN
SELECT r.exam_id INTO parent_exam_id FROM exam_revision r WHERE r.id = NEW.revision_id;
ELSIF TG_TABLE_NAME IN ('exam_attempt', 'exam_grade_run', 'exam_score_sync') THEN
SELECT d.exam_id INTO parent_exam_id FROM exam_delivery d WHERE d.id = NEW.delivery_id;
ELSIF TG_TABLE_NAME IN ('exam_response', 'exam_grade_item') THEN
SELECT d.exam_id INTO parent_exam_id FROM exam_attempt a
JOIN exam_delivery d ON d.id = a.delivery_id WHERE a.id = NEW.attempt_id;
ELSIF TG_TABLE_NAME = 'exam_grade_work_item' THEN
SELECT d.exam_id INTO parent_exam_id FROM exam_grade_run gr
JOIN exam_delivery d ON d.id = gr.delivery_id WHERE gr.id = NEW.run_id;
END IF;
SELECT * INTO root_exam FROM exam WHERE id = parent_exam_id;
IF root_exam.id IS NULL
OR root_exam.workspace_id <> NEW.workspace_id
OR root_exam.school_id IS DISTINCT FROM NEW.school_id
OR root_exam.teacher_membership_id <> NEW.teacher_membership_id
THEN RAISE EXCEPTION 'exam child scope mismatch'; END IF;
IF TG_TABLE_NAME = 'exam_draft_question' THEN
IF NOT EXISTS (SELECT 1 FROM exam_draft_section s
WHERE s.id = NEW.section_id AND s.exam_id = NEW.exam_id)
THEN RAISE EXCEPTION 'exam question section mismatch'; END IF;
END IF;
IF TG_TABLE_NAME = 'exam_delivery' THEN
SELECT ta.subject_id, ta.teacher_membership_id, ta.classroom_id,
c.workspace_id, c.school_id
INTO assignment_subject_id, assignment_teacher_id, assignment_classroom_id,
assignment_workspace_id, assignment_school_id
FROM teaching_assignment ta JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.id = NEW.teaching_assignment_id;
IF assignment_subject_id IS DISTINCT FROM root_exam.subject_id
OR assignment_teacher_id IS DISTINCT FROM root_exam.teacher_membership_id
OR (root_exam.school_id IS NULL
AND assignment_workspace_id IS DISTINCT FROM root_exam.workspace_id)
OR assignment_school_id IS DISTINCT FROM root_exam.school_id
OR NOT EXISTS (SELECT 1 FROM exam_revision r
WHERE r.id = NEW.revision_id AND r.exam_id = root_exam.id)
OR (NEW.assessment_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM assessment a WHERE a.id = NEW.assessment_id
AND a.teacher_membership_id = root_exam.teacher_membership_id
AND a.subject_id = root_exam.subject_id
AND a.classroom_id = assignment_classroom_id
))
THEN RAISE EXCEPTION 'exam delivery assignment/revision/assessment mismatch'; END IF;
END IF;
IF TG_TABLE_NAME = 'exam_attempt' THEN
IF NEW.student_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM exam_delivery d JOIN teaching_assignment ta
ON ta.id = d.teaching_assignment_id
JOIN enrollment e ON e.classroom_id = ta.classroom_id
WHERE d.id = NEW.delivery_id AND e.student_id = NEW.student_id
) THEN RAISE EXCEPTION 'exam attempt student not enrolled'; END IF;
END IF;
IF TG_TABLE_NAME = 'exam_import_batch' THEN
IF NEW.delivery_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM exam_delivery d
WHERE d.id = NEW.delivery_id AND d.exam_id = NEW.exam_id)
THEN RAISE EXCEPTION 'exam import delivery mismatch'; END IF;
END IF;
IF TG_TABLE_NAME = 'exam_grade_work_item' THEN
IF NOT EXISTS (
SELECT 1 FROM exam_grade_run gr JOIN exam_attempt a
ON a.delivery_id = gr.delivery_id
WHERE gr.id = NEW.run_id AND a.id = NEW.attempt_id
) THEN RAISE EXCEPTION 'exam grade work item delivery mismatch'; END IF;
END IF;
IF TG_TABLE_NAME = 'exam_score_sync' THEN
IF NOT EXISTS (
SELECT 1 FROM exam_delivery d JOIN exam_attempt a
ON a.delivery_id = d.id
WHERE d.id = NEW.delivery_id AND d.assessment_id = NEW.assessment_id
AND a.id = NEW.attempt_id AND a.student_id = NEW.student_id
) THEN RAISE EXCEPTION 'exam score sync target mismatch'; END IF;
END IF;
IF TG_TABLE_NAME = 'exam_grade_item' THEN
IF NOT EXISTS (
SELECT 1 FROM exam_response r
WHERE r.attempt_id = NEW.attempt_id AND r.question_id = NEW.question_id
AND r.saved_revision = NEW.response_revision
) THEN RAISE EXCEPTION 'exam grade item response mismatch'; END IF;
END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
DO $$
DECLARE table_name text;
BEGIN
FOREACH table_name IN ARRAY ARRAY[
'exam', 'exam_asset', 'exam_attempt', 'exam_check_case',
'exam_delivery', 'exam_draft_question', 'exam_draft_section', 'exam_grade_item',
'exam_grade_run', 'exam_grade_work_item', 'exam_import_batch',
'exam_response', 'exam_revision', 'exam_revision_key', 'exam_score_sync'
] LOOP
EXECUTE format('CREATE TRIGGER %I BEFORE INSERT OR UPDATE ON %I
FOR EACH ROW EXECUTE FUNCTION exam_validate_scope()',
table_name || '_scope_guard', table_name);
END LOOP;
END $$;
--> statement-breakpoint
CREATE FUNCTION exam_reject_immutable_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
RAISE EXCEPTION 'immutable exam record';
END $$;
CREATE TRIGGER exam_revision_immutable BEFORE UPDATE OR DELETE ON exam_revision
FOR EACH ROW EXECUTE FUNCTION exam_reject_immutable_change();
CREATE TRIGGER exam_revision_key_immutable BEFORE UPDATE OR DELETE ON exam_revision_key
FOR EACH ROW EXECUTE FUNCTION exam_reject_immutable_change();
CREATE TRIGGER exam_score_sync_immutable BEFORE UPDATE OR DELETE ON exam_score_sync
FOR EACH ROW EXECUTE FUNCTION exam_reject_immutable_change();
--> statement-breakpoint
INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exams', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 205)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state)
SELECT profile.plan_key, fd.id, 'off'
FROM feature_definition fd
CROSS JOIN (VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus'), ('teacher_max'), ('school_annual')) AS profile(plan_key)
WHERE fd.key = 'grading.exams'
ON CONFLICT (plan_key, feature_id) DO NOTHING;

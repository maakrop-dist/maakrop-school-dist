CREATE TYPE "public"."advisor_role" AS ENUM('owner', 'co_advisor');--> statement-breakpoint
CREATE TYPE "public"."attendance_session_kind" AS ENUM('subject', 'homeroom');--> statement-breakpoint
CREATE TYPE "public"."board_author_role" AS ENUM('teacher', 'student', 'parent', 'other');--> statement-breakpoint
CREATE TYPE "public"."board_badge_auto" AS ENUM('none', 'everyone', 'plan');--> statement-breakpoint
CREATE TYPE "public"."board_badge_source" AS ENUM('manual', 'gift_code', 'system');--> statement-breakpoint
CREATE TYPE "public"."board_content_state" AS ENUM('visible', 'hidden', 'removed');--> statement-breakpoint
CREATE TYPE "public"."board_post_kind" AS ENUM('discussion', 'question');--> statement-breakpoint
CREATE TYPE "public"."board_post_status" AS ENUM('draft', 'published', 'hidden', 'removed');--> statement-breakpoint
CREATE TYPE "public"."board_profile_status" AS ENUM('active', 'muted', 'banned');--> statement-breakpoint
CREATE TYPE "public"."board_report_reason" AS ENUM('spam', 'harassment', 'inappropriate', 'child_safety', 'off_topic', 'other');--> statement-breakpoint
CREATE TYPE "public"."board_report_status" AS ENUM('open', 'reviewing', 'actioned', 'dismissed');--> statement-breakpoint
CREATE TYPE "public"."board_target_type" AS ENUM('post', 'comment');--> statement-breakpoint
ALTER TYPE "public"."period_kind" ADD VALUE 'homeroom';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE 'home_visit_open';--> statement-breakpoint
CREATE TABLE "combined_group" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"academic_term_id" uuid,
"subject_id" uuid,
"label" text,
"day_of_week" integer,
"period_no" integer,
"created_by_membership_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "classroom_advisor" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"classroom_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"teacher_membership_id" uuid NOT NULL,
"role" "advisor_role" DEFAULT 'owner' NOT NULL,
"invited_by" uuid,
"accepted_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "classroom_advisor_room_account_uq" UNIQUE("classroom_id","account_id")
);
--> statement-breakpoint
CREATE TABLE "home_location_submission" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"submitted_by_account_id" uuid NOT NULL,
"address" text,
"lat" double precision,
"lng" double precision,
"geo_accuracy" double precision,
"directions" text,
"photos" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "home_location_submission_student_uq" UNIQUE("student_id")
);
--> statement-breakpoint
CREATE TABLE "home_visit_assignment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"collection_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"plan_day_id" uuid,
"assigned_membership_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "home_visit_assignment_collection_student_uq" UNIQUE("collection_id","student_id")
);
--> statement-breakpoint
CREATE TABLE "home_visit_collection" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"classroom_id" uuid NOT NULL,
"academic_term_id" uuid,
"title" text NOT NULL,
"status" text DEFAULT 'open' NOT NULL,
"opened_by_membership_id" uuid,
"closes_at" timestamp with time zone,
"form_template_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "home_visit_form_response" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"collection_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"form_template_id" uuid NOT NULL,
"spec_snapshot" jsonb NOT NULL,
"answers" jsonb NOT NULL,
"confirm_photos" jsonb,
"filled_by_membership_id" uuid,
"visited_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "home_visit_form_response_collection_student_uq" UNIQUE("collection_id","student_id")
);
--> statement-breakpoint
CREATE TABLE "home_visit_form_template" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"name" text NOT NULL,
"spec" jsonb NOT NULL,
"is_archived" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "home_visit_plan_day" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"collection_id" uuid NOT NULL,
"visit_date" date,
"name" text,
"assigned_membership_id" uuid,
"ordered_student_ids" jsonb,
"status" text DEFAULT 'planned' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_badge" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"slug" text NOT NULL,
"name_th" text NOT NULL,
"name_en" text NOT NULL,
"description_th" text,
"description_en" text,
"icon" text,
"image_key" text,
"color_token" text,
"rarity" text DEFAULT 'common' NOT NULL,
"auto_rule" "board_badge_auto" DEFAULT 'none' NOT NULL,
"plan_scope" jsonb,
"is_active" boolean DEFAULT true NOT NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "board_badge_slug_unique" UNIQUE("slug")
);
--> statement-breakpoint
CREATE TABLE "board_badge_grant" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"badge_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"source" "board_badge_source" NOT NULL,
"granted_by_account_id" uuid,
"gift_code_redemption_id" uuid,
"note" text,
"expires_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_category" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"slug" text NOT NULL,
"name_th" text NOT NULL,
"name_en" text NOT NULL,
"description_th" text,
"description_en" text,
"icon" text,
"audience_hint" text DEFAULT 'all' NOT NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"is_active" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "board_category_slug_unique" UNIQUE("slug")
);
--> statement-breakpoint
CREATE TABLE "board_comment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"post_id" uuid NOT NULL,
"parent_comment_id" uuid,
"author_account_id" uuid NOT NULL,
"author_role" "board_author_role" NOT NULL,
"content_json" jsonb NOT NULL,
"content_html" text NOT NULL,
"like_count" integer DEFAULT 0 NOT NULL,
"state" "board_content_state" DEFAULT 'visible' NOT NULL,
"edited_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_image" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"key" text NOT NULL,
"linked_type" "board_target_type",
"linked_id" uuid,
"width" integer,
"height" integer,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "board_image_key_unique" UNIQUE("key")
);
--> statement-breakpoint
CREATE TABLE "board_post" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"author_account_id" uuid NOT NULL,
"category_id" uuid NOT NULL,
"kind" "board_post_kind" DEFAULT 'discussion' NOT NULL,
"author_role" "board_author_role" NOT NULL,
"title" text NOT NULL,
"slug" text,
"content_json" jsonb NOT NULL,
"content_html" text NOT NULL,
"excerpt" text NOT NULL,
"cover_image_key" text,
"tags" jsonb,
"status" "board_post_status" DEFAULT 'published' NOT NULL,
"solved_comment_id" uuid,
"like_count" integer DEFAULT 0 NOT NULL,
"comment_count" integer DEFAULT 0 NOT NULL,
"view_count" integer DEFAULT 0 NOT NULL,
"is_pinned" boolean DEFAULT false NOT NULL,
"last_activity_at" timestamp with time zone DEFAULT now() NOT NULL,
"edited_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_profile" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"username" text NOT NULL,
"bio" text,
"frame_key" text,
"featured_badges" jsonb,
"karma" integer DEFAULT 0 NOT NULL,
"post_count" integer DEFAULT 0 NOT NULL,
"comment_count" integer DEFAULT 0 NOT NULL,
"status" "board_profile_status" DEFAULT 'active' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "board_profile_account_id_unique" UNIQUE("account_id"),
CONSTRAINT "board_profile_username_unique" UNIQUE("username")
);
--> statement-breakpoint
CREATE TABLE "board_reaction" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"target_type" "board_target_type" NOT NULL,
"target_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_report" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"reporter_account_id" uuid NOT NULL,
"target_type" "board_target_type" NOT NULL,
"target_id" uuid NOT NULL,
"reason" "board_report_reason" NOT NULL,
"note" text,
"status" "board_report_status" DEFAULT 'open' NOT NULL,
"resolved_by_account_id" uuid,
"resolved_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "attendance_session" ALTER COLUMN "subject_id" DROP NOT NULL;
ALTER TABLE "timetable_slot" ADD COLUMN "combined_group_id" uuid;
ALTER TABLE "attendance_session" ADD COLUMN "session_kind" "attendance_session_kind" DEFAULT 'subject' NOT NULL;--> statement-breakpoint
ALTER TABLE "gift_code_batch" ADD COLUMN "badge_id" uuid;
ALTER TABLE "combined_group" ADD CONSTRAINT "combined_group_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "combined_group" ADD CONSTRAINT "combined_group_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "combined_group" ADD CONSTRAINT "combined_group_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "combined_group" ADD CONSTRAINT "combined_group_membership_fk" FOREIGN KEY ("created_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom_advisor" ADD CONSTRAINT "classroom_advisor_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom_advisor" ADD CONSTRAINT "classroom_advisor_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom_advisor" ADD CONSTRAINT "classroom_advisor_invited_by_account_id_fk" FOREIGN KEY ("invited_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom_advisor" ADD CONSTRAINT "classroom_advisor_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_location_submission" ADD CONSTRAINT "home_location_submission_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_location_submission" ADD CONSTRAINT "home_location_submission_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_location_submission" ADD CONSTRAINT "home_location_submission_submitted_by_account_id_account_id_fk" FOREIGN KEY ("submitted_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_assignment" ADD CONSTRAINT "home_visit_assignment_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_assignment" ADD CONSTRAINT "home_visit_assignment_collection_id_home_visit_collection_id_fk" FOREIGN KEY ("collection_id") REFERENCES "public"."home_visit_collection"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_assignment" ADD CONSTRAINT "home_visit_assignment_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_assignment" ADD CONSTRAINT "home_visit_assignment_plan_day_fk" FOREIGN KEY ("plan_day_id") REFERENCES "public"."home_visit_plan_day"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_assignment" ADD CONSTRAINT "home_visit_assignment_membership_fk" FOREIGN KEY ("assigned_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_collection" ADD CONSTRAINT "home_visit_collection_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_collection" ADD CONSTRAINT "home_visit_collection_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_collection" ADD CONSTRAINT "home_visit_collection_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_collection" ADD CONSTRAINT "home_visit_collection_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_collection" ADD CONSTRAINT "home_visit_collection_membership_fk" FOREIGN KEY ("opened_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_response" ADD CONSTRAINT "home_visit_form_response_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_response" ADD CONSTRAINT "home_visit_form_response_collection_id_home_visit_collection_id_fk" FOREIGN KEY ("collection_id") REFERENCES "public"."home_visit_collection"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_response" ADD CONSTRAINT "home_visit_form_response_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_response" ADD CONSTRAINT "home_visit_form_response_form_template_id_home_visit_form_template_id_fk" FOREIGN KEY ("form_template_id") REFERENCES "public"."home_visit_form_template"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_response" ADD CONSTRAINT "home_visit_form_response_membership_fk" FOREIGN KEY ("filled_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_template" ADD CONSTRAINT "home_visit_form_template_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_form_template" ADD CONSTRAINT "home_visit_form_template_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_plan_day" ADD CONSTRAINT "home_visit_plan_day_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_plan_day" ADD CONSTRAINT "home_visit_plan_day_collection_id_home_visit_collection_id_fk" FOREIGN KEY ("collection_id") REFERENCES "public"."home_visit_collection"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "home_visit_plan_day" ADD CONSTRAINT "home_visit_plan_day_membership_fk" FOREIGN KEY ("assigned_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_badge_grant" ADD CONSTRAINT "board_badge_grant_badge_id_board_badge_id_fk" FOREIGN KEY ("badge_id") REFERENCES "public"."board_badge"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "board_badge_grant" ADD CONSTRAINT "board_badge_grant_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_badge_grant" ADD CONSTRAINT "board_badge_grant_granted_by_account_id_account_id_fk" FOREIGN KEY ("granted_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_comment" ADD CONSTRAINT "board_comment_post_id_board_post_id_fk" FOREIGN KEY ("post_id") REFERENCES "public"."board_post"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "board_comment" ADD CONSTRAINT "board_comment_parent_comment_id_board_comment_id_fk" FOREIGN KEY ("parent_comment_id") REFERENCES "public"."board_comment"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "board_comment" ADD CONSTRAINT "board_comment_author_account_id_account_id_fk" FOREIGN KEY ("author_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_image" ADD CONSTRAINT "board_image_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_post" ADD CONSTRAINT "board_post_author_account_id_account_id_fk" FOREIGN KEY ("author_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_post" ADD CONSTRAINT "board_post_category_id_board_category_id_fk" FOREIGN KEY ("category_id") REFERENCES "public"."board_category"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_profile" ADD CONSTRAINT "board_profile_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_reaction" ADD CONSTRAINT "board_reaction_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_report" ADD CONSTRAINT "board_report_reporter_account_id_account_id_fk" FOREIGN KEY ("reporter_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_report" ADD CONSTRAINT "board_report_resolved_by_account_id_account_id_fk" FOREIGN KEY ("resolved_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "combined_group_workspace_idx" ON "combined_group" USING btree ("workspace_id","academic_term_id");
CREATE INDEX "home_location_submission_student_idx" ON "home_location_submission" USING btree ("student_id");
CREATE INDEX "home_visit_assignment_collection_idx" ON "home_visit_assignment" USING btree ("collection_id");
CREATE INDEX "home_visit_assignment_plan_day_idx" ON "home_visit_assignment" USING btree ("plan_day_id");
CREATE INDEX "home_visit_collection_workspace_idx" ON "home_visit_collection" USING btree ("workspace_id","classroom_id");
CREATE INDEX "home_visit_form_response_collection_idx" ON "home_visit_form_response" USING btree ("collection_id");
CREATE INDEX "home_visit_form_response_student_idx" ON "home_visit_form_response" USING btree ("student_id");
CREATE INDEX "home_visit_form_template_workspace_idx" ON "home_visit_form_template" USING btree ("workspace_id");
CREATE INDEX "home_visit_plan_day_collection_idx" ON "home_visit_plan_day" USING btree ("collection_id");
CREATE INDEX "board_badge_active_idx" ON "board_badge" USING btree ("is_active","sort_order");
CREATE UNIQUE INDEX "board_badge_grant_once_uq" ON "board_badge_grant" USING btree ("badge_id","account_id");
CREATE INDEX "board_badge_grant_account_idx" ON "board_badge_grant" USING btree ("account_id");
CREATE INDEX "board_category_active_idx" ON "board_category" USING btree ("is_active","sort_order");
CREATE INDEX "board_comment_post_idx" ON "board_comment" USING btree ("post_id","created_at");
CREATE INDEX "board_comment_parent_idx" ON "board_comment" USING btree ("parent_comment_id");
CREATE INDEX "board_comment_author_idx" ON "board_comment" USING btree ("author_account_id");
CREATE INDEX "board_image_account_idx" ON "board_image" USING btree ("account_id");
CREATE INDEX "board_image_linked_idx" ON "board_image" USING btree ("linked_type","linked_id");
CREATE INDEX "board_post_feed_idx" ON "board_post" USING btree ("status","last_activity_at");
CREATE INDEX "board_post_category_idx" ON "board_post" USING btree ("category_id","status","last_activity_at");
CREATE INDEX "board_post_author_idx" ON "board_post" USING btree ("author_account_id");
CREATE INDEX "board_post_hot_idx" ON "board_post" USING btree ("status","like_count");
CREATE INDEX "board_post_tags_idx" ON "board_post" USING gin ("tags");
CREATE INDEX "board_profile_karma_idx" ON "board_profile" USING btree ("karma");
CREATE UNIQUE INDEX "board_reaction_once_uq" ON "board_reaction" USING btree ("account_id","target_type","target_id");
CREATE INDEX "board_reaction_target_idx" ON "board_reaction" USING btree ("target_type","target_id");
CREATE INDEX "board_report_queue_idx" ON "board_report" USING btree ("status","created_at");
CREATE INDEX "board_report_target_idx" ON "board_report" USING btree ("target_type","target_id");
ALTER TABLE "timetable_slot" ADD CONSTRAINT "timetable_slot_combined_group_id_combined_group_id_fk" FOREIGN KEY ("combined_group_id") REFERENCES "public"."combined_group"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code_batch" ADD CONSTRAINT "gift_code_batch_badge_id_board_badge_id_fk" FOREIGN KEY ("badge_id") REFERENCES "public"."board_badge"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "timetable_slot_combined_group_idx" ON "timetable_slot" USING btree ("combined_group_id");
ALTER TABLE "attendance_session" ADD CONSTRAINT "attendance_session_kind_subject_ck" CHECK ((session_kind = 'subject' AND subject_id IS NOT NULL) OR (session_kind = 'homeroom' AND subject_id IS NULL));

CREATE TYPE "public"."education_level" AS ENUM('kindergarten', 'primary', 'secondary', 'other');--> statement-breakpoint
CREATE TYPE "public"."assessment_type" AS ENUM('assignment', 'exam');--> statement-breakpoint
CREATE TYPE "public"."gpa_policy" AS ENUM('hold_overall', 'partial', 'count_as_value');--> statement-breakpoint
CREATE TYPE "public"."grade_band_kind" AS ENUM('numeric', 'special_incomplete', 'pass_fail');--> statement-breakpoint
CREATE TYPE "public"."grade_scale_owner_scope" AS ENUM('workspace', 'school');--> statement-breakpoint
CREATE TYPE "public"."score_type" AS ENUM('numeric', 'pass_fail', 'rubric', 'custom_enum');--> statement-breakpoint
CREATE TYPE "public"."visibility_audience" AS ENUM('student', 'parent');--> statement-breakpoint
CREATE TYPE "public"."visibility_data_type" AS ENUM('exam_score', 'work_score', 'attendance', 'grade', 'submission_status');--> statement-breakpoint
CREATE TYPE "public"."join_code_match_field" AS ENUM('student_number', 'national_id');--> statement-breakpoint
CREATE TYPE "public"."join_code_purpose" AS ENUM('account_student', 'account_parent');--> statement-breakpoint
CREATE TYPE "public"."notification_audience" AS ENUM('student', 'parent');--> statement-breakpoint
CREATE TYPE "public"."notification_event_type" AS ENUM('absent', 'late', 'grade_published', 'missing_work', 'leave_status', 'new_form');--> statement-breakpoint
CREATE TYPE "public"."billing_provider" AS ENUM('stripe', 'manual');--> statement-breakpoint
CREATE TYPE "public"."payment_status" AS ENUM('paid', 'failed', 'refunded');--> statement-breakpoint
CREATE TYPE "public"."subscription_interval" AS ENUM('month', 'year');--> statement-breakpoint
CREATE TYPE "public"."subscription_plan" AS ENUM('teacher_pro', 'teacher_pro_plus', 'student_theme', 'parent_theme');--> statement-breakpoint
CREATE TYPE "public"."subscription_status" AS ENUM('trialing', 'active', 'past_due', 'canceled', 'expired');--> statement-breakpoint
CREATE TABLE "assessment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teacher_membership_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"title" text NOT NULL,
"alias" text,
"type" "assessment_type" DEFAULT 'assignment' NOT NULL,
"score_type" "score_type" DEFAULT 'numeric' NOT NULL,
"max_score" numeric(6, 2),
"weight" numeric(6, 2) DEFAULT '0' NOT NULL,
"enum_options" jsonb,
"is_published" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "grade_band" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"grade_scale_id" uuid NOT NULL,
"grade_label" text NOT NULL,
"min_score" numeric(6, 2),
"max_score" numeric(6, 2),
"kind" "grade_band_kind" DEFAULT 'numeric' NOT NULL,
"counts_in_gpa" boolean DEFAULT true NOT NULL,
"gpa_value" numeric(4, 2),
"is_resolvable" boolean DEFAULT false NOT NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "grade_change_log" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"score_id" uuid,
"student_id" uuid,
"teaching_assignment_id" uuid,
"from_label" text,
"to_label" text,
"actor_account_id" uuid,
"reason" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "grade_scale" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"owner_scope" "grade_scale_owner_scope" NOT NULL,
"owner_id" uuid NOT NULL,
"name" text NOT NULL,
"gpa_policy" "gpa_policy" DEFAULT 'partial' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "grading_scheme" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"spec" jsonb NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "grading_scheme_ta_uq" UNIQUE("teaching_assignment_id")
);
--> statement-breakpoint
CREATE TABLE "grading_template" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"subject_id" uuid,
"name" text NOT NULL,
"blueprint" jsonb NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "score" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"assessment_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"numeric_value" numeric(8, 2),
"enum_value" text,
"is_submitted_work" boolean DEFAULT false NOT NULL,
"graded_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "score_assessment_student_uq" UNIQUE("assessment_id","student_id")
);
--> statement-breakpoint
CREATE TABLE "subject_grade" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"grade_band_id" uuid NOT NULL,
"reason" text,
"resolved_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "subject_grade_ta_student_uq" UNIQUE("teaching_assignment_id","student_id")
);
--> statement-breakpoint
CREATE TABLE "subject_grade_cutoff" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"subject_id" uuid NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"grade_band_id" uuid NOT NULL,
"min_score" numeric(6, 2) NOT NULL,
"max_score" numeric(6, 2) NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "visibility_rule" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"owner_membership_id" uuid NOT NULL,
"audience" "visibility_audience" NOT NULL,
"subject_id" uuid,
"data_type" "visibility_data_type" NOT NULL,
"is_visible" boolean NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "class_join_code" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"classroom_id" uuid NOT NULL,
"code" text NOT NULL,
"purpose" "join_code_purpose" NOT NULL,
"match_field" "join_code_match_field" DEFAULT 'student_number' NOT NULL,
"is_active" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_join_code_code_unique" UNIQUE("code")
);
--> statement-breakpoint
CREATE TABLE "notification" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"recipient_account_id" uuid NOT NULL,
"audience" "notification_audience" NOT NULL,
"event_type" "notification_event_type" NOT NULL,
"payload" jsonb,
"read_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "notification_setting" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"owner_id" uuid NOT NULL,
"event_type" "notification_event_type" NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "coin_ledger" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"delta" integer NOT NULL,
"reason" text NOT NULL,
"ref_type" text,
"ref_id" uuid,
"classroom_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "coin_wallet" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"balance" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "coin_wallet_student_subject_uq" UNIQUE("student_id","subject_id"),
CONSTRAINT "coin_wallet_balance_nonneg" CHECK ("coin_wallet"."balance" >= 0)
);
--> statement-breakpoint
CREATE TABLE "island" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"subject_id" uuid NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"created_by_membership_id" uuid NOT NULL,
"name" text,
"seed" integer DEFAULT 0 NOT NULL,
"pvp_enabled" boolean DEFAULT true NOT NULL,
"is_active" boolean DEFAULT true NOT NULL,
"coin_rules" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "island_subject_id_unique" UNIQUE("subject_id")
);
--> statement-breakpoint
CREATE TABLE "island_decoration" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"island_id" uuid NOT NULL,
"item_key" text NOT NULL,
"cell_x" integer NOT NULL,
"cell_z" integer NOT NULL,
"rotation" smallint DEFAULT 0 NOT NULL,
"placed_by_student_id" uuid,
"placed_by_membership_id" uuid,
"classroom_id" uuid,
"is_teacher_base" boolean DEFAULT false NOT NULL,
"cost_coins" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "island_decoration_cell_uq" UNIQUE("island_id","cell_x","cell_z")
);
--> statement-breakpoint
CREATE TABLE "island_event" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"island_id" uuid NOT NULL,
"actor_student_id" uuid,
"actor_membership_id" uuid,
"action" text NOT NULL,
"item_key" text,
"cell_x" integer,
"cell_z" integer,
"target_student_id" uuid,
"target_classroom_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "island_plot" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"island_id" uuid NOT NULL,
"chunk_x" integer NOT NULL,
"chunk_z" integer NOT NULL,
"unlocked_by_student_id" uuid,
"unlocked_by_membership_id" uuid,
"cost_coins" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "island_plot_cell_uq" UNIQUE("island_id","chunk_x","chunk_z")
);
--> statement-breakpoint
CREATE TABLE "class_tree" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"created_by_membership_id" uuid NOT NULL,
"name" text,
"seed" integer DEFAULT 0 NOT NULL,
"is_active" boolean DEFAULT true NOT NULL,
"coin_rules" jsonb,
"growth_thresholds" jsonb,
"water_total" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_tree_subject_classroom_uq" UNIQUE("subject_id","classroom_id"),
CONSTRAINT "class_tree_water_total_nonneg" CHECK ("class_tree"."water_total" >= 0)
);
--> statement-breakpoint
CREATE TABLE "tree_water" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"tree_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"amount" integer NOT NULL,
"wish" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "tree_water_amount_pos" CHECK ("tree_water"."amount" > 0)
);
--> statement-breakpoint
CREATE TABLE "gamification_config" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"created_by_membership_id" uuid NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"leaderboard_visible" boolean DEFAULT false NOT NULL,
"point_rules" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "gamification_config_subject_classroom_uq" UNIQUE("subject_id","classroom_id")
);
--> statement-breakpoint
CREATE TABLE "student_badge" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid,
"school_id" uuid,
"workspace_id" uuid,
"badge_key" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "student_badge_student_subject_key_uq" UNIQUE("student_id","subject_id","badge_key")
);
--> statement-breakpoint
CREATE TABLE "student_points_ledger" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid,
"school_id" uuid,
"workspace_id" uuid,
"delta" integer NOT NULL,
"reason" text NOT NULL,
"ref_type" text,
"ref_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "student_points_wallet" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"total" integer DEFAULT 0 NOT NULL,
"attendance_streak_current" integer DEFAULT 0 NOT NULL,
"attendance_streak_best" integer DEFAULT 0 NOT NULL,
"submission_streak_current" integer DEFAULT 0 NOT NULL,
"submission_streak_best" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "student_points_wallet_student_subject_uq" UNIQUE("student_id","subject_id"),
CONSTRAINT "student_points_wallet_total_nonneg" CHECK ("student_points_wallet"."total" >= 0)
);
--> statement-breakpoint
CREATE TABLE "payment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"subscription_id" uuid,
"account_id" uuid NOT NULL,
"amount_thb" integer NOT NULL,
"status" "payment_status" NOT NULL,
"provider" text NOT NULL,
"provider_charge_id" text,
"paid_at" timestamp with time zone,
"raw" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "processed_webhook_event" (
"id" text PRIMARY KEY NOT NULL,
"type" text NOT NULL,
"processed_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "subscription" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"school_id" uuid,
"plan" "subscription_plan" NOT NULL,
"interval" "subscription_interval" NOT NULL,
"status" "subscription_status" NOT NULL,
"current_period_start" timestamp with time zone NOT NULL,
"current_period_end" timestamp with time zone NOT NULL,
"cancel_at_period_end" boolean DEFAULT false NOT NULL,
"price_thb" integer NOT NULL,
"plan_version" text DEFAULT 'v1' NOT NULL,
"provider" "billing_provider" NOT NULL,
"provider_customer_id" text,
"provider_subscription_id" text,
"trial_ends_at" timestamp with time zone,
"stripe_schedule_id" text,
"pending_plan" "subscription_plan",
"pending_interval" "subscription_interval",
"pending_effective_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "homeroom_assignment" DROP CONSTRAINT "homeroom_assignment_teacher_membership_id_teacher_membership_id_fk";
--> statement-breakpoint
ALTER TABLE "teaching_assignment" DROP CONSTRAINT "teaching_assignment_teacher_membership_id_teacher_membership_id_fk";
--> statement-breakpoint
ALTER TABLE "attendance_session" DROP CONSTRAINT "attendance_session_teacher_membership_id_teacher_membership_id_fk";
--> statement-breakpoint
ALTER TABLE "account" ALTER COLUMN "display_name" DROP NOT NULL;
ALTER TABLE "classroom" ALTER COLUMN "name" DROP NOT NULL;
ALTER TABLE "promotion_run" ALTER COLUMN "school_id" DROP NOT NULL;
ALTER TABLE "account" ADD COLUMN "first_name" text;
ALTER TABLE "account" ADD COLUMN "last_name" text;
ALTER TABLE "account" ADD COLUMN "theme_pack" text DEFAULT 'classic' NOT NULL;--> statement-breakpoint
ALTER TABLE "account" ADD COLUMN "plan" text DEFAULT 'free' NOT NULL;--> statement-breakpoint
ALTER TABLE "account" ADD COLUMN "plan_expires_at" timestamp with time zone;
ALTER TABLE "account" ADD COLUMN "provider_customer_id" text;
ALTER TABLE "student" ADD COLUMN "prefix" text;
ALTER TABLE "workspace" ADD COLUMN "student_display_key" text DEFAULT 'studentNumber' NOT NULL;--> statement-breakpoint
ALTER TABLE "classroom" ADD COLUMN "education_level" "education_level";
ALTER TABLE "classroom" ADD COLUMN "grade_number" integer;
ALTER TABLE "classroom" ADD COLUMN "room_number" integer;
ALTER TABLE "promotion_run" ADD COLUMN "workspace_id" uuid;
ALTER TABLE "assessment" ADD CONSTRAINT "assessment_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "assessment" ADD CONSTRAINT "assessment_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "assessment" ADD CONSTRAINT "assessment_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_band" ADD CONSTRAINT "grade_band_grade_scale_id_grade_scale_id_fk" FOREIGN KEY ("grade_scale_id") REFERENCES "public"."grade_scale"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_change_log" ADD CONSTRAINT "grade_change_log_score_id_score_id_fk" FOREIGN KEY ("score_id") REFERENCES "public"."score"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_change_log" ADD CONSTRAINT "grade_change_log_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_change_log" ADD CONSTRAINT "grade_change_log_actor_account_id_account_id_fk" FOREIGN KEY ("actor_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_change_log" ADD CONSTRAINT "grade_change_log_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_scheme" ADD CONSTRAINT "grading_scheme_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "score" ADD CONSTRAINT "score_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "score" ADD CONSTRAINT "score_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject_grade" ADD CONSTRAINT "subject_grade_teaching_assignment_id_teaching_assignment_id_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject_grade" ADD CONSTRAINT "subject_grade_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject_grade" ADD CONSTRAINT "subject_grade_grade_band_id_grade_band_id_fk" FOREIGN KEY ("grade_band_id") REFERENCES "public"."grade_band"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject_grade_cutoff" ADD CONSTRAINT "subject_grade_cutoff_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject_grade_cutoff" ADD CONSTRAINT "subject_grade_cutoff_grade_band_id_grade_band_id_fk" FOREIGN KEY ("grade_band_id") REFERENCES "public"."grade_band"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject_grade_cutoff" ADD CONSTRAINT "subject_grade_cutoff_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "visibility_rule" ADD CONSTRAINT "visibility_rule_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "visibility_rule" ADD CONSTRAINT "visibility_rule_membership_fk" FOREIGN KEY ("owner_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "class_join_code" ADD CONSTRAINT "class_join_code_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "notification" ADD CONSTRAINT "notification_recipient_account_id_account_id_fk" FOREIGN KEY ("recipient_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "notification_setting" ADD CONSTRAINT "notification_setting_owner_id_account_id_fk" FOREIGN KEY ("owner_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_ledger" ADD CONSTRAINT "coin_ledger_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_ledger" ADD CONSTRAINT "coin_ledger_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_ledger" ADD CONSTRAINT "coin_ledger_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_ledger" ADD CONSTRAINT "coin_ledger_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_ledger" ADD CONSTRAINT "coin_ledger_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_wallet" ADD CONSTRAINT "coin_wallet_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_wallet" ADD CONSTRAINT "coin_wallet_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_wallet" ADD CONSTRAINT "coin_wallet_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "coin_wallet" ADD CONSTRAINT "coin_wallet_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island" ADD CONSTRAINT "island_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island" ADD CONSTRAINT "island_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island" ADD CONSTRAINT "island_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island" ADD CONSTRAINT "island_created_by_fk" FOREIGN KEY ("created_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_decoration" ADD CONSTRAINT "island_decoration_island_id_island_id_fk" FOREIGN KEY ("island_id") REFERENCES "public"."island"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_decoration" ADD CONSTRAINT "island_decoration_placed_by_student_id_student_id_fk" FOREIGN KEY ("placed_by_student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_decoration" ADD CONSTRAINT "island_decoration_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_decoration" ADD CONSTRAINT "island_decoration_placed_by_fk" FOREIGN KEY ("placed_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_event" ADD CONSTRAINT "island_event_island_id_island_id_fk" FOREIGN KEY ("island_id") REFERENCES "public"."island"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_event" ADD CONSTRAINT "island_event_actor_student_id_student_id_fk" FOREIGN KEY ("actor_student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_event" ADD CONSTRAINT "island_event_target_student_id_student_id_fk" FOREIGN KEY ("target_student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_event" ADD CONSTRAINT "island_event_target_classroom_id_classroom_id_fk" FOREIGN KEY ("target_classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_event" ADD CONSTRAINT "island_event_actor_fk" FOREIGN KEY ("actor_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_plot" ADD CONSTRAINT "island_plot_island_id_island_id_fk" FOREIGN KEY ("island_id") REFERENCES "public"."island"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_plot" ADD CONSTRAINT "island_plot_unlocked_by_student_id_student_id_fk" FOREIGN KEY ("unlocked_by_student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "island_plot" ADD CONSTRAINT "island_plot_unlocked_by_fk" FOREIGN KEY ("unlocked_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "class_tree" ADD CONSTRAINT "class_tree_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "class_tree" ADD CONSTRAINT "class_tree_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "class_tree" ADD CONSTRAINT "class_tree_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "class_tree" ADD CONSTRAINT "class_tree_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "class_tree" ADD CONSTRAINT "class_tree_created_by_fk" FOREIGN KEY ("created_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "tree_water" ADD CONSTRAINT "tree_water_tree_id_class_tree_id_fk" FOREIGN KEY ("tree_id") REFERENCES "public"."class_tree"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "tree_water" ADD CONSTRAINT "tree_water_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "tree_water" ADD CONSTRAINT "tree_water_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "tree_water" ADD CONSTRAINT "tree_water_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gamification_config" ADD CONSTRAINT "gamification_config_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gamification_config" ADD CONSTRAINT "gamification_config_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gamification_config" ADD CONSTRAINT "gamification_config_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gamification_config" ADD CONSTRAINT "gamification_config_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gamification_config" ADD CONSTRAINT "gamification_config_created_by_fk" FOREIGN KEY ("created_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_badge" ADD CONSTRAINT "student_badge_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_badge" ADD CONSTRAINT "student_badge_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_badge" ADD CONSTRAINT "student_badge_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_badge" ADD CONSTRAINT "student_badge_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_badge" ADD CONSTRAINT "student_badge_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_ledger" ADD CONSTRAINT "student_points_ledger_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_ledger" ADD CONSTRAINT "student_points_ledger_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_ledger" ADD CONSTRAINT "student_points_ledger_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_ledger" ADD CONSTRAINT "student_points_ledger_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_ledger" ADD CONSTRAINT "student_points_ledger_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_wallet" ADD CONSTRAINT "student_points_wallet_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_wallet" ADD CONSTRAINT "student_points_wallet_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_wallet" ADD CONSTRAINT "student_points_wallet_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_points_wallet" ADD CONSTRAINT "student_points_wallet_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "payment" ADD CONSTRAINT "payment_subscription_id_subscription_id_fk" FOREIGN KEY ("subscription_id") REFERENCES "public"."subscription"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "payment" ADD CONSTRAINT "payment_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subscription" ADD CONSTRAINT "subscription_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subscription" ADD CONSTRAINT "subscription_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
CREATE UNIQUE INDEX "coin_ledger_earn_uq" ON "coin_ledger" USING btree ("student_id","ref_type","ref_id") WHERE "coin_ledger"."ref_id" is not null and "coin_ledger"."ref_type" in ('attendance_record', 'assessment');--> statement-breakpoint
CREATE INDEX "coin_ledger_student_subject_idx" ON "coin_ledger" USING btree ("student_id","subject_id");
CREATE INDEX "island_event_island_idx" ON "island_event" USING btree ("island_id");
CREATE INDEX "tree_water_tree_idx" ON "tree_water" USING btree ("tree_id");
CREATE UNIQUE INDEX "student_points_ledger_earn_uq" ON "student_points_ledger" USING btree ("student_id","ref_type","ref_id") WHERE "student_points_ledger"."ref_id" is not null and "student_points_ledger"."ref_type" in ('attendance_record', 'assessment');--> statement-breakpoint
CREATE INDEX "student_points_ledger_student_subject_idx" ON "student_points_ledger" USING btree ("student_id","subject_id");
CREATE INDEX "payment_account_idx" ON "payment" USING btree ("account_id");
CREATE UNIQUE INDEX "payment_charge_uq" ON "payment" USING btree ("provider_charge_id") WHERE "payment"."provider_charge_id" is not null;
CREATE INDEX "subscription_account_status_idx" ON "subscription" USING btree ("account_id","status");
CREATE UNIQUE INDEX "subscription_provider_sub_uq" ON "subscription" USING btree ("provider_subscription_id") WHERE "subscription"."provider_subscription_id" is not null;
ALTER TABLE "homeroom_assignment" ADD CONSTRAINT "homeroom_assignment_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "promotion_run" ADD CONSTRAINT "promotion_run_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teaching_assignment" ADD CONSTRAINT "teaching_assignment_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "attendance_session" ADD CONSTRAINT "attendance_session_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;

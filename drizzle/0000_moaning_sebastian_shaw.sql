CREATE TYPE "public"."custom_field_data_type" AS ENUM('text', 'number', 'date', 'select');--> statement-breakpoint
CREATE TYPE "public"."custom_field_owner_scope" AS ENUM('workspace', 'school');--> statement-breakpoint
CREATE TYPE "public"."custom_field_target" AS ENUM('student', 'teacher');--> statement-breakpoint
CREATE TYPE "public"."enrollment_token_purpose" AS ENUM('attendance', 'account_student', 'account_parent');--> statement-breakpoint
CREATE TYPE "public"."grade_release_policy" AS ENUM('per_subject_on_submit', 'announce_together');--> statement-breakpoint
CREATE TYPE "public"."hosting_type" AS ENUM('managed', 'self_hosted');--> statement-breakpoint
CREATE TYPE "public"."membership_status" AS ENUM('active', 'left');--> statement-breakpoint
CREATE TYPE "public"."enrollment_change_type" AS ENUM('transfer_in', 'transfer_out', 'class_change');--> statement-breakpoint
CREATE TYPE "public"."enrollment_end_reason" AS ENUM('graduated', 'transferred_out', 'left', 'moved_class', 'retained');--> statement-breakpoint
CREATE TYPE "public"."enrollment_status" AS ENUM('active', 'ended');--> statement-breakpoint
CREATE TYPE "public"."homeroom_data_type" AS ENUM('grade', 'attendance', 'submission_status', 'form_result');--> statement-breakpoint
CREATE TYPE "public"."study_suspension_status" AS ENUM('active', 'resumed');--> statement-breakpoint
CREATE TABLE "account" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"email" text,
"phone" text,
"password_hash" text,
"display_name" text NOT NULL,
"avatar_s3_key" text,
"status" text DEFAULT 'active' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "account_email_unique" UNIQUE("email"),
CONSTRAINT "account_phone_unique" UNIQUE("phone")
);
--> statement-breakpoint
CREATE TABLE "custom_field_def" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"owner_scope" "custom_field_owner_scope" NOT NULL,
"owner_id" uuid NOT NULL,
"target" "custom_field_target" NOT NULL,
"key" text NOT NULL,
"label" text NOT NULL,
"data_type" "custom_field_data_type" NOT NULL,
"options" jsonb,
"is_primary" boolean DEFAULT false NOT NULL,
"show_in_profile" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "custom_field_value" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"field_def_id" uuid NOT NULL,
"record_id" uuid NOT NULL,
"value" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "enrollment_token" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"purpose" "enrollment_token_purpose" NOT NULL,
"token_uuid" uuid DEFAULT gen_random_uuid() NOT NULL,
"used_at" timestamp with time zone,
"expires_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "enrollment_token_token_uuid_unique" UNIQUE("token_uuid")
);
--> statement-breakpoint
CREATE TABLE "parent_link" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"relation" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "parent_link_student_id_unique" UNIQUE("student_id")
);
--> statement-breakpoint
CREATE TABLE "registrar_membership" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"school_id" uuid NOT NULL,
"permissions" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "school" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"name" text NOT NULL,
"code" text,
"address" text,
"subscription_id" uuid,
"status" text DEFAULT 'active' NOT NULL,
"grade_release_policy" "grade_release_policy" DEFAULT 'per_subject_on_submit' NOT NULL,
"custom_domain" text,
"hosting_type" "hosting_type" DEFAULT 'managed' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "student" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"first_name" text NOT NULL,
"last_name" text NOT NULL,
"avatar_s3_key" text,
"student_number" text,
"national_id" text,
"display_key_field" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "student_account" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "student_account_student_id_unique" UNIQUE("student_id")
);
--> statement-breakpoint
CREATE TABLE "teacher_membership" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"status" "membership_status" DEFAULT 'active' NOT NULL,
"teacher_code" text,
"code_locked" boolean DEFAULT false NOT NULL,
"joined_at" timestamp with time zone DEFAULT now() NOT NULL,
"left_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "workspace" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"owner_account_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "academic_term" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"year" integer NOT NULL,
"semester" integer NOT NULL,
"label" text NOT NULL,
"start_date" date,
"end_date" date,
"is_active" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "classroom" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"academic_term_id" uuid NOT NULL,
"name" text NOT NULL,
"grade_level" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "enrollment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"classroom_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"number" integer,
"start_date" date,
"end_date" date,
"status" "enrollment_status" DEFAULT 'active' NOT NULL,
"end_reason" "enrollment_end_reason",
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "enrollment_change_log" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"from_classroom_id" uuid,
"to_classroom_id" uuid,
"change_type" "enrollment_change_type" NOT NULL,
"effective_date" date,
"reason" text,
"actor_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "homeroom_assignment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teacher_membership_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"assigned_by" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "homeroom_permission" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"classroom_id" uuid NOT NULL,
"data_type" "homeroom_data_type" NOT NULL,
"can_view" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "promotion_run" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid NOT NULL,
"from_term_id" uuid NOT NULL,
"to_term_id" uuid NOT NULL,
"class_mapping" jsonb,
"ran_by" uuid,
"ran_at" timestamp with time zone DEFAULT now() NOT NULL,
"reversible" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "study_suspension" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"start_date" date NOT NULL,
"expected_return" date,
"end_date" date,
"reason" text,
"status" "study_suspension_status" DEFAULT 'active' NOT NULL,
"recorded_by" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "subject" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"name" text NOT NULL,
"code" text,
"score_type" text,
"credit_units" numeric(4, 2),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "teaching_assignment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teacher_membership_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "timetable_slot" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"day_of_week" integer NOT NULL,
"period_no" integer,
"start_time" time,
"end_time" time,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "custom_field_value" ADD CONSTRAINT "custom_field_value_field_def_id_custom_field_def_id_fk" FOREIGN KEY ("field_def_id") REFERENCES "public"."custom_field_def"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment_token" ADD CONSTRAINT "enrollment_token_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "parent_link" ADD CONSTRAINT "parent_link_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "parent_link" ADD CONSTRAINT "parent_link_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "registrar_membership" ADD CONSTRAINT "registrar_membership_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "registrar_membership" ADD CONSTRAINT "registrar_membership_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student" ADD CONSTRAINT "student_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student" ADD CONSTRAINT "student_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_account" ADD CONSTRAINT "student_account_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "student_account" ADD CONSTRAINT "student_account_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teacher_membership" ADD CONSTRAINT "teacher_membership_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teacher_membership" ADD CONSTRAINT "teacher_membership_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teacher_membership" ADD CONSTRAINT "teacher_membership_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "workspace" ADD CONSTRAINT "workspace_owner_account_id_account_id_fk" FOREIGN KEY ("owner_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "academic_term" ADD CONSTRAINT "academic_term_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "academic_term" ADD CONSTRAINT "academic_term_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom" ADD CONSTRAINT "classroom_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom" ADD CONSTRAINT "classroom_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "classroom" ADD CONSTRAINT "classroom_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment" ADD CONSTRAINT "enrollment_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment" ADD CONSTRAINT "enrollment_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment_change_log" ADD CONSTRAINT "enrollment_change_log_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment_change_log" ADD CONSTRAINT "enrollment_change_log_from_classroom_id_classroom_id_fk" FOREIGN KEY ("from_classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment_change_log" ADD CONSTRAINT "enrollment_change_log_to_classroom_id_classroom_id_fk" FOREIGN KEY ("to_classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "enrollment_change_log" ADD CONSTRAINT "enrollment_change_log_actor_account_id_account_id_fk" FOREIGN KEY ("actor_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "homeroom_assignment" ADD CONSTRAINT "homeroom_assignment_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "homeroom_assignment" ADD CONSTRAINT "homeroom_assignment_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "homeroom_assignment" ADD CONSTRAINT "homeroom_assignment_assigned_by_account_id_fk" FOREIGN KEY ("assigned_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "homeroom_permission" ADD CONSTRAINT "homeroom_permission_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "promotion_run" ADD CONSTRAINT "promotion_run_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "promotion_run" ADD CONSTRAINT "promotion_run_from_term_id_academic_term_id_fk" FOREIGN KEY ("from_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "promotion_run" ADD CONSTRAINT "promotion_run_to_term_id_academic_term_id_fk" FOREIGN KEY ("to_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "promotion_run" ADD CONSTRAINT "promotion_run_ran_by_account_id_fk" FOREIGN KEY ("ran_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "study_suspension" ADD CONSTRAINT "study_suspension_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "study_suspension" ADD CONSTRAINT "study_suspension_recorded_by_account_id_fk" FOREIGN KEY ("recorded_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject" ADD CONSTRAINT "subject_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "subject" ADD CONSTRAINT "subject_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teaching_assignment" ADD CONSTRAINT "teaching_assignment_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teaching_assignment" ADD CONSTRAINT "teaching_assignment_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "teaching_assignment" ADD CONSTRAINT "teaching_assignment_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "timetable_slot" ADD CONSTRAINT "timetable_slot_teaching_assignment_id_teaching_assignment_id_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;

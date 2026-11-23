CREATE TYPE "public"."period_kind" AS ENUM('class', 'break', 'activity');--> statement-breakpoint
CREATE TYPE "public"."leave_request_status" AS ENUM('submitted', 'approved', 'rejected');--> statement-breakpoint
CREATE TYPE "public"."leave_type" AS ENUM('sick', 'personal');--> statement-breakpoint
CREATE TYPE "public"."billing_event_type" AS ENUM('subscribe', 'renew', 'cancel', 'resume', 'plan_change', 'trial_start', 'payment_failed', 'refund');--> statement-breakpoint
CREATE TYPE "public"."omr_scan_status" AS ENUM('pending', 'matched', 'needs_review', 'applied', 'rejected');--> statement-breakpoint
CREATE TYPE "public"."support_message_author" AS ENUM('user', 'staff');--> statement-breakpoint
CREATE TYPE "public"."support_ticket_category" AS ENUM('question', 'bug', 'billing', 'account', 'feature', 'other');--> statement-breakpoint
CREATE TYPE "public"."support_ticket_priority" AS ENUM('low', 'normal', 'high');--> statement-breakpoint
CREATE TYPE "public"."support_ticket_status" AS ENUM('open', 'answered', 'resolved', 'closed');--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE 'support_reply';--> statement-breakpoint
CREATE TABLE "email_change_log" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"old_email" text NOT NULL,
"old_email_verified" boolean NOT NULL,
"new_email" text NOT NULL,
"changed_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "period_definition" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid,
"workspace_id" uuid,
"period_no" integer NOT NULL,
"label" text,
"kind" "period_kind" DEFAULT 'class' NOT NULL,
"start_time" time NOT NULL,
"end_time" time NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "period_definition_workspace_period_uq" UNIQUE("workspace_id","period_no")
);
--> statement-breakpoint
CREATE TABLE "term_period_override" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"academic_term_id" uuid NOT NULL,
"period_no" integer NOT NULL,
"start_time" time NOT NULL,
"end_time" time NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "term_period_override_term_period_uq" UNIQUE("academic_term_id","period_no")
);
--> statement-breakpoint
CREATE TABLE "leave_request" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"student_id" uuid NOT NULL,
"requested_by_account_id" uuid NOT NULL,
"type" "leave_type" NOT NULL,
"start_date" date NOT NULL,
"end_date" date NOT NULL,
"reason" text NOT NULL,
"attachment_s3_key" text,
"attachments" jsonb,
"status" "leave_request_status" DEFAULT 'submitted' NOT NULL,
"reviewed_by" uuid,
"reviewed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "billing_event" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"subscription_id" uuid,
"type" "billing_event_type" NOT NULL,
"data" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "audit_log" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"actor_account_id" uuid NOT NULL,
"action" text NOT NULL,
"target_type" text,
"target_id" uuid,
"metadata" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "plan_catalog" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"plan" text NOT NULL,
"caps" jsonb,
"features" jsonb,
"card_features" jsonb,
"price_month_thb" integer,
"price_year_thb" integer,
"promo_month_thb" integer,
"promo_year_thb" integer,
"stripe_price_month" text,
"stripe_price_year" text,
"stripe_price_promo_month" text,
"stripe_price_promo_year" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "plan_catalog_plan_unique" UNIQUE("plan")
);
--> statement-breakpoint
CREATE TABLE "platform_admin" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"role" text DEFAULT 'admin' NOT NULL,
"note" text,
"granted_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "platform_admin_account_id_unique" UNIQUE("account_id")
);
--> statement-breakpoint
CREATE TABLE "platform_setting" (
"key" text PRIMARY KEY NOT NULL,
"value" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "gift_code" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"batch_id" uuid NOT NULL,
"code" text NOT NULL,
"redeemed_count" integer DEFAULT 0 NOT NULL,
"is_active" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "gift_code_code_unique" UNIQUE("code")
);
--> statement-breakpoint
CREATE TABLE "gift_code_batch" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"label" text NOT NULL,
"plan" text NOT NULL,
"duration_months" integer NOT NULL,
"max_redemptions_per_code" integer,
"valid_from" timestamp with time zone,
"valid_until" timestamp with time zone,
"quantity" integer NOT NULL,
"note" text,
"is_active" boolean DEFAULT true NOT NULL,
"created_by_account_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "gift_code_redemption" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"gift_code_id" uuid NOT NULL,
"batch_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"subscription_id" uuid,
"redeemed_at" timestamp with time zone DEFAULT now() NOT NULL,
"metadata" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "document_template" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"kind" text NOT NULL,
"name" text NOT NULL,
"spec" jsonb NOT NULL,
"is_default" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "omr_scan" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"omr_sheet_id" uuid NOT NULL,
"assessment_id" uuid,
"student_id" uuid,
"detected_id" jsonb,
"answers" jsonb,
"fills" jsonb,
"score" numeric(8, 2),
"status" "omr_scan_status" DEFAULT 'pending' NOT NULL,
"confidence" numeric(5, 4),
"captured_at" timestamp with time zone,
"applied_at" timestamp with time zone,
"image_key" text,
"retain_until" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "omr_scan_sheet_student_uq" UNIQUE("omr_sheet_id","student_id")
);
--> statement-breakpoint
CREATE TABLE "omr_sheet" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"assessment_id" uuid,
"set_code" text,
"title" text NOT NULL,
"paper_size" text DEFAULT 'A4' NOT NULL,
"spec" jsonb NOT NULL,
"answer_key" jsonb,
"total_points" numeric(8, 2),
"page_count" integer DEFAULT 1 NOT NULL,
"printed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "certificate_batch" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"template_id" uuid NOT NULL,
"name" text,
"source" text DEFAULT 'roster' NOT NULL,
"recipient_count" integer DEFAULT 0 NOT NULL,
"numbering_snapshot" jsonb,
"spec_snapshot" jsonb,
"paper_snapshot" jsonb,
"bg_s3_key" text,
"bg_width" integer,
"bg_height" integer,
"status" text DEFAULT 'draft' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "certificate_counter" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"series_key" text NOT NULL,
"year" integer DEFAULT 0 NOT NULL,
"current_seq" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "certificate_counter_series_uq" UNIQUE("workspace_id","series_key","year")
);
--> statement-breakpoint
CREATE TABLE "certificate_issuance" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"batch_id" uuid NOT NULL,
"template_id" uuid NOT NULL,
"student_id" uuid,
"recipient_data" jsonb,
"cert_number" text,
"cert_seq" integer,
"output_s3_key" text,
"issued_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "certificate_template" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"name" text NOT NULL,
"background_s3_key" text NOT NULL,
"bg_width" integer,
"bg_height" integer,
"paper" jsonb,
"spec" jsonb NOT NULL,
"thumbnail_s3_key" text,
"is_archived" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "support_ticket" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"subject" text NOT NULL,
"category" "support_ticket_category" DEFAULT 'question' NOT NULL,
"status" "support_ticket_status" DEFAULT 'open' NOT NULL,
"priority" "support_ticket_priority" DEFAULT 'normal' NOT NULL,
"assigned_to_account_id" uuid,
"last_message_at" timestamp with time zone DEFAULT now() NOT NULL,
"last_message_author" "support_message_author" DEFAULT 'user' NOT NULL,
"user_last_viewed_at" timestamp with time zone,
"staff_last_viewed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "support_ticket_message" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"ticket_id" uuid NOT NULL,
"author_account_id" uuid NOT NULL,
"author_role" "support_message_author" NOT NULL,
"body" text NOT NULL,
"attachments" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "rate_limit" (
"key" text NOT NULL,
"window_start" timestamp with time zone NOT NULL,
"count" integer DEFAULT 0 NOT NULL,
CONSTRAINT "rate_limit_key_window_start_pk" PRIMARY KEY("key","window_start")
);
--> statement-breakpoint
UPDATE "timetable_slot" AS ts
SET "period_no" = 9000 + sub.rn
FROM (
SELECT "id", row_number() OVER (ORDER BY "id") AS rn
FROM "timetable_slot"
WHERE "period_no" IS NULL
) AS sub
WHERE ts."id" = sub."id";
--> statement-breakpoint
ALTER TABLE "timetable_slot" ALTER COLUMN "period_no" SET NOT NULL;
ALTER TABLE "class_join_code" ALTER COLUMN "is_active" SET DEFAULT false;
ALTER TABLE "account" ADD COLUMN "help_state" jsonb;
ALTER TABLE "account" ADD COLUMN "deletion_requested_at" timestamp with time zone;
ALTER TABLE "account" ADD COLUMN "deletion_scheduled_at" timestamp with time zone;
ALTER TABLE "account" ADD COLUMN "deletion_requested_by_account_id" uuid;
ALTER TABLE "account" ADD COLUMN "anonymized_at" timestamp with time zone;
ALTER TABLE "workspace" ADD COLUMN "school_name" text;
ALTER TABLE "workspace" ADD COLUMN "school_logo_s3_key" text;
ALTER TABLE "workspace" ADD COLUMN "omr_store_images" boolean DEFAULT false NOT NULL;
ALTER TABLE "workspace" ADD COLUMN "omr_store_prompt_dismissed" boolean DEFAULT false NOT NULL;
ALTER TABLE "email_change_log" ADD CONSTRAINT "email_change_log_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "period_definition" ADD CONSTRAINT "period_definition_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "period_definition" ADD CONSTRAINT "period_definition_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "term_period_override" ADD CONSTRAINT "term_period_override_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "leave_request" ADD CONSTRAINT "leave_request_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "leave_request" ADD CONSTRAINT "leave_request_requested_by_account_id_account_id_fk" FOREIGN KEY ("requested_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "leave_request" ADD CONSTRAINT "leave_request_reviewed_by_account_id_fk" FOREIGN KEY ("reviewed_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "billing_event" ADD CONSTRAINT "billing_event_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "billing_event" ADD CONSTRAINT "billing_event_subscription_id_subscription_id_fk" FOREIGN KEY ("subscription_id") REFERENCES "public"."subscription"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "audit_log" ADD CONSTRAINT "audit_log_actor_account_id_account_id_fk" FOREIGN KEY ("actor_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "platform_admin" ADD CONSTRAINT "platform_admin_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "platform_admin" ADD CONSTRAINT "platform_admin_granted_by_account_id_account_id_fk" FOREIGN KEY ("granted_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code" ADD CONSTRAINT "gift_code_batch_id_gift_code_batch_id_fk" FOREIGN KEY ("batch_id") REFERENCES "public"."gift_code_batch"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code_batch" ADD CONSTRAINT "gift_code_batch_created_by_account_id_account_id_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code_redemption" ADD CONSTRAINT "gift_code_redemption_gift_code_id_gift_code_id_fk" FOREIGN KEY ("gift_code_id") REFERENCES "public"."gift_code"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code_redemption" ADD CONSTRAINT "gift_code_redemption_batch_id_gift_code_batch_id_fk" FOREIGN KEY ("batch_id") REFERENCES "public"."gift_code_batch"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code_redemption" ADD CONSTRAINT "gift_code_redemption_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "gift_code_redemption" ADD CONSTRAINT "gift_code_redemption_subscription_id_subscription_id_fk" FOREIGN KEY ("subscription_id") REFERENCES "public"."subscription"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "document_template" ADD CONSTRAINT "document_template_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "omr_scan" ADD CONSTRAINT "omr_scan_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "omr_scan" ADD CONSTRAINT "omr_scan_omr_sheet_id_omr_sheet_id_fk" FOREIGN KEY ("omr_sheet_id") REFERENCES "public"."omr_sheet"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "omr_scan" ADD CONSTRAINT "omr_scan_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "omr_scan" ADD CONSTRAINT "omr_scan_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "omr_sheet" ADD CONSTRAINT "omr_sheet_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "omr_sheet" ADD CONSTRAINT "omr_sheet_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_batch" ADD CONSTRAINT "certificate_batch_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_batch" ADD CONSTRAINT "certificate_batch_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_batch" ADD CONSTRAINT "certificate_batch_template_id_certificate_template_id_fk" FOREIGN KEY ("template_id") REFERENCES "public"."certificate_template"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_counter" ADD CONSTRAINT "certificate_counter_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_issuance" ADD CONSTRAINT "certificate_issuance_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_issuance" ADD CONSTRAINT "certificate_issuance_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_issuance" ADD CONSTRAINT "certificate_issuance_batch_id_certificate_batch_id_fk" FOREIGN KEY ("batch_id") REFERENCES "public"."certificate_batch"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_issuance" ADD CONSTRAINT "certificate_issuance_template_id_certificate_template_id_fk" FOREIGN KEY ("template_id") REFERENCES "public"."certificate_template"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_issuance" ADD CONSTRAINT "certificate_issuance_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_template" ADD CONSTRAINT "certificate_template_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "certificate_template" ADD CONSTRAINT "certificate_template_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "support_ticket" ADD CONSTRAINT "support_ticket_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "support_ticket" ADD CONSTRAINT "support_ticket_assigned_to_account_id_account_id_fk" FOREIGN KEY ("assigned_to_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "support_ticket_message" ADD CONSTRAINT "support_ticket_message_ticket_id_support_ticket_id_fk" FOREIGN KEY ("ticket_id") REFERENCES "public"."support_ticket"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "support_ticket_message" ADD CONSTRAINT "support_ticket_message_author_account_id_account_id_fk" FOREIGN KEY ("author_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "email_change_log_account_idx" ON "email_change_log" USING btree ("account_id","changed_at");
CREATE INDEX "leave_request_student_idx" ON "leave_request" USING btree ("student_id");
CREATE INDEX "leave_request_status_idx" ON "leave_request" USING btree ("status");
CREATE INDEX "billing_event_account_idx" ON "billing_event" USING btree ("account_id");
CREATE INDEX "audit_log_actor_idx" ON "audit_log" USING btree ("actor_account_id");
CREATE INDEX "audit_log_action_idx" ON "audit_log" USING btree ("action");
CREATE INDEX "audit_log_target_idx" ON "audit_log" USING btree ("target_type","target_id");
CREATE INDEX "platform_admin_account_idx" ON "platform_admin" USING btree ("account_id");
CREATE INDEX "gift_code_batch_idx" ON "gift_code" USING btree ("batch_id");
CREATE INDEX "gift_code_batch_created_idx" ON "gift_code_batch" USING btree ("created_at");
CREATE UNIQUE INDEX "gift_code_redemption_code_account_uq" ON "gift_code_redemption" USING btree ("gift_code_id","account_id");
CREATE INDEX "gift_code_redemption_account_idx" ON "gift_code_redemption" USING btree ("account_id");
CREATE INDEX "gift_code_redemption_batch_idx" ON "gift_code_redemption" USING btree ("batch_id");
CREATE INDEX "omr_scan_sheet_idx" ON "omr_scan" USING btree ("omr_sheet_id");
CREATE INDEX "omr_scan_workspace_status_idx" ON "omr_scan" USING btree ("workspace_id","status");
CREATE INDEX "omr_scan_student_idx" ON "omr_scan" USING btree ("student_id");
CREATE INDEX "certificate_batch_workspace_idx" ON "certificate_batch" USING btree ("workspace_id");
CREATE INDEX "certificate_batch_template_idx" ON "certificate_batch" USING btree ("template_id");
CREATE INDEX "certificate_issuance_workspace_batch_idx" ON "certificate_issuance" USING btree ("workspace_id","batch_id");
CREATE INDEX "certificate_issuance_student_idx" ON "certificate_issuance" USING btree ("student_id");
CREATE INDEX "certificate_issuance_template_idx" ON "certificate_issuance" USING btree ("template_id");
CREATE INDEX "certificate_template_workspace_idx" ON "certificate_template" USING btree ("workspace_id");
CREATE INDEX "support_ticket_account_idx" ON "support_ticket" USING btree ("account_id","status");
CREATE INDEX "support_ticket_status_idx" ON "support_ticket" USING btree ("status","last_message_at");
CREATE INDEX "support_message_ticket_idx" ON "support_ticket_message" USING btree ("ticket_id","created_at");
ALTER TABLE "timetable_slot" DROP COLUMN "start_time";
ALTER TABLE "timetable_slot" DROP COLUMN "end_time";

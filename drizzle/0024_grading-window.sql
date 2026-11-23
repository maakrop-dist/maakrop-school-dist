CREATE TYPE "public"."grading_window_kind" AS ENUM('submit', 'fix');--> statement-breakpoint
CREATE TYPE "public"."grading_window_mode" AS ENUM('open', 'closed', 'scheduled');--> statement-breakpoint
CREATE TABLE "grading_window" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid NOT NULL,
"academic_term_id" uuid NOT NULL,
"kind" "grading_window_kind" NOT NULL,
"mode" "grading_window_mode" DEFAULT 'scheduled' NOT NULL,
"opens_at" timestamp with time zone,
"closes_at" timestamp with time zone,
"note" text,
"updated_by" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "grading_window_exception" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid NOT NULL,
"academic_term_id" uuid NOT NULL,
"kind" "grading_window_kind" NOT NULL,
"teacher_membership_id" uuid NOT NULL,
"ref_type" "submission_ref_type",
"ref_id" uuid,
"opens_at" timestamp with time zone NOT NULL,
"closes_at" timestamp with time zone NOT NULL,
"reason" text,
"created_by" uuid NOT NULL,
"revoked_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "grading_window" ADD CONSTRAINT "grading_window_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_window" ADD CONSTRAINT "grading_window_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_window" ADD CONSTRAINT "grading_window_updated_by_account_id_fk" FOREIGN KEY ("updated_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_window_exception" ADD CONSTRAINT "grading_window_exception_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_window_exception" ADD CONSTRAINT "grading_window_exception_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_window_exception" ADD CONSTRAINT "grading_window_exception_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grading_window_exception" ADD CONSTRAINT "grading_window_exception_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE UNIQUE INDEX "grading_window_unit_uq" ON "grading_window" USING btree ("school_id","academic_term_id","kind");
CREATE INDEX "grading_window_school_idx" ON "grading_window" USING btree ("school_id");
CREATE INDEX "grading_window_exception_school_idx" ON "grading_window_exception" USING btree ("school_id","academic_term_id");
CREATE INDEX "grading_window_exception_teacher_idx" ON "grading_window_exception" USING btree ("teacher_membership_id");

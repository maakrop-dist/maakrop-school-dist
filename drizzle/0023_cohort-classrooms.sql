CREATE TYPE "public"."cohort_member_status" AS ENUM('active', 'suspended', 'left');--> statement-breakpoint
CREATE TYPE "public"."cohort_status" AS ENUM('active', 'graduated', 'ended');--> statement-breakpoint
CREATE TABLE "cohort_classroom" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"education_level" "education_level" NOT NULL,
"entry_grade_number" integer NOT NULL,
"entry_year" integer NOT NULL,
"room_number" integer NOT NULL,
"name" text,
"status" "cohort_status" DEFAULT 'active' NOT NULL,
"ended_year" integer,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "cohort_classroom_entry_uq" UNIQUE("workspace_id","education_level","entry_grade_number","entry_year","room_number"),
CONSTRAINT "cohort_classroom_entry_ck" CHECK ((education_level = 'kindergarten' AND entry_grade_number = 1) OR (education_level IN ('primary', 'secondary') AND entry_grade_number IN (1, 4)))
);
--> statement-breakpoint
CREATE TABLE "cohort_member" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"cohort_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"number" integer,
"status" "cohort_member_status" DEFAULT 'active' NOT NULL,
"end_reason" "enrollment_end_reason",
"effective_date" date,
"note" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "cohort_member_cohort_student_uq" UNIQUE("cohort_id","student_id")
);
--> statement-breakpoint
ALTER TABLE "classroom" ADD COLUMN "cohort_id" uuid;
ALTER TABLE "cohort_classroom" ADD CONSTRAINT "cohort_classroom_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "cohort_classroom" ADD CONSTRAINT "cohort_classroom_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "cohort_member" ADD CONSTRAINT "cohort_member_cohort_id_cohort_classroom_id_fk" FOREIGN KEY ("cohort_id") REFERENCES "public"."cohort_classroom"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "cohort_member" ADD CONSTRAINT "cohort_member_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
CREATE UNIQUE INDEX "cohort_member_one_active_uq" ON "cohort_member" USING btree ("student_id") WHERE "cohort_member"."status" <> 'left';--> statement-breakpoint
CREATE INDEX "cohort_member_cohort_idx" ON "cohort_member" USING btree ("cohort_id");
ALTER TABLE "classroom" ADD CONSTRAINT "classroom_cohort_id_cohort_classroom_id_fk" FOREIGN KEY ("cohort_id") REFERENCES "public"."cohort_classroom"("id") ON DELETE no action ON UPDATE no action;
CREATE UNIQUE INDEX "classroom_term_cohort_uq" ON "classroom" USING btree ("academic_term_id","cohort_id") WHERE "classroom"."cohort_id" IS NOT NULL;

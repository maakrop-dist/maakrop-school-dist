CREATE TYPE "public"."attendance_marked_via" AS ENUM('manual', 'scan', 'bulk');--> statement-breakpoint
CREATE TYPE "public"."attendance_mode" AS ENUM('roll_call', 'list', 'scan');--> statement-breakpoint
CREATE TYPE "public"."attendance_session_status" AS ENUM('open', 'closed', 'submitted');--> statement-breakpoint
CREATE TYPE "public"."attendance_status" AS ENUM('present', 'leave', 'late', 'absent', 'unmarked');--> statement-breakpoint
CREATE TABLE "attendance_record" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"session_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"status" "attendance_status" DEFAULT 'unmarked' NOT NULL,
"marked_at" timestamp with time zone,
"marked_via" "attendance_marked_via",
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "attendance_session" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teacher_membership_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"date" date NOT NULL,
"period_no" integer,
"mode" "attendance_mode" DEFAULT 'list' NOT NULL,
"status" "attendance_session_status" DEFAULT 'open' NOT NULL,
"is_override" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "attendance_record" ADD CONSTRAINT "attendance_record_session_id_attendance_session_id_fk" FOREIGN KEY ("session_id") REFERENCES "public"."attendance_session"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "attendance_record" ADD CONSTRAINT "attendance_record_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "attendance_session" ADD CONSTRAINT "attendance_session_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "attendance_session" ADD CONSTRAINT "attendance_session_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "attendance_session" ADD CONSTRAINT "attendance_session_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;

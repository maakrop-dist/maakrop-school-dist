CREATE TABLE "assessment_group" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"assessment_id" uuid NOT NULL,
"name" text NOT NULL,
"color_idx" integer DEFAULT 0 NOT NULL,
"position" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "assessment_group_member" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"group_id" uuid NOT NULL,
"assessment_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "assessment_group_member_assessment_student_uq" UNIQUE("assessment_id","student_id")
);
--> statement-breakpoint
ALTER TABLE "assessment" ADD COLUMN "is_group_work" boolean DEFAULT false NOT NULL;
ALTER TABLE "assessment_group" ADD CONSTRAINT "assessment_group_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "assessment_group_member" ADD CONSTRAINT "assessment_group_member_group_id_assessment_group_id_fk" FOREIGN KEY ("group_id") REFERENCES "public"."assessment_group"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "assessment_group_member" ADD CONSTRAINT "assessment_group_member_assessment_id_assessment_id_fk" FOREIGN KEY ("assessment_id") REFERENCES "public"."assessment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "assessment_group_member" ADD CONSTRAINT "assessment_group_member_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;

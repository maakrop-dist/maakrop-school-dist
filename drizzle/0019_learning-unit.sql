CREATE TYPE "public"."unit_part" AS ENUM('before_mid', 'midterm', 'after_mid', 'final');--> statement-breakpoint
CREATE TABLE "learning_unit" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"subject_id" uuid NOT NULL,
"unit_no" integer NOT NULL,
"name" text NOT NULL,
"part" "unit_part" DEFAULT 'before_mid' NOT NULL,
"indicators" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "learning_unit_subject_no_uq" UNIQUE("subject_id","unit_no")
);
--> statement-breakpoint
ALTER TABLE "assessment" ADD COLUMN "unit_id" uuid;
ALTER TABLE "learning_unit" ADD CONSTRAINT "learning_unit_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "learning_unit" ADD CONSTRAINT "learning_unit_subject_id_subject_id_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE cascade ON UPDATE no action;
CREATE INDEX "learning_unit_subject_idx" ON "learning_unit" USING btree ("subject_id");
ALTER TABLE "assessment" ADD CONSTRAINT "assessment_unit_id_learning_unit_id_fk" FOREIGN KEY ("unit_id") REFERENCES "public"."learning_unit"("id") ON DELETE set null ON UPDATE no action;

CREATE TYPE "public"."academic_standing" AS ENUM('professional', 'senior_professional', 'expert', 'senior_expert');
--> statement-breakpoint
CREATE TABLE "school_staff_position" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"school_id" uuid NOT NULL,
"name" text NOT NULL,
"system_key" text,
"sort_order" integer DEFAULT 0 NOT NULL,
"archived_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "school_staff_position_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "school"("id"),
CONSTRAINT "school_staff_position_school_uq" UNIQUE("id","school_id"),
CONSTRAINT "school_staff_position_name_ck" CHECK (length(btrim("name")) BETWEEN 1 AND 80)
);
--> statement-breakpoint
CREATE INDEX "school_staff_position_school_idx" ON "school_staff_position" USING btree ("school_id","sort_order");
--> statement-breakpoint
CREATE UNIQUE INDEX "school_staff_position_name_uq" ON "school_staff_position" USING btree ("school_id",lower("name")) WHERE "archived_at" IS NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX "school_staff_position_system_uq" ON "school_staff_position" USING btree ("school_id","system_key") WHERE "system_key" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "teacher_membership" ADD COLUMN "position_id" uuid;
--> statement-breakpoint
ALTER TABLE "teacher_membership" ADD COLUMN "academic_standing" "academic_standing";
--> statement-breakpoint
ALTER TABLE "teacher_membership" ADD COLUMN "learning_areas" "learning_area"[] DEFAULT '{}'::learning_area[] NOT NULL;
--> statement-breakpoint
ALTER TABLE "teacher_membership" ADD CONSTRAINT "teacher_membership_position_fk" FOREIGN KEY ("position_id","school_id") REFERENCES "school_staff_position"("id","school_id");
--> statement-breakpoint
ALTER TABLE "teacher_membership" ADD CONSTRAINT "teacher_membership_position_school_ck" CHECK ("position_id" IS NULL OR "school_id" IS NOT NULL);
--> statement-breakpoint
ALTER TABLE "teacher_membership" ADD CONSTRAINT "teacher_membership_learning_areas_ck" CHECK (cardinality("learning_areas") <= 8);
--> statement-breakpoint
CREATE INDEX "teacher_membership_position_idx" ON "teacher_membership" USING btree ("school_id","position_id") WHERE "position_id" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE school_staff_position ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE school_staff_position FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON school_staff_position FROM PUBLIC,app_rls,maakrop_service;
--> statement-breakpoint
GRANT SELECT,INSERT,UPDATE ON school_staff_position TO app_rls;
--> statement-breakpoint
CREATE POLICY school_staff_position_read ON school_staff_position FOR SELECT TO app_rls USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
CREATE POLICY school_staff_position_insert ON school_staff_position FOR INSERT TO app_rls WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY school_staff_position_update ON school_staff_position FOR UPDATE TO app_rls USING (app_can_manage_school(school_id)) WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_staff_position
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id))
WITH CHECK (app_host_allows_school(school_id));

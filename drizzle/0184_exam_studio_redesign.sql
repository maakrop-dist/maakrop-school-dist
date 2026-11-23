ALTER TABLE "exam" ADD COLUMN "instructions" jsonb;
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_instructions_ck"
CHECK ("instructions" IS NULL OR (jsonb_typeof("instructions") = 'object' AND "instructions" ->> 'type' = 'doc'));
--> statement-breakpoint
ALTER TABLE "exam" ADD COLUMN "cover" jsonb;
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_cover_ck" CHECK ("cover" IS NULL OR jsonb_typeof("cover") = 'object');
--> statement-breakpoint
ALTER TABLE "exam" ADD COLUMN "default_choice_count" smallint DEFAULT 2 NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_default_choice_count_ck" CHECK ("default_choice_count" BETWEEN 2 AND 6);
--> statement-breakpoint
ALTER TABLE "exam" ADD COLUMN "identity_fields_default" jsonb;
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_identity_fields_default_ck"
CHECK ("identity_fields_default" IS NULL OR (jsonb_typeof("identity_fields_default") = 'array' AND jsonb_array_length("identity_fields_default") <= 8));
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "identity_fields" jsonb;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_identity_fields_ck"
CHECK ("identity_fields" IS NULL OR (jsonb_typeof("identity_fields") = 'array' AND jsonb_array_length("identity_fields") <= 8));
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "access" text DEFAULT 'anyone' NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_access_ck" CHECK ("access" IN ('anyone', 'accounts_only'));
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "time_limit_minutes" integer;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_time_limit_ck"
CHECK ("time_limit_minutes" IS NULL OR "time_limit_minutes" BETWEEN 1 AND 600);
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "access_code_hash" text;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "require_acknowledgement" boolean DEFAULT false NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "show_points" boolean DEFAULT true NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "default_mode" text DEFAULT 'question' NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_default_mode_ck" CHECK ("default_mode" IN ('question', 'section'));
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "attempt_policy" text DEFAULT 'highest' NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_attempt_policy_ck" CHECK ("attempt_policy" IN ('highest', 'latest'));
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_online_settings_ck"
CHECK ("mode" = 'online' OR ("time_limit_minutes" IS NULL AND "access_code_hash" IS NULL AND NOT "require_acknowledgement"));
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD COLUMN "deadline_at" timestamp with time zone;
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD COLUMN "resume_code_hash" text;
--> statement-breakpoint
CREATE UNIQUE INDEX "exam_attempt_resume_code_uq" ON "exam_attempt" USING btree ("delivery_id", "resume_code_hash")
WHERE "resume_code_hash" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD COLUMN "submitted_by" text;
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_submitted_by_ck"
CHECK ("submitted_by" IS NULL OR "submitted_by" IN ('student', 'timer', 'close'));
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD COLUMN "identity_source" text;
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_identity_source_ck"
CHECK ("identity_source" IS NULL OR "identity_source" IN ('account', 'verified', 'claim', 'teacher'));

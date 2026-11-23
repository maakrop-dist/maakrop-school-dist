ALTER TABLE "exam_grade_run" ADD COLUMN "timeout_policy" text DEFAULT 'skip' NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_grade_run" ADD CONSTRAINT "exam_grade_run_timeout_policy_ck" CHECK ("timeout_policy" IN ('skip', 'pause'));

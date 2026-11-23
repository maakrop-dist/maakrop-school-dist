ALTER TABLE "integration_operation"
ADD COLUMN IF NOT EXISTS "commit_attempted_at" timestamp with time zone;
--> statement-breakpoint
ALTER TABLE "integration_operation"
ADD COLUMN IF NOT EXISTS "commit_attempt_count" integer DEFAULT 0 NOT NULL;
--> statement-breakpoint
ALTER TABLE "integration_operation"
DROP CONSTRAINT IF EXISTS "integration_operation_status_ck";
--> statement-breakpoint
ALTER TABLE "integration_operation"
ADD CONSTRAINT "integration_operation_status_ck"
CHECK ("integration_operation"."status" IN ('previewed', 'committing', 'committed', 'expired', 'abandoned', 'failed'));
--> statement-breakpoint
ALTER TABLE "integration_operation"
DROP CONSTRAINT IF EXISTS "integration_operation_commit_attempt_ck";
--> statement-breakpoint
ALTER TABLE "integration_operation"
ADD CONSTRAINT "integration_operation_commit_attempt_ck"
CHECK ("integration_operation"."commit_attempt_count" >= 0);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_commit_attempt_idx"
ON "integration_operation" ("client_id", "status", "commit_attempt_count");

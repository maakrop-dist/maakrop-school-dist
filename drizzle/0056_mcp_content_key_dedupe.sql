ALTER TABLE "integration_operation"
ADD COLUMN IF NOT EXISTS "content_key" text;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_content_key_idx"
ON "integration_operation" ("account_id", "client_id", "tool_name", "content_key", "created_at")
WHERE "content_key" IS NOT NULL;

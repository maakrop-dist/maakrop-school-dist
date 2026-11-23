CREATE TABLE IF NOT EXISTS "integration_operation_compensation" (
"operation_id" uuid PRIMARY KEY NOT NULL REFERENCES "integration_operation"("id") ON DELETE CASCADE,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"manifest" jsonb NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"expires_at" timestamp with time zone,
"reverted_by_operation_id" uuid REFERENCES "integration_operation"("id") ON DELETE SET NULL,
"reverted_at" timestamp with time zone,
CONSTRAINT "integration_operation_compensation_revert_state_ck" CHECK (("reverted_by_operation_id" IS NULL AND "reverted_at" IS NULL) OR ("reverted_by_operation_id" IS NOT NULL AND "reverted_at" IS NOT NULL))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_compensation_account_created_idx" ON "integration_operation_compensation" ("account_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_compensation_expiry_idx" ON "integration_operation_compensation" ("expires_at") WHERE "expires_at" IS NOT NULL;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_compensation_reverted_by_idx" ON "integration_operation_compensation" ("reverted_by_operation_id") WHERE "reverted_by_operation_id" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "integration_operation_compensation" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_operation_compensation" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS "integration_operation_compensation_account_isolation" ON "integration_operation_compensation";
--> statement-breakpoint
CREATE POLICY "integration_operation_compensation_account_isolation"
ON "integration_operation_compensation"
USING ("account_id" = app_current_account())
WITH CHECK ("account_id" = app_current_account());

ALTER TABLE "integration_privacy_policy" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_privacy_policy" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS "integration_privacy_policy_account_isolation" ON "integration_privacy_policy";
--> statement-breakpoint
CREATE POLICY "integration_privacy_policy_account_isolation"
ON "integration_privacy_policy"
USING (
"account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
)
WITH CHECK (
"account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
);
--> statement-breakpoint
ALTER TABLE "integration_privacy_custom_field" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_privacy_custom_field" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS "integration_privacy_custom_field_account_isolation" ON "integration_privacy_custom_field";
--> statement-breakpoint
CREATE POLICY "integration_privacy_custom_field_account_isolation"
ON "integration_privacy_custom_field"
USING (
EXISTS (
SELECT 1
FROM "integration_privacy_policy" AS "policy"
WHERE "policy"."id" = "integration_privacy_custom_field"."policy_id"
AND "policy"."account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
)
)
WITH CHECK (
EXISTS (
SELECT 1
FROM "integration_privacy_policy" AS "policy"
WHERE "policy"."id" = "integration_privacy_custom_field"."policy_id"
AND "policy"."account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
)
);
--> statement-breakpoint
ALTER TABLE "mcp_export" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "mcp_export" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS "mcp_export_account_isolation" ON "mcp_export";
--> statement-breakpoint
CREATE POLICY "mcp_export_account_isolation"
ON "mcp_export"
USING (
"owner_account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
)
WITH CHECK (
"owner_account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
);
--> statement-breakpoint
ALTER TABLE "integration_operation_verification" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_operation_verification" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS "integration_operation_verification_account_isolation"
ON "integration_operation_verification";
--> statement-breakpoint
CREATE POLICY "integration_operation_verification_account_isolation"
ON "integration_operation_verification"
USING (
"account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
)
WITH CHECK (
"account_id" = NULLIF(current_setting('app.current_account_id', true), '')::uuid
);

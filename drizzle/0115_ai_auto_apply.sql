CREATE TABLE IF NOT EXISTS "ai_write_setting" (
"account_id" uuid PRIMARY KEY NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"auto_apply" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "ai_write_setting" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_write_setting" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_write_setting_self ON ai_write_setting;
CREATE POLICY ai_write_setting_self ON ai_write_setting
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_write_setting" TO app_rls;

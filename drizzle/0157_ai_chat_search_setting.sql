CREATE TABLE IF NOT EXISTS "ai_chat_search_setting" (
"account_id" uuid PRIMARY KEY NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"enabled" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "ai_chat_search_setting" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_chat_search_setting" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_chat_search_setting_self ON ai_chat_search_setting;
CREATE POLICY ai_chat_search_setting_self ON ai_chat_search_setting
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_chat_search_setting" TO app_rls;

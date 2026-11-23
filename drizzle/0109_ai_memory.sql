CREATE TABLE IF NOT EXISTS "ai_memory_setting" (
"account_id" uuid PRIMARY KEY NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"enabled" boolean DEFAULT true NOT NULL,
"last_reviewed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_memory" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"kind" text NOT NULL,
"content" text NOT NULL,
"source_conversation_id" uuid REFERENCES "ai_conversation"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_memory_account_kind_uq" UNIQUE("account_id", "kind"),
CONSTRAINT "ai_memory_kind_ck" CHECK ("kind" IN ('identity', 'priorities', 'interests', 'current_context', 'preferences')),
CONSTRAINT "ai_memory_content_length_ck" CHECK (char_length("content") BETWEEN 1 AND 800)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_memory_account_recent_idx" ON "ai_memory" ("account_id", "updated_at");
--> statement-breakpoint
ALTER TABLE "ai_memory_setting" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_memory_setting" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_memory_setting_self ON ai_memory_setting;
CREATE POLICY ai_memory_setting_self ON ai_memory_setting
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_memory_setting" TO app_rls;
--> statement-breakpoint
ALTER TABLE "ai_memory" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_memory" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_memory_self ON ai_memory;
CREATE POLICY ai_memory_self ON ai_memory
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_memory" TO app_rls;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" DROP CONSTRAINT IF EXISTS "ai_usage_event_kind_ck";
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_kind_ck"
CHECK ("kind" IN ('model', 'summary', 'memory', 'web_search', 'file', 'tool', 'adjustment', 'grant'));

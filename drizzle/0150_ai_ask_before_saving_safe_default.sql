INSERT INTO "ai_write_setting" ("account_id", "ask_before_saving")
SELECT "id", false
FROM "account"
ON CONFLICT ("account_id") DO NOTHING;
ALTER TABLE "ai_write_setting"
ALTER COLUMN "ask_before_saving" SET DEFAULT true;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_message_feedback" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"assistant_message_id" uuid NOT NULL REFERENCES "ai_message"("id") ON DELETE CASCADE,
"rating" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_message_feedback_rating_ck" CHECK ("rating" IN ('up', 'down'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_message_feedback_account_message_uq"
ON "ai_message_feedback" ("account_id", "assistant_message_id");
CREATE INDEX IF NOT EXISTS "ai_message_feedback_account_recent_idx"
ON "ai_message_feedback" ("account_id", "updated_at");
CREATE INDEX IF NOT EXISTS "ai_message_feedback_rating_recent_idx"
ON "ai_message_feedback" ("rating", "updated_at");
--> statement-breakpoint
ALTER TABLE "ai_message_feedback" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_message_feedback" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_message_feedback_self ON ai_message_feedback;
CREATE POLICY ai_message_feedback_self ON ai_message_feedback
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (
account_id = current_setting('app.current_account_id', true)::uuid
AND EXISTS (
SELECT 1
FROM ai_message AS target
WHERE target.id = assistant_message_id
AND target.account_id = ai_message_feedback.account_id
AND target.role = 'assistant'
AND target.is_active = true
AND target.status IN ('complete', 'stopped')
)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_message_feedback" TO app_rls;
--> statement-breakpoint
DELETE FROM "integration_privacy_custom_field"
WHERE "policy_id" IN (
SELECT "id"
FROM "integration_privacy_policy"
WHERE "client_id" = 'maakrop-web'
);
--> statement-breakpoint
UPDATE "integration_privacy_policy"
SET
"identity_visibility" = 'masked',
"expose_student_number" = false,
"custom_field_mode" = 'none',
"warning_acknowledged_at" = NULL,
"policy_version" = 2,
"updated_at" = now()
WHERE "client_id" = 'maakrop-web';

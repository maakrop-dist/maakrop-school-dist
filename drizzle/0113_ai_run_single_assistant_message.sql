CREATE UNIQUE INDEX IF NOT EXISTS "ai_message_run_assistant_uq"
ON "ai_message" ("run_id")
WHERE "run_id" IS NOT NULL AND "role" = 'assistant';

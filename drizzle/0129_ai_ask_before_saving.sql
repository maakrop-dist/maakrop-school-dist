ALTER TABLE "ai_write_setting" ADD COLUMN IF NOT EXISTS "ask_before_saving" boolean NOT NULL DEFAULT false;
UPDATE "ai_write_setting" SET "ask_before_saving" = NOT "auto_apply";
INSERT INTO "ai_write_setting" ("account_id", "ask_before_saving")
SELECT "id", true FROM "account"
ON CONFLICT ("account_id") DO NOTHING;

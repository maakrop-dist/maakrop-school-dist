ALTER TABLE "ai_user_model_option"
ALTER COLUMN "cost_level" DROP DEFAULT,
ALTER COLUMN "cost_level" DROP NOT NULL;
UPDATE "ai_user_model_option"
SET "cost_level" = NULL
WHERE "cost_level" = 3;
ALTER TABLE "ai_user_model_option"
DROP CONSTRAINT IF EXISTS "ai_user_model_option_cost_ck";
ALTER TABLE "ai_user_model_option"
ADD CONSTRAINT "ai_user_model_option_cost_ck"
CHECK ("cost_level" IS NULL OR "cost_level" BETWEEN 1 AND 5);

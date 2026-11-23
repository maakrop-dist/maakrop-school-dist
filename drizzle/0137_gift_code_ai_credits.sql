ALTER TABLE "gift_code_batch"
ADD COLUMN "ai_credits" integer,
ADD COLUMN "ai_credit_expires_at" timestamp with time zone,
ADD COLUMN "ai_credit_expiry_days" integer;
--> statement-breakpoint
ALTER TABLE "gift_code_batch"
ADD CONSTRAINT "gift_code_batch_reward_ck"
CHECK ("plan" IS NOT NULL OR "badge_id" IS NOT NULL OR "ai_credits" IS NOT NULL);
--> statement-breakpoint
ALTER TABLE "gift_code_batch"
ADD CONSTRAINT "gift_code_batch_ai_credits_ck"
CHECK ("ai_credits" IS NULL OR "ai_credits" > 0);
--> statement-breakpoint
ALTER TABLE "gift_code_batch"
ADD CONSTRAINT "gift_code_batch_ai_expiry_ck"
CHECK (
("ai_credit_expires_at" IS NULL OR "ai_credits" IS NOT NULL)
AND ("ai_credit_expiry_days" IS NULL OR "ai_credits" IS NOT NULL)
AND NOT ("ai_credit_expires_at" IS NOT NULL AND "ai_credit_expiry_days" IS NOT NULL)
);
--> statement-breakpoint
ALTER TABLE "gift_code_batch"
ADD CONSTRAINT "gift_code_batch_ai_expiry_days_ck"
CHECK ("ai_credit_expiry_days" IS NULL OR "ai_credit_expiry_days" BETWEEN 1 AND 3650);

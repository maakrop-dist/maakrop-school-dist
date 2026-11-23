ALTER TABLE "subscription"
ADD COLUMN IF NOT EXISTS "past_due_since" timestamp with time zone,
ADD COLUMN IF NOT EXISTS "dunning_attempt_count" integer DEFAULT 0 NOT NULL;
--> statement-breakpoint
ALTER TABLE "subscription"
DROP CONSTRAINT IF EXISTS "subscription_dunning_attempt_count_nonneg";
--> statement-breakpoint
ALTER TABLE "subscription"
ADD CONSTRAINT "subscription_dunning_attempt_count_nonneg" CHECK ("dunning_attempt_count" >= 0);

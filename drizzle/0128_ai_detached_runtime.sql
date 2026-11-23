ALTER TABLE "ai_run"
ADD COLUMN IF NOT EXISTS "execution_lane" text DEFAULT 'direct' NOT NULL,
ADD COLUMN IF NOT EXISTS "stream_key" text,
ADD COLUMN IF NOT EXISTS "last_event_seq" integer DEFAULT 0 NOT NULL,
ADD COLUMN IF NOT EXISTS "queue_message_id" text,
ADD COLUMN IF NOT EXISTS "delivery_count" integer DEFAULT 0 NOT NULL,
ADD COLUMN IF NOT EXISTS "lease_id" uuid,
ADD COLUMN IF NOT EXISTS "lease_expires_at" timestamp with time zone,
ADD COLUMN IF NOT EXISTS "partial_text" text;
--> statement-breakpoint
ALTER TABLE "ai_run" DROP CONSTRAINT IF EXISTS "ai_run_lane_ck";
--> statement-breakpoint
ALTER TABLE "ai_run"
ADD CONSTRAINT "ai_run_lane_ck" CHECK ("execution_lane" IN ('direct', 'queued', 'durable'));
--> statement-breakpoint
ALTER TABLE "ai_run" DROP CONSTRAINT IF EXISTS "ai_run_delivery_count_ck";
--> statement-breakpoint
ALTER TABLE "ai_run"
ADD CONSTRAINT "ai_run_delivery_count_ck" CHECK ("delivery_count" >= 0);
--> statement-breakpoint
ALTER TABLE "ai_run" DROP CONSTRAINT IF EXISTS "ai_run_last_event_seq_ck";
--> statement-breakpoint
ALTER TABLE "ai_run"
ADD CONSTRAINT "ai_run_last_event_seq_ck" CHECK ("last_event_seq" >= 0);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_run_lease_idx"
ON "ai_run" ("lease_expires_at")
WHERE "status" IN ('queued', 'running');

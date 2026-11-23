ALTER TABLE "platform_communication"
ADD COLUMN IF NOT EXISTS "cover_media_kind" text DEFAULT 'image' NOT NULL;
--> statement-breakpoint
DO $$ BEGIN
ALTER TABLE "platform_communication"
ADD CONSTRAINT "platform_communication_media_kind_ck" CHECK ("cover_media_kind" IN ('image', 'video'));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
ALTER TABLE "platform_communication_recipient"
ADD COLUMN IF NOT EXISTS "cta_clicked_at" timestamp with time zone;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "platform_communication_recipient_engagement_idx"
ON "platform_communication_recipient" ("communication_id", "first_seen_at", "cta_clicked_at");

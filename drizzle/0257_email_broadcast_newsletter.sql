DO $$ BEGIN
CREATE TYPE "email_marketing_preference_status" AS ENUM ('opted_out', 'suppressed');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "email_campaign_status" AS ENUM ('draft', 'ready', 'in_progress', 'completed', 'cancelled');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "email_recipient_status" AS ENUM ('pending', 'sending', 'sent', 'failed', 'skipped');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_marketing_preference" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"status" "email_marketing_preference_status" NOT NULL,
"reason" text,
"email_at_event" text,
"changed_at" timestamp with time zone DEFAULT now() NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "email_marketing_pref_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "email_marketing_preference_account_uq"
ON "email_marketing_preference" ("account_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "email_marketing_preference_status_idx"
ON "email_marketing_preference" ("status");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_template" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"name" text NOT NULL,
"description" text,
"category" text DEFAULT 'newsletter' NOT NULL,
"subject" text DEFAULT '' NOT NULL,
"preview_text" text,
"body_html" text NOT NULL,
"design_json" jsonb,
"is_system" boolean DEFAULT false NOT NULL,
"created_by_account_id" uuid,
"updated_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "email_template_created_by_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "email_template_updated_by_fk" FOREIGN KEY ("updated_by_account_id") REFERENCES "account"("id")
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "email_template_category_idx"
ON "email_template" ("category");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_campaign" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"title" text NOT NULL,
"subject" text NOT NULL,
"preview_text" text,
"body_html" text NOT NULL,
"design_json" jsonb,
"template_id" uuid,
"status" "email_campaign_status" DEFAULT 'draft' NOT NULL,
"audience_filter" jsonb DEFAULT '{}'::jsonb NOT NULL,
"revision" integer DEFAULT 1 NOT NULL,
"last_test_sent_revision" integer,
"content_hash" text,
"total_recipients" integer DEFAULT 0 NOT NULL,
"total_waves" integer DEFAULT 1 NOT NULL,
"current_wave" integer DEFAULT 0 NOT NULL,
"sent_count" integer DEFAULT 0 NOT NULL,
"failed_count" integer DEFAULT 0 NOT NULL,
"skipped_count" integer DEFAULT 0 NOT NULL,
"started_at" timestamp with time zone,
"completed_at" timestamp with time zone,
"created_by_account_id" uuid,
"updated_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "email_campaign_template_fk" FOREIGN KEY ("template_id") REFERENCES "email_template"("id") ON DELETE SET NULL,
CONSTRAINT "email_campaign_created_by_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "email_campaign_updated_by_fk" FOREIGN KEY ("updated_by_account_id") REFERENCES "account"("id")
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "email_campaign_status_idx"
ON "email_campaign" ("status");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_campaign_recipient" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"campaign_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"wave_no" integer DEFAULT 1 NOT NULL,
"status" "email_recipient_status" DEFAULT 'pending' NOT NULL,
"skip_reason" text,
"attempt" integer DEFAULT 0 NOT NULL,
"lease_until" timestamp with time zone,
"lease_token" text,
"provider_id" text,
"error_code" text,
"sent_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "email_campaign_recipient_campaign_fk" FOREIGN KEY ("campaign_id") REFERENCES "email_campaign"("id") ON DELETE CASCADE,
CONSTRAINT "email_campaign_recipient_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "email_campaign_recipient_uq"
ON "email_campaign_recipient" ("campaign_id", "account_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "email_campaign_recipient_wave_idx"
ON "email_campaign_recipient" ("campaign_id", "wave_no", "status");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"s3_key" text NOT NULL,
"file_name" text NOT NULL,
"mime_type" text NOT NULL,
"size_bytes" integer NOT NULL,
"width" integer,
"height" integer,
"sha256" text NOT NULL,
"uploaded_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "email_asset_uploaded_by_fk" FOREIGN KEY ("uploaded_by_account_id") REFERENCES "account"("id")
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "email_asset_s3_key_uq"
ON "email_asset" ("s3_key");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_asset_ref" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"asset_id" uuid NOT NULL,
"campaign_id" uuid,
"template_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "email_asset_ref_asset_fk" FOREIGN KEY ("asset_id") REFERENCES "email_asset"("id") ON DELETE CASCADE,
CONSTRAINT "email_asset_ref_campaign_fk" FOREIGN KEY ("campaign_id") REFERENCES "email_campaign"("id") ON DELETE CASCADE,
CONSTRAINT "email_asset_ref_template_fk" FOREIGN KEY ("template_id") REFERENCES "email_template"("id") ON DELETE CASCADE
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "email_asset_ref_asset_idx"
ON "email_asset_ref" ("asset_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "email_webhook_event" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"provider_event_id" text NOT NULL,
"event_type" text NOT NULL,
"received_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "email_webhook_event_provider_uq"
ON "email_webhook_event" ("provider_event_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "email_webhook_event_received_idx"
ON "email_webhook_event" ("received_at");
--> statement-breakpoint
ALTER TABLE "email_marketing_preference" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_marketing_preference" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_template" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_template" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_campaign" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_campaign" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_campaign_recipient" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_campaign_recipient" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_asset_ref" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_asset_ref" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_webhook_event" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "email_webhook_event" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON
public.email_marketing_preference,
public.email_template,
public.email_campaign,
public.email_campaign_recipient,
public.email_asset,
public.email_asset_ref,
public.email_webhook_event
TO maakrop_service;

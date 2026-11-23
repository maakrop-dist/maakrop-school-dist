DO $$ BEGIN
CREATE TYPE "platform_communication_kind" AS ENUM ('modal', 'inbox');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "platform_communication_status" AS ENUM ('draft', 'scheduled', 'published', 'withdrawn');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "platform_communication_repeat_mode" AS ENUM ('once', 'monthly');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "platform_communication" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"kind" "platform_communication_kind" NOT NULL,
"category" text DEFAULT 'news' NOT NULL,
"status" "platform_communication_status" DEFAULT 'draft' NOT NULL,
"localized_content" jsonb NOT NULL,
"presentation" jsonb DEFAULT '{}'::jsonb NOT NULL,
"cover_s3_key" text,
"audience_roles" jsonb DEFAULT '["teacher", "student", "parent", "registrar"]'::jsonb NOT NULL,
"target_plan_keys" jsonb,
"priority" integer DEFAULT 0 NOT NULL,
"pinned" boolean DEFAULT false NOT NULL,
"starts_at" timestamp with time zone,
"ends_at" timestamp with time zone,
"repeat_mode" "platform_communication_repeat_mode" DEFAULT 'once' NOT NULL,
"display_generation" integer DEFAULT 1 NOT NULL,
"published_at" timestamp with time zone,
"withdrawn_at" timestamp with time zone,
"created_by_account_id" uuid,
"updated_by_account_id" uuid,
"published_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "platform_communication_created_by_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "platform_communication_updated_by_fk" FOREIGN KEY ("updated_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "platform_communication_published_by_fk" FOREIGN KEY ("published_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "platform_communication_generation_ck" CHECK ("display_generation" > 0),
CONSTRAINT "platform_communication_window_ck" CHECK (
"ends_at" IS NULL OR "starts_at" IS NULL OR "ends_at" > "starts_at"
),
CONSTRAINT "platform_communication_content_ck" CHECK (
jsonb_typeof("localized_content") = 'object'
AND jsonb_typeof("localized_content"->'th') = 'object'
AND jsonb_typeof("localized_content"->'en') = 'object'
),
CONSTRAINT "platform_communication_presentation_ck" CHECK (jsonb_typeof("presentation") = 'object'),
CONSTRAINT "platform_communication_audience_ck" CHECK (
jsonb_typeof("audience_roles") = 'array'
AND jsonb_array_length("audience_roles") > 0
AND NOT jsonb_path_exists(
"audience_roles",
'$[*] ? (@ != "teacher" && @ != "student" && @ != "parent" && @ != "registrar")'
)
),
CONSTRAINT "platform_communication_plan_keys_ck" CHECK (
"target_plan_keys" IS NULL OR jsonb_typeof("target_plan_keys") = 'array'
)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "platform_communication_feed_idx"
ON "platform_communication" ("kind", "status", "starts_at", "priority");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "platform_communication_schedule_idx"
ON "platform_communication" ("status", "starts_at", "ends_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "platform_communication_recipient" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"communication_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"matched_roles" jsonb NOT NULL,
"delivered_at" timestamp with time zone DEFAULT now() NOT NULL,
"first_seen_at" timestamp with time zone,
"read_at" timestamp with time zone,
"dismissed_cycle_key" text,
"dismissed_at" timestamp with time zone,
"last_notified_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "platform_communication_recipient_communication_fk"
FOREIGN KEY ("communication_id") REFERENCES "platform_communication"("id") ON DELETE CASCADE,
CONSTRAINT "platform_communication_recipient_account_fk"
FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "platform_communication_recipient_roles_ck" CHECK (
jsonb_typeof("matched_roles") = 'array' AND jsonb_array_length("matched_roles") > 0
),
CONSTRAINT "platform_communication_recipient_dismiss_ck" CHECK (
("dismissed_cycle_key" IS NULL AND "dismissed_at" IS NULL)
OR ("dismissed_cycle_key" IS NOT NULL AND "dismissed_at" IS NOT NULL)
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "platform_communication_recipient_uq"
ON "platform_communication_recipient" ("communication_id", "account_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "platform_communication_recipient_inbox_idx"
ON "platform_communication_recipient" ("account_id", "read_at", "delivered_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "platform_communication_recipient_dismiss_idx"
ON "platform_communication_recipient" ("account_id", "dismissed_cycle_key");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "platform_communication_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"communication_id" uuid,
"s3_key" text NOT NULL,
"created_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "platform_communication_asset_communication_fk"
FOREIGN KEY ("communication_id") REFERENCES "platform_communication"("id") ON DELETE CASCADE,
CONSTRAINT "platform_communication_asset_created_by_fk"
FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id")
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "platform_communication_asset_s3_key_uq"
ON "platform_communication_asset" ("s3_key");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "platform_communication_asset_communication_idx"
ON "platform_communication_asset" ("communication_id");
--> statement-breakpoint
ALTER TABLE "platform_communication" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "platform_communication_recipient" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "platform_communication_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "platform_communication" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "platform_communication_recipient" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "platform_communication_asset" FORCE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS "system_secret_config" (
"key" text PRIMARY KEY NOT NULL,
"ciphertext" text NOT NULL,
"iv" text NOT NULL,
"auth_tag" text NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"key_version" integer DEFAULT 1 NOT NULL,
"updated_by" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "self_hosted_outbound_log" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"purpose" text NOT NULL CONSTRAINT "self_hosted_outbound_log_purpose_ck" CHECK ("purpose" IN ('update_check', 'license_heartbeat')),
"endpoint" text NOT NULL,
"payload_sent" jsonb NOT NULL,
"http_status" integer,
"ok" boolean NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "self_hosted_outbound_log_created_idx"
ON "self_hosted_outbound_log" ("created_at");
--> statement-breakpoint
ALTER TABLE "system_secret_config" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "system_secret_config" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "self_hosted_outbound_log" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "self_hosted_outbound_log" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON public.system_secret_config, public.self_hosted_outbound_log FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON public.system_secret_config, public.self_hosted_outbound_log TO maakrop_service;

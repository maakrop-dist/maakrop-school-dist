CREATE TABLE "integration_connection" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"client_id" text NOT NULL,
"consent_id" text,
"provider_key" text DEFAULT 'generic' NOT NULL,
"trust_level" text DEFAULT 'generic' NOT NULL,
"status" text DEFAULT 'active' NOT NULL,
"connected_at" timestamp with time zone DEFAULT now() NOT NULL,
"last_used_at" timestamp with time zone,
"last_error_code" text,
"revoked_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "integration_connection_provider_ck"
CHECK ("provider_key" IN ('openai', 'anthropic', 'google', 'generic')),
CONSTRAINT "integration_connection_trust_ck"
CHECK ("trust_level" IN ('recognized', 'declared', 'generic')),
CONSTRAINT "integration_connection_status_ck"
CHECK ("status" IN ('active', 'revoked', 'error'))
);
--> statement-breakpoint
ALTER TABLE "integration_connection"
ADD CONSTRAINT "integration_connection_account_id_account_id_fk"
FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "integration_connection_account_client_uq"
ON "integration_connection" USING btree ("account_id", "client_id");
--> statement-breakpoint
CREATE UNIQUE INDEX "integration_connection_consent_uq"
ON "integration_connection" USING btree ("consent_id")
WHERE "consent_id" IS NOT NULL;
--> statement-breakpoint
CREATE INDEX "integration_connection_account_status_idx"
ON "integration_connection" USING btree ("account_id", "status", "updated_at");
--> statement-breakpoint
CREATE INDEX "integration_connection_client_status_idx"
ON "integration_connection" USING btree ("client_id", "status");
--> statement-breakpoint
INSERT INTO "integration_connection" (
"account_id",
"client_id",
"consent_id",
"status",
"connected_at",
"created_at",
"updated_at"
)
SELECT DISTINCT ON (a."id", c."client_id")
a."id",
c."client_id",
c."id",
'active',
c."created_at",
c."created_at",
c."updated_at"
FROM "auth_oauth_consent" c
INNER JOIN "account" a ON a."auth_user_id" = c."user_id"
WHERE c."user_id" IS NOT NULL
ORDER BY a."id", c."client_id", c."updated_at" DESC, c."id"
ON CONFLICT ("account_id", "client_id") DO UPDATE SET
"consent_id" = EXCLUDED."consent_id",
"status" = 'active',
"revoked_at" = NULL,
"updated_at" = EXCLUDED."updated_at";
--> statement-breakpoint
INSERT INTO "integration_connection" (
"account_id",
"client_id",
"status",
"connected_at",
"created_at",
"updated_at"
)
SELECT
p."account_id",
p."client_id",
'error',
p."created_at",
p."created_at",
p."updated_at"
FROM "integration_preference" p
ON CONFLICT ("account_id", "client_id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "integration_connection" (
"account_id",
"client_id",
"status",
"connected_at",
"created_at",
"updated_at"
)
SELECT DISTINCT ON (o."account_id", o."client_id")
o."account_id",
o."client_id",
'error',
o."created_at",
o."created_at",
o."updated_at"
FROM "integration_operation" o
ORDER BY o."account_id", o."client_id", o."created_at"
ON CONFLICT ("account_id", "client_id") DO NOTHING;
--> statement-breakpoint
ALTER TABLE "integration_preference" ADD COLUMN "connection_id" uuid;
--> statement-breakpoint
ALTER TABLE "integration_operation" ADD COLUMN "connection_id" uuid;
--> statement-breakpoint
UPDATE "integration_preference" p
SET "connection_id" = c."id"
FROM "integration_connection" c
WHERE c."account_id" = p."account_id"
AND c."client_id" = p."client_id";
--> statement-breakpoint
UPDATE "integration_operation" o
SET "connection_id" = c."id"
FROM "integration_connection" c
WHERE c."account_id" = o."account_id"
AND c."client_id" = o."client_id";
--> statement-breakpoint
ALTER TABLE "integration_preference" ALTER COLUMN "connection_id" SET NOT NULL;
--> statement-breakpoint
ALTER TABLE "integration_operation" ALTER COLUMN "connection_id" SET NOT NULL;
--> statement-breakpoint
ALTER TABLE "integration_preference"
ADD CONSTRAINT "integration_preference_connection_id_integration_connection_id_fk"
FOREIGN KEY ("connection_id") REFERENCES "public"."integration_connection"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_operation"
ADD CONSTRAINT "integration_operation_connection_id_integration_connection_id_fk"
FOREIGN KEY ("connection_id") REFERENCES "public"."integration_connection"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "integration_preference_account_connection_uq"
ON "integration_preference" USING btree ("account_id", "connection_id");
--> statement-breakpoint
CREATE UNIQUE INDEX "integration_operation_connection_idempotency_uq"
ON "integration_operation" USING btree ("account_id", "connection_id", "tool_name", "idempotency_key");
--> statement-breakpoint
CREATE INDEX "integration_operation_connection_status_idx"
ON "integration_operation" USING btree ("connection_id", "status", "expires_at");
--> statement-breakpoint
CREATE INDEX "auth_oauth_consent_user_client_idx"
ON "auth_oauth_consent" USING btree ("user_id", "client_id");
--> statement-breakpoint
CREATE INDEX "auth_oauth_access_user_client_idx"
ON "auth_oauth_access_token" USING btree ("user_id", "client_id");
--> statement-breakpoint
CREATE INDEX "auth_oauth_access_active_user_client_idx"
ON "auth_oauth_access_token" USING btree ("user_id", "client_id")
WHERE "revoked" IS NULL;
--> statement-breakpoint
CREATE INDEX "auth_oauth_refresh_user_client_idx"
ON "auth_oauth_refresh_token" USING btree ("user_id", "client_id");
--> statement-breakpoint
CREATE INDEX "auth_oauth_refresh_active_user_client_idx"
ON "auth_oauth_refresh_token" USING btree ("user_id", "client_id")
WHERE "revoked" IS NULL;
--> statement-breakpoint
CREATE INDEX "rate_limit_window_start_idx"
ON "rate_limit" USING btree ("window_start");
--> statement-breakpoint
ALTER TABLE "integration_connection" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_connection" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "integration_connection_self" ON "integration_connection"
USING ("account_id" = app_current_account())
WITH CHECK ("account_id" = app_current_account());

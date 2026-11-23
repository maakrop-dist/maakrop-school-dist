CREATE TABLE IF NOT EXISTS "integration_privacy_policy" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"client_id" text NOT NULL,
"identity_visibility" text DEFAULT 'masked' NOT NULL,
"expose_student_number" boolean DEFAULT false NOT NULL,
"custom_field_mode" text DEFAULT 'none' NOT NULL,
"warning_acknowledged_at" timestamp with time zone,
"policy_version" integer DEFAULT 1 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "integration_privacy_policy_account_client_uq" UNIQUE("account_id", "client_id"),
CONSTRAINT "integration_privacy_policy_identity_ck" CHECK ("integration_privacy_policy"."identity_visibility" IN ('masked', 'full_name')),
CONSTRAINT "integration_privacy_policy_custom_field_ck" CHECK ("integration_privacy_policy"."custom_field_mode" IN ('none', 'selected')),
CONSTRAINT "integration_privacy_policy_version_ck" CHECK ("integration_privacy_policy"."policy_version" > 0)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_privacy_policy_client_idx" ON "integration_privacy_policy" USING btree ("client_id");
--> statement-breakpoint
ALTER TABLE "integration_privacy_policy" ADD CONSTRAINT "integration_privacy_policy_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "integration_privacy_custom_field" (
"policy_id" uuid NOT NULL,
"field_def_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "integration_privacy_custom_field_pkey" PRIMARY KEY("policy_id", "field_def_id")
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_privacy_custom_field_field_idx" ON "integration_privacy_custom_field" USING btree ("field_def_id");
--> statement-breakpoint
ALTER TABLE "integration_privacy_custom_field" ADD CONSTRAINT "integration_privacy_custom_field_policy_id_integration_privacy_policy_id_fk" FOREIGN KEY ("policy_id") REFERENCES "public"."integration_privacy_policy"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_privacy_custom_field" ADD CONSTRAINT "integration_privacy_custom_field_field_def_id_custom_field_def_id_fk" FOREIGN KEY ("field_def_id") REFERENCES "public"."custom_field_def"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "mcp_export" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"owner_account_id" uuid NOT NULL,
"client_id" text NOT NULL,
"integration_operation_id" uuid,
"export_kind" text NOT NULL,
"status" text DEFAULT 'ready' NOT NULL,
"s3_key" text NOT NULL,
"file_name" text NOT NULL,
"mime_type" text NOT NULL,
"byte_size" integer NOT NULL,
"sha256" text NOT NULL,
"policy_snapshot" jsonb NOT NULL,
"expires_at" timestamp with time zone NOT NULL,
"downloaded_at" timestamp with time zone,
"revoked_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "mcp_export_s3_key_uq" UNIQUE("s3_key"),
CONSTRAINT "mcp_export_status_ck" CHECK ("mcp_export"."status" IN ('ready', 'expired', 'revoked', 'deleted')),
CONSTRAINT "mcp_export_byte_size_ck" CHECK ("mcp_export"."byte_size" >= 0)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "mcp_export_owner_status_expiry_idx" ON "mcp_export" USING btree ("owner_account_id", "status", "expires_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "mcp_export_client_created_idx" ON "mcp_export" USING btree ("client_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "mcp_export_operation_idx" ON "mcp_export" USING btree ("integration_operation_id");
--> statement-breakpoint
ALTER TABLE "mcp_export" ADD CONSTRAINT "mcp_export_owner_account_id_account_id_fk" FOREIGN KEY ("owner_account_id") REFERENCES "public"."account"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "mcp_export" ADD CONSTRAINT "mcp_export_integration_operation_id_integration_operation_id_fk" FOREIGN KEY ("integration_operation_id") REFERENCES "public"."integration_operation"("id") ON DELETE set null ON UPDATE no action;

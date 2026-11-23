CREATE TABLE "integration_operation" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"client_id" text NOT NULL,
"tool_name" text NOT NULL,
"idempotency_key" text NOT NULL,
"status" text DEFAULT 'previewed' NOT NULL,
"workspace_id" uuid,
"school_id" uuid,
"academic_term_id" uuid,
"input_summary" jsonb,
"proposed_changes" jsonb,
"snapshot_hash" text NOT NULL,
"result_summary" jsonb,
"expires_at" timestamp with time zone NOT NULL,
"committed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "integration_operation_status_ck" CHECK ("integration_operation"."status" IN ('previewed', 'committing', 'committed', 'expired', 'failed')),
CONSTRAINT "integration_operation_scope_ck" CHECK ("integration_operation"."workspace_id" IS NOT NULL OR "integration_operation"."school_id" IS NOT NULL)
);
--> statement-breakpoint
ALTER TABLE "integration_operation" ADD CONSTRAINT "integration_operation_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_operation" ADD CONSTRAINT "integration_operation_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_operation" ADD CONSTRAINT "integration_operation_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_operation" ADD CONSTRAINT "integration_operation_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "integration_operation_idempotency_uq" ON "integration_operation" USING btree ("account_id", "client_id", "tool_name", "idempotency_key");
--> statement-breakpoint
CREATE INDEX "integration_operation_account_status_idx" ON "integration_operation" USING btree ("account_id", "status", "expires_at");
--> statement-breakpoint
CREATE INDEX "integration_operation_workspace_idx" ON "integration_operation" USING btree ("workspace_id");
--> statement-breakpoint
CREATE INDEX "integration_operation_school_idx" ON "integration_operation" USING btree ("school_id");
--> statement-breakpoint
ALTER TABLE "integration_operation" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_operation" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "integration_operation_self" ON "integration_operation"
USING ("account_id" = app_current_account())
WITH CHECK ("account_id" = app_current_account());

CREATE TABLE "integration_preference" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"client_id" text NOT NULL,
"active_scope_kind" text NOT NULL,
"active_workspace_id" uuid,
"active_school_id" uuid,
"active_academic_term_id" uuid NOT NULL,
"locale" text DEFAULT 'th' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "integration_preference_scope_kind_ck" CHECK ("integration_preference"."active_scope_kind" IN ('personal', 'school')),
CONSTRAINT "integration_preference_scope_ck" CHECK (("integration_preference"."active_scope_kind" = 'personal' AND "integration_preference"."active_workspace_id" IS NOT NULL AND "integration_preference"."active_school_id" IS NULL) OR ("integration_preference"."active_scope_kind" = 'school' AND "integration_preference"."active_workspace_id" IS NULL AND "integration_preference"."active_school_id" IS NOT NULL)),
CONSTRAINT "integration_preference_locale_ck" CHECK ("integration_preference"."locale" IN ('th', 'en'))
);
--> statement-breakpoint
ALTER TABLE "integration_preference" ADD CONSTRAINT "integration_preference_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_preference" ADD CONSTRAINT "integration_preference_active_workspace_id_workspace_id_fk" FOREIGN KEY ("active_workspace_id") REFERENCES "public"."workspace"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_preference" ADD CONSTRAINT "integration_preference_active_school_id_school_id_fk" FOREIGN KEY ("active_school_id") REFERENCES "public"."school"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_preference" ADD CONSTRAINT "integration_preference_active_academic_term_id_academic_term_id_fk" FOREIGN KEY ("active_academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "integration_preference_account_client_uq" ON "integration_preference" USING btree ("account_id", "client_id");
--> statement-breakpoint
CREATE INDEX "integration_preference_workspace_idx" ON "integration_preference" USING btree ("active_workspace_id");
--> statement-breakpoint
CREATE INDEX "integration_preference_school_idx" ON "integration_preference" USING btree ("active_school_id");
--> statement-breakpoint
CREATE INDEX "integration_preference_term_idx" ON "integration_preference" USING btree ("active_academic_term_id");
--> statement-breakpoint
ALTER TABLE "integration_preference" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "integration_preference" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "integration_preference_self" ON "integration_preference"
USING ("account_id" = app_current_account())
WITH CHECK ("account_id" = app_current_account());

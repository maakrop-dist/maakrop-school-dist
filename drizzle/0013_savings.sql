ALTER TYPE "public"."notification_event_type" ADD VALUE 'savings_txn';--> statement-breakpoint
CREATE TABLE "savings_account" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"student_id" uuid NOT NULL,
"display_no" text,
"principal_satang" integer DEFAULT 0 NOT NULL,
"interest_satang" integer DEFAULT 0 NOT NULL,
"status" text DEFAULT 'open' NOT NULL,
"closed_at" timestamp with time zone,
"opened_in_classroom_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "savings_account_student_uq" UNIQUE("student_id"),
CONSTRAINT "savings_account_display_no_uq" UNIQUE("workspace_id","display_no"),
CONSTRAINT "savings_account_nonneg_ck" CHECK (principal_satang >= 0 AND interest_satang >= 0)
);
--> statement-breakpoint
CREATE TABLE "savings_classroom_setting" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"classroom_id" uuid NOT NULL,
"enabled" boolean DEFAULT true NOT NULL,
"notify_txn" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "savings_classroom_setting_classroom_uq" UNIQUE("classroom_id")
);
--> statement-breakpoint
CREATE TABLE "savings_interest_period" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"name" text NOT NULL,
"rate_bp" integer NOT NULL,
"method" text DEFAULT 'end_balance' NOT NULL,
"start_date" date NOT NULL,
"end_date" date NOT NULL,
"status" text DEFAULT 'draft' NOT NULL,
"posted_at" timestamp with time zone,
"posted_by_membership_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "savings_interest_period_rate_ck" CHECK (rate_bp > 0)
);
--> statement-breakpoint
CREATE TABLE "savings_txn" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"account_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"classroom_id" uuid,
"type" text NOT NULL,
"amount_satang" integer NOT NULL,
"principal_after_satang" integer NOT NULL,
"interest_after_satang" integer NOT NULL,
"note" text,
"occurred_at" timestamp with time zone DEFAULT now() NOT NULL,
"interest_period_id" uuid,
"reverses_txn_id" uuid,
"recorded_by_membership_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "savings_txn_amount_ck" CHECK (amount_satang > 0),
CONSTRAINT "savings_txn_after_nonneg_ck" CHECK (principal_after_satang >= 0 AND interest_after_satang >= 0)
);
--> statement-breakpoint
ALTER TABLE "savings_account" ADD CONSTRAINT "savings_account_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_account" ADD CONSTRAINT "savings_account_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_account" ADD CONSTRAINT "savings_account_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_account" ADD CONSTRAINT "savings_account_opened_in_classroom_id_classroom_id_fk" FOREIGN KEY ("opened_in_classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_classroom_setting" ADD CONSTRAINT "savings_classroom_setting_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_classroom_setting" ADD CONSTRAINT "savings_classroom_setting_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_classroom_setting" ADD CONSTRAINT "savings_classroom_setting_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_interest_period" ADD CONSTRAINT "savings_interest_period_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_interest_period" ADD CONSTRAINT "savings_interest_period_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_interest_period" ADD CONSTRAINT "savings_interest_period_membership_fk" FOREIGN KEY ("posted_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_account_id_savings_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."savings_account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_interest_period_id_savings_interest_period_id_fk" FOREIGN KEY ("interest_period_id") REFERENCES "public"."savings_interest_period"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_reverses_fk" FOREIGN KEY ("reverses_txn_id") REFERENCES "public"."savings_txn"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "savings_txn" ADD CONSTRAINT "savings_txn_membership_fk" FOREIGN KEY ("recorded_by_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "savings_account_workspace_idx" ON "savings_account" USING btree ("workspace_id");
CREATE INDEX "savings_classroom_setting_workspace_idx" ON "savings_classroom_setting" USING btree ("workspace_id");
CREATE INDEX "savings_interest_period_classroom_idx" ON "savings_interest_period" USING btree ("classroom_id");
CREATE INDEX "savings_interest_period_workspace_idx" ON "savings_interest_period" USING btree ("workspace_id");
CREATE INDEX "savings_txn_account_idx" ON "savings_txn" USING btree ("account_id","occurred_at");
CREATE INDEX "savings_txn_workspace_idx" ON "savings_txn" USING btree ("workspace_id");
CREATE INDEX "savings_txn_student_idx" ON "savings_txn" USING btree ("student_id");
CREATE INDEX "savings_txn_period_idx" ON "savings_txn" USING btree ("interest_period_id");
CREATE UNIQUE INDEX "savings_txn_period_account_uq" ON "savings_txn" USING btree ("interest_period_id","account_id") WHERE type = 'interest';--> statement-breakpoint
CREATE UNIQUE INDEX "savings_txn_reverses_uq" ON "savings_txn" USING btree ("reverses_txn_id") WHERE reverses_txn_id IS NOT NULL;

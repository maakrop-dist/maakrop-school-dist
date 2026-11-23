CREATE TABLE "class_fund" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"cohort_id" uuid NOT NULL,
"status" text DEFAULT 'active' NOT NULL,
"balance_satang" integer DEFAULT 0 NOT NULL,
"opened_at" timestamp with time zone DEFAULT now() NOT NULL,
"closed_at" timestamp with time zone,
"created_by_account_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_fund_cohort_uq" UNIQUE("cohort_id"),
CONSTRAINT "class_fund_status_ck" CHECK (status IN ('active', 'closed')),
CONSTRAINT "class_fund_balance_nonneg_ck" CHECK (balance_satang >= 0)
);
CREATE TABLE "class_fund_collection" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"fund_id" uuid NOT NULL,
"academic_term_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"title" text NOT NULL,
"description" text,
"kind" text DEFAULT 'general' NOT NULL,
"amount_per_student_satang" integer NOT NULL,
"due_date" date,
"status" text DEFAULT 'draft' NOT NULL,
"copied_from_collection_id" uuid,
"opened_at" timestamp with time zone,
"closed_at" timestamp with time zone,
"cancelled_at" timestamp with time zone,
"created_by_account_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_fund_collection_amount_ck" CHECK (amount_per_student_satang > 0),
CONSTRAINT "class_fund_collection_kind_ck" CHECK (kind IN ('general', 'weekly', 'special')),
CONSTRAINT "class_fund_collection_status_ck" CHECK (status IN ('draft', 'open', 'closed', 'cancelled'))
);
CREATE TABLE "class_fund_collection_member" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"fund_id" uuid NOT NULL,
"collection_id" uuid NOT NULL,
"cohort_member_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"expected_satang" integer NOT NULL,
"paid_satang" integer DEFAULT 0 NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_fund_collection_member_student_uq" UNIQUE("collection_id", "student_id"),
CONSTRAINT "class_fund_collection_member_expected_ck" CHECK (expected_satang > 0),
CONSTRAINT "class_fund_collection_member_paid_ck" CHECK (paid_satang >= 0 AND paid_satang <= expected_satang)
);
CREATE TABLE "class_fund_manager" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"fund_id" uuid NOT NULL,
"cohort_member_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"status" text DEFAULT 'pending' NOT NULL,
"invited_by_account_id" uuid NOT NULL,
"accepted_by_account_id" uuid,
"invited_at" timestamp with time zone DEFAULT now() NOT NULL,
"responded_at" timestamp with time zone,
"revoked_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_fund_manager_student_uq" UNIQUE("fund_id", "student_id"),
CONSTRAINT "class_fund_manager_status_ck" CHECK (status IN ('pending', 'active', 'declined', 'revoked'))
);
CREATE TABLE "class_fund_transaction" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"fund_id" uuid NOT NULL,
"academic_term_id" uuid NOT NULL,
"classroom_id" uuid NOT NULL,
"collection_member_id" uuid,
"type" text NOT NULL,
"amount_satang" integer NOT NULL,
"balance_after_satang" integer NOT NULL,
"sequence_no" integer NOT NULL,
"category" text,
"description" text NOT NULL,
"occurred_at" timestamp with time zone DEFAULT now() NOT NULL,
"recorded_by_account_id" uuid NOT NULL,
"recorded_by_manager_id" uuid,
"reverses_transaction_id" uuid,
"corrects_transaction_id" uuid,
"idempotency_key" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "class_fund_transaction_sequence_uq" UNIQUE("fund_id", "sequence_no"),
CONSTRAINT "class_fund_transaction_idempotency_uq" UNIQUE("fund_id", "idempotency_key"),
CONSTRAINT "class_fund_transaction_type_ck" CHECK (type IN ('collection_income', 'other_income', 'expense', 'opening_balance', 'reversal')),
CONSTRAINT "class_fund_transaction_amount_ck" CHECK (amount_satang > 0),
CONSTRAINT "class_fund_transaction_balance_ck" CHECK (balance_after_satang >= 0),
CONSTRAINT "class_fund_transaction_sequence_ck" CHECK (sequence_no > 0)
);
ALTER TABLE "class_fund" ADD CONSTRAINT "class_fund_workspace_fk" FOREIGN KEY ("workspace_id") REFERENCES "workspace"("id");
ALTER TABLE "class_fund" ADD CONSTRAINT "class_fund_school_fk" FOREIGN KEY ("school_id") REFERENCES "school"("id");
ALTER TABLE "class_fund" ADD CONSTRAINT "class_fund_cohort_fk" FOREIGN KEY ("cohort_id") REFERENCES "cohort_classroom"("id");
ALTER TABLE "class_fund" ADD CONSTRAINT "class_fund_creator_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id");
ALTER TABLE "class_fund_collection" ADD CONSTRAINT "class_fund_collection_workspace_fk" FOREIGN KEY ("workspace_id") REFERENCES "workspace"("id");
ALTER TABLE "class_fund_collection" ADD CONSTRAINT "class_fund_collection_fund_fk" FOREIGN KEY ("fund_id") REFERENCES "class_fund"("id");
ALTER TABLE "class_fund_collection" ADD CONSTRAINT "class_fund_collection_term_fk" FOREIGN KEY ("academic_term_id") REFERENCES "academic_term"("id");
ALTER TABLE "class_fund_collection" ADD CONSTRAINT "class_fund_collection_classroom_fk" FOREIGN KEY ("classroom_id") REFERENCES "classroom"("id");
ALTER TABLE "class_fund_collection" ADD CONSTRAINT "class_fund_collection_creator_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id");
ALTER TABLE "class_fund_collection" ADD CONSTRAINT "class_fund_collection_copied_from_fk" FOREIGN KEY ("copied_from_collection_id") REFERENCES "class_fund_collection"("id");
ALTER TABLE "class_fund_collection_member" ADD CONSTRAINT "class_fund_collection_member_workspace_fk" FOREIGN KEY ("workspace_id") REFERENCES "workspace"("id");
ALTER TABLE "class_fund_collection_member" ADD CONSTRAINT "class_fund_collection_member_fund_fk" FOREIGN KEY ("fund_id") REFERENCES "class_fund"("id");
ALTER TABLE "class_fund_collection_member" ADD CONSTRAINT "class_fund_collection_member_collection_fk" FOREIGN KEY ("collection_id") REFERENCES "class_fund_collection"("id");
ALTER TABLE "class_fund_collection_member" ADD CONSTRAINT "class_fund_collection_member_cohort_member_fk" FOREIGN KEY ("cohort_member_id") REFERENCES "cohort_member"("id");
ALTER TABLE "class_fund_collection_member" ADD CONSTRAINT "class_fund_collection_member_student_fk" FOREIGN KEY ("student_id") REFERENCES "student"("id");
ALTER TABLE "class_fund_manager" ADD CONSTRAINT "class_fund_manager_workspace_fk" FOREIGN KEY ("workspace_id") REFERENCES "workspace"("id");
ALTER TABLE "class_fund_manager" ADD CONSTRAINT "class_fund_manager_fund_fk" FOREIGN KEY ("fund_id") REFERENCES "class_fund"("id");
ALTER TABLE "class_fund_manager" ADD CONSTRAINT "class_fund_manager_cohort_member_fk" FOREIGN KEY ("cohort_member_id") REFERENCES "cohort_member"("id");
ALTER TABLE "class_fund_manager" ADD CONSTRAINT "class_fund_manager_student_fk" FOREIGN KEY ("student_id") REFERENCES "student"("id");
ALTER TABLE "class_fund_manager" ADD CONSTRAINT "class_fund_manager_inviter_fk" FOREIGN KEY ("invited_by_account_id") REFERENCES "account"("id");
ALTER TABLE "class_fund_manager" ADD CONSTRAINT "class_fund_manager_acceptor_fk" FOREIGN KEY ("accepted_by_account_id") REFERENCES "account"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_workspace_fk" FOREIGN KEY ("workspace_id") REFERENCES "workspace"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_school_fk" FOREIGN KEY ("school_id") REFERENCES "school"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_fund_fk" FOREIGN KEY ("fund_id") REFERENCES "class_fund"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_term_fk" FOREIGN KEY ("academic_term_id") REFERENCES "academic_term"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_classroom_fk" FOREIGN KEY ("classroom_id") REFERENCES "classroom"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_member_fk" FOREIGN KEY ("collection_member_id") REFERENCES "class_fund_collection_member"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_recorder_fk" FOREIGN KEY ("recorded_by_account_id") REFERENCES "account"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_manager_fk" FOREIGN KEY ("recorded_by_manager_id") REFERENCES "class_fund_manager"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_reverses_fk" FOREIGN KEY ("reverses_transaction_id") REFERENCES "class_fund_transaction"("id");
ALTER TABLE "class_fund_transaction" ADD CONSTRAINT "class_fund_transaction_corrects_fk" FOREIGN KEY ("corrects_transaction_id") REFERENCES "class_fund_transaction"("id");
CREATE INDEX "class_fund_workspace_idx" ON "class_fund" ("workspace_id");
CREATE INDEX "class_fund_collection_fund_term_idx" ON "class_fund_collection" ("fund_id", "academic_term_id", "status", "due_date");
CREATE INDEX "class_fund_collection_member_fund_idx" ON "class_fund_collection_member" ("fund_id");
CREATE INDEX "class_fund_collection_member_student_idx" ON "class_fund_collection_member" ("student_id");
CREATE INDEX "class_fund_manager_student_status_idx" ON "class_fund_manager" ("student_id", "status");
CREATE INDEX "class_fund_manager_fund_idx" ON "class_fund_manager" ("fund_id");
CREATE INDEX "class_fund_transaction_fund_occurred_idx" ON "class_fund_transaction" ("fund_id", "occurred_at", "sequence_no");
CREATE INDEX "class_fund_transaction_member_idx" ON "class_fund_transaction" ("collection_member_id");
CREATE UNIQUE INDEX "class_fund_transaction_reverses_uq" ON "class_fund_transaction" ("reverses_transaction_id") WHERE "reverses_transaction_id" IS NOT NULL;
CREATE UNIQUE INDEX "class_fund_transaction_corrects_uq" ON "class_fund_transaction" ("corrects_transaction_id") WHERE "corrects_transaction_id" IS NOT NULL;
CREATE RULE class_fund_transaction_no_update AS
ON UPDATE TO class_fund_transaction DO INSTEAD NOTHING;
CREATE RULE class_fund_transaction_no_delete AS
ON DELETE TO class_fund_transaction DO INSTEAD NOTHING;

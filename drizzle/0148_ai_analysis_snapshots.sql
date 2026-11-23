ALTER TABLE "ai_conversation"
ADD CONSTRAINT "ai_conversation_id_account_uq" UNIQUE ("id", "account_id");
--> statement-breakpoint
ALTER TABLE "ai_run"
ADD CONSTRAINT "ai_run_id_account_uq" UNIQUE ("id", "account_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_analysis_snapshot" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"conversation_id" uuid NOT NULL,
"run_id" uuid,
"scope_kind" text NOT NULL,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"academic_term_id" uuid NOT NULL REFERENCES "academic_term"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "teacher_membership"("id") ON DELETE RESTRICT,
"query_hash" text NOT NULL,
"source_as_of" timestamp with time zone NOT NULL,
"policy_version" text NOT NULL,
"status" text NOT NULL DEFAULT 'ready',
"aggregate_metrics" jsonb NOT NULL DEFAULT '{}'::jsonb,
"expires_at" timestamp with time zone NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_analysis_snapshot_conversation_account_fk"
FOREIGN KEY ("conversation_id", "account_id")
REFERENCES "ai_conversation"("id", "account_id") ON DELETE CASCADE,
CONSTRAINT "ai_analysis_snapshot_run_account_fk"
FOREIGN KEY ("run_id", "account_id")
REFERENCES "ai_run"("id", "account_id") ON DELETE CASCADE,
CONSTRAINT "ai_analysis_snapshot_id_account_uq" UNIQUE ("id", "account_id"),
CONSTRAINT "ai_analysis_snapshot_scope_ck" CHECK (
("scope_kind" = 'personal' AND "workspace_id" IS NOT NULL AND "school_id" IS NULL)
OR ("scope_kind" = 'school' AND "school_id" IS NOT NULL AND "workspace_id" IS NULL)
),
CONSTRAINT "ai_analysis_snapshot_status_ck" CHECK ("status" IN ('ready', 'expired', 'revoked')),
CONSTRAINT "ai_analysis_snapshot_query_hash_ck" CHECK (char_length("query_hash") = 64),
CONSTRAINT "ai_analysis_snapshot_policy_version_ck" CHECK (char_length(btrim("policy_version")) BETWEEN 1 AND 64),
CONSTRAINT "ai_analysis_snapshot_expiry_order_ck" CHECK ("expires_at" > "source_as_of")
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_analysis_snapshot_account_conversation_idx"
ON "ai_analysis_snapshot" ("account_id", "conversation_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_analysis_snapshot_expiry_idx"
ON "ai_analysis_snapshot" ("status", "expires_at");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_analysis_snapshot_run_query_uq"
ON "ai_analysis_snapshot" ("run_id", "query_hash") WHERE "run_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_analysis_learner_ref" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"snapshot_id" uuid NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"opaque_ref" text NOT NULL,
"student_id" uuid NOT NULL REFERENCES "student"("id") ON DELETE CASCADE,
"enrollment_context" jsonb NOT NULL DEFAULT '{}'::jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_analysis_learner_ref_snapshot_account_fk"
FOREIGN KEY ("snapshot_id", "account_id")
REFERENCES "ai_analysis_snapshot"("id", "account_id") ON DELETE CASCADE,
CONSTRAINT "ai_analysis_learner_ref_snapshot_ref_uq" UNIQUE ("snapshot_id", "opaque_ref"),
CONSTRAINT "ai_analysis_learner_ref_snapshot_student_uq" UNIQUE ("snapshot_id", "student_id"),
CONSTRAINT "ai_analysis_learner_ref_opaque_ck" CHECK ("opaque_ref" ~ '^lr_[A-Za-z0-9_-]{22}$')
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_analysis_learner_ref_account_snapshot_idx"
ON "ai_analysis_learner_ref" ("account_id", "snapshot_id");
--> statement-breakpoint
ALTER TABLE "ai_analysis_snapshot" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_analysis_snapshot" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "ai_analysis_snapshot_self" ON "ai_analysis_snapshot"
USING ("account_id" = app_current_account())
WITH CHECK ("account_id" = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_analysis_learner_ref" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_analysis_learner_ref" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "ai_analysis_learner_ref_self" ON "ai_analysis_learner_ref"
USING ("account_id" = app_current_account())
WITH CHECK ("account_id" = app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_analysis_snapshot", "ai_analysis_learner_ref" TO app_rls;

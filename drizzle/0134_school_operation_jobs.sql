CREATE TABLE IF NOT EXISTS "school_operation_job" (
"id" uuid PRIMARY KEY DEFAULT uuidv7(),
"school_id" uuid NOT NULL REFERENCES "school"("id") ON DELETE CASCADE,
"academic_term_id" uuid REFERENCES "academic_term"("id") ON DELETE CASCADE,
"requested_by" uuid NOT NULL REFERENCES "account"("id") ON DELETE RESTRICT,
"kind" text NOT NULL,
"status" text NOT NULL DEFAULT 'queued',
"phase" text NOT NULL DEFAULT 'queued',
"total_items" integer NOT NULL DEFAULT 0,
"processed_items" integer NOT NULL DEFAULT 0,
"succeeded_items" integer NOT NULL DEFAULT 0,
"failed_items" integer NOT NULL DEFAULT 0,
"attempt_count" integer NOT NULL DEFAULT 0,
"max_attempts" integer NOT NULL DEFAULT 3,
"error_code" text,
"idempotency_key" text NOT NULL,
"input_hash" text NOT NULL,
"options" jsonb NOT NULL DEFAULT '{}'::jsonb,
"source_s3_key" text,
"result_s3_key" text,
"result_expires_at" timestamp with time zone,
"workflow_run_id" text,
"started_at" timestamp with time zone,
"completed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "school_operation_job_kind_ck" CHECK ("kind" IN ('student_import','managed_student_import','managed_teacher_import','term_copy','scheduler_solve')),
CONSTRAINT "school_operation_job_status_ck" CHECK ("status" IN ('queued','validating','ready','running','retrying','cancel_requested','cancelled','succeeded','failed')),
CONSTRAINT "school_operation_job_counters_ck" CHECK ("total_items" >= 0 AND "processed_items" >= 0 AND "succeeded_items" >= 0 AND "failed_items" >= 0 AND "processed_items" <= "total_items"),
CONSTRAINT "school_operation_job_attempts_ck" CHECK ("attempt_count" >= 0 AND "max_attempts" BETWEEN 1 AND 3)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "school_operation_job_request_uq" ON "school_operation_job" ("school_id","requested_by","kind","idempotency_key");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "school_operation_job_school_created_idx" ON "school_operation_job" ("school_id","created_at" DESC);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "school_operation_job_school_status_idx" ON "school_operation_job" ("school_id","status","updated_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "school_operation_job_owner_status_idx" ON "school_operation_job" ("requested_by","status","created_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "school_operation_job_item" (
"job_id" uuid NOT NULL REFERENCES "school_operation_job"("id") ON DELETE CASCADE,
"row_number" integer NOT NULL,
"status" text NOT NULL DEFAULT 'pending',
"error_code" text,
"entity_id" uuid,
"payload" jsonb NOT NULL DEFAULT '{}'::jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "school_operation_job_item_pkey" PRIMARY KEY ("job_id","row_number"),
CONSTRAINT "school_operation_job_item_row_ck" CHECK ("row_number" > 0),
CONSTRAINT "school_operation_job_item_status_ck" CHECK ("status" IN ('pending','ready','running','succeeded','failed','skipped'))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "school_operation_job_item_status_idx" ON "school_operation_job_item" ("job_id","status","row_number");
--> statement-breakpoint
ALTER TABLE "school_operation_job" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "school_operation_job" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "school_operation_job_item" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "school_operation_job_item" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM pg_policies
WHERE schemaname = current_schema()
AND tablename = 'school_operation_job'
AND policyname = 'school_operation_job_registrar_scope'
) THEN
CREATE POLICY "school_operation_job_registrar_scope" ON "school_operation_job"
USING (EXISTS (
SELECT 1 FROM "registrar_membership" rm
WHERE rm.school_id = "school_operation_job"."school_id"
AND rm.account_id = app_current_account()
AND rm.status = 'active'
))
WITH CHECK (EXISTS (
SELECT 1 FROM "registrar_membership" rm
WHERE rm.school_id = "school_operation_job"."school_id"
AND rm.account_id = app_current_account()
AND rm.status = 'active'
));
END IF;
END
$$;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM pg_policies
WHERE schemaname = current_schema()
AND tablename = 'school_operation_job_item'
AND policyname = 'school_operation_job_item_registrar_scope'
) THEN
CREATE POLICY "school_operation_job_item_registrar_scope" ON "school_operation_job_item"
USING (EXISTS (
SELECT 1 FROM "school_operation_job" j
JOIN "registrar_membership" rm ON rm.school_id = j.school_id
WHERE j.id = "school_operation_job_item"."job_id"
AND rm.account_id = app_current_account()
AND rm.status = 'active'
))
WITH CHECK (EXISTS (
SELECT 1 FROM "school_operation_job" j
JOIN "registrar_membership" rm ON rm.school_id = j.school_id
WHERE j.id = "school_operation_job_item"."job_id"
AND rm.account_id = app_current_account()
AND rm.status = 'active'
));
END IF;
END
$$;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "school_operation_job", "school_operation_job_item" TO app_rls;

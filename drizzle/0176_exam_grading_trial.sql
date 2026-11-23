ALTER TABLE "exam_check_case" ADD COLUMN "origin" text DEFAULT 'teacher' NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_check_case" ADD COLUMN "note" text;
--> statement-breakpoint
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_origin_ck"
CHECK ("origin" IN ('teacher', 'ai_generated', 'from_review') AND ("note" IS NULL OR length("note") <= 500));
--> statement-breakpoint
CREATE TABLE "exam_grading_trial" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"question_id" uuid NOT NULL,
"check_case_id" uuid NOT NULL,
"recipe_hash" text NOT NULL,
"recipe" jsonb NOT NULL,
"strictness" text NOT NULL,
"run_index" integer NOT NULL,
"profile" text,
"state" text DEFAULT 'pending' NOT NULL,
"points" numeric(8, 2),
"max_points" numeric(8, 2) NOT NULL,
"reason_code" text,
"reason_codes" text[] DEFAULT '{}'::text[] NOT NULL,
"trace" jsonb,
"usage" jsonb,
"operation_id" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_grading_trial_operation_uq" UNIQUE("operation_id"),
CONSTRAINT "exam_grading_trial_run_ck" CHECK ("run_index" BETWEEN 1 AND 3),
CONSTRAINT "exam_grading_trial_hash_ck" CHECK ("recipe_hash" ~ '^[0-9a-f]{64}$'),
CONSTRAINT "exam_grading_trial_state_ck" CHECK ("state" IN ('pending', 'graded', 'needs_review', 'failed', 'unknown_outcome')),
CONSTRAINT "exam_grading_trial_strictness_ck" CHECK ("strictness" IN ('lenient', 'normal', 'strict')),
CONSTRAINT "exam_grading_trial_profile_ck" CHECK ("profile" IS NULL OR "profile" IN ('economy', 'standard', 'detailed')),
CONSTRAINT "exam_grading_trial_points_ck" CHECK ("points" IS NULL OR ("points" >= 0 AND "points" <= "max_points")),
CONSTRAINT "exam_grading_trial_reason_codes_ck" CHECK (cardinality("reason_codes") <= 20 AND ("reason_code" IS NULL OR "reason_code" = "reason_codes"[1]))
);
--> statement-breakpoint
ALTER TABLE "exam_grading_trial" ADD CONSTRAINT "exam_grading_trial_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_trial" ADD CONSTRAINT "exam_grading_trial_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_trial" ADD CONSTRAINT "exam_grading_trial_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_trial" ADD CONSTRAINT "exam_grading_trial_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_trial" ADD CONSTRAINT "exam_grading_trial_check_case_id_exam_check_case_id_fk" FOREIGN KEY ("check_case_id") REFERENCES "public"."exam_check_case"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "exam_grading_trial_question_idx" ON "exam_grading_trial" USING btree ("exam_id", "question_id", "recipe_hash");
--> statement-breakpoint
ALTER TABLE exam_grading_trial ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_grading_trial FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_grading_trial_teacher_owner ON exam_grading_trial FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = exam_grading_trial.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.workspace_id = exam_grading_trial.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_grading_trial.school_id)
) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = exam_grading_trial.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.workspace_id = exam_grading_trial.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_grading_trial.school_id)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_grading_trial TO app_rls;
--> statement-breakpoint
CREATE FUNCTION exam_grading_trial_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM exam e JOIN exam_check_case c ON c.exam_id = e.id
WHERE e.id = NEW.exam_id
AND c.id = NEW.check_case_id
AND c.question_id = NEW.question_id
AND e.workspace_id = NEW.workspace_id
AND e.school_id IS NOT DISTINCT FROM NEW.school_id
AND e.teacher_membership_id = NEW.teacher_membership_id
) THEN RAISE EXCEPTION 'exam grading trial scope mismatch'; END IF;
IF TG_OP = 'UPDATE' AND (NEW.exam_id <> OLD.exam_id OR NEW.check_case_id <> OLD.check_case_id
OR NEW.recipe_hash <> OLD.recipe_hash OR NEW.operation_id <> OLD.operation_id OR NEW.run_index <> OLD.run_index)
THEN RAISE EXCEPTION 'exam grading trial identity is immutable'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER exam_grading_trial_scope BEFORE INSERT OR UPDATE ON exam_grading_trial
FOR EACH ROW EXECUTE FUNCTION exam_grading_trial_scope_guard();
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD COLUMN "exam_trial_id" uuid;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_exam_trial_id_exam_grading_trial_id_fk"
FOREIGN KEY ("exam_trial_id") REFERENCES "public"."exam_grading_trial"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "ai_usage_event_exam_trial_operation_uq"
ON "ai_usage_event" ("exam_trial_id", "exam_operation_key")
WHERE "exam_trial_id" IS NOT NULL AND "exam_operation_key" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" DROP CONSTRAINT "ai_usage_event_exam_work_shape_ck";
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_exam_work_shape_ck"
CHECK (("exam_work_item_id" IS NULL AND "exam_trial_id" IS NULL AND "exam_operation_key" IS NULL) OR
(("exam_work_item_id" IS NULL) <> ("exam_trial_id" IS NULL) AND "run_id" IS NULL AND "conversation_id" IS NULL
AND "operation_key" IS NULL AND "kind" = 'model' AND "exam_operation_key" IS NOT NULL
AND length("exam_operation_key") BETWEEN 1 AND 160));
--> statement-breakpoint
CREATE FUNCTION exam_ai_usage_trial_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.exam_trial_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM exam_grading_trial trial
JOIN teacher_membership teacher ON teacher.id = trial.teacher_membership_id
WHERE trial.id = NEW.exam_trial_id
AND teacher.account_id = NEW.account_id
AND NEW.scope_key = CASE WHEN trial.school_id IS NULL THEN 'personal' ELSE 'school:' || trial.school_id::text END
) THEN RAISE EXCEPTION 'exam AI usage trial scope mismatch'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER ai_usage_event_exam_trial_scope BEFORE INSERT ON ai_usage_event
FOR EACH ROW EXECUTE FUNCTION exam_ai_usage_trial_scope_guard();

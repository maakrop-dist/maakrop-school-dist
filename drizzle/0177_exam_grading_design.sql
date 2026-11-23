ALTER TABLE "exam_grading_route" DROP CONSTRAINT "exam_grading_route_engine_ck";
--> statement-breakpoint
ALTER TABLE "exam_grading_route" ADD CONSTRAINT "exam_grading_route_engine_ck"
CHECK ("engine" IN ('jev', 'llm', 'designer') AND ("engine" <> 'designer' OR "profile" = 'standard'));
--> statement-breakpoint
CREATE TABLE "exam_grading_design" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"question_id" uuid NOT NULL,
"question_revision" integer NOT NULL,
"parent_design_id" uuid,
"intent" text NOT NULL,
"instruction" text,
"status" text DEFAULT 'pending' NOT NULL,
"proposal" jsonb,
"designer_model_id" text,
"route_version" integer,
"operation_id" text NOT NULL,
"usage" jsonb,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_grading_design_operation_uq" UNIQUE("operation_id"),
CONSTRAINT "exam_grading_design_status_ck" CHECK ("status" IN ('pending', 'proposed', 'failed', 'unknown_outcome')),
CONSTRAINT "exam_grading_design_text_ck" CHECK (length("intent") <= 4000 AND ("instruction" IS NULL OR length("instruction") <= 2000)),
CONSTRAINT "exam_grading_design_revision_ck" CHECK ("question_revision" >= 1)
);
--> statement-breakpoint
ALTER TABLE "exam_grading_design" ADD CONSTRAINT "exam_grading_design_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_design" ADD CONSTRAINT "exam_grading_design_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_design" ADD CONSTRAINT "exam_grading_design_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_design" ADD CONSTRAINT "exam_grading_design_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_grading_design" ADD CONSTRAINT "exam_grading_design_parent_design_id_exam_grading_design_id_fk" FOREIGN KEY ("parent_design_id") REFERENCES "public"."exam_grading_design"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "exam_grading_design_question_idx" ON "exam_grading_design" USING btree ("exam_id", "question_id", "created_at");
--> statement-breakpoint
ALTER TABLE exam_grading_design ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_grading_design FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_grading_design_teacher_owner ON exam_grading_design FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = exam_grading_design.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.workspace_id = exam_grading_design.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_grading_design.school_id)
) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = exam_grading_design.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.workspace_id = exam_grading_design.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_grading_design.school_id)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_grading_design TO app_rls;
--> statement-breakpoint
CREATE FUNCTION exam_grading_design_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM exam e JOIN exam_draft_question q ON q.exam_id = e.id
WHERE e.id = NEW.exam_id
AND q.id = NEW.question_id
AND e.workspace_id = NEW.workspace_id
AND e.school_id IS NOT DISTINCT FROM NEW.school_id
AND e.teacher_membership_id = NEW.teacher_membership_id
) THEN RAISE EXCEPTION 'exam grading design scope mismatch'; END IF;
IF NEW.parent_design_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM exam_grading_design p WHERE p.id = NEW.parent_design_id AND p.question_id = NEW.question_id
) THEN RAISE EXCEPTION 'exam grading design parent mismatch'; END IF;
IF TG_OP = 'UPDATE' AND (NEW.exam_id <> OLD.exam_id OR NEW.question_id <> OLD.question_id
OR NEW.operation_id <> OLD.operation_id OR NEW.parent_design_id IS DISTINCT FROM OLD.parent_design_id)
THEN RAISE EXCEPTION 'exam grading design identity is immutable'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER exam_grading_design_scope BEFORE INSERT OR UPDATE ON exam_grading_design
FOR EACH ROW EXECUTE FUNCTION exam_grading_design_scope_guard();
--> statement-breakpoint
ALTER TABLE "exam_check_case" ADD COLUMN "design_id" uuid;
--> statement-breakpoint
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_design_id_exam_grading_design_id_fk"
FOREIGN KEY ("design_id") REFERENCES "public"."exam_grading_design"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_check_case" ADD CONSTRAINT "exam_check_case_design_origin_ck"
CHECK (("origin" = 'ai_generated') = ("design_id" IS NOT NULL));
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD COLUMN "exam_design_id" uuid;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_exam_design_id_exam_grading_design_id_fk"
FOREIGN KEY ("exam_design_id") REFERENCES "public"."exam_grading_design"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "ai_usage_event_exam_design_operation_uq"
ON "ai_usage_event" ("exam_design_id", "exam_operation_key")
WHERE "exam_design_id" IS NOT NULL AND "exam_operation_key" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" DROP CONSTRAINT "ai_usage_event_exam_work_shape_ck";
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_exam_work_shape_ck"
CHECK ((num_nonnulls("exam_work_item_id", "exam_trial_id", "exam_design_id") = 0 AND "exam_operation_key" IS NULL) OR
(num_nonnulls("exam_work_item_id", "exam_trial_id", "exam_design_id") = 1 AND "run_id" IS NULL
AND "conversation_id" IS NULL AND "operation_key" IS NULL AND "kind" = 'model'
AND "exam_operation_key" IS NOT NULL AND length("exam_operation_key") BETWEEN 1 AND 160));
--> statement-breakpoint
CREATE FUNCTION exam_ai_usage_design_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.exam_design_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM exam_grading_design design
JOIN teacher_membership teacher ON teacher.id = design.teacher_membership_id
WHERE design.id = NEW.exam_design_id
AND teacher.account_id = NEW.account_id
AND NEW.scope_key = CASE WHEN design.school_id IS NULL THEN 'personal' ELSE 'school:' || design.school_id::text END
) THEN RAISE EXCEPTION 'exam AI usage design scope mismatch'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER ai_usage_event_exam_design_scope BEFORE INSERT ON ai_usage_event
FOR EACH ROW EXECUTE FUNCTION exam_ai_usage_design_scope_guard();

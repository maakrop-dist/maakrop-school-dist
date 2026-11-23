ALTER TABLE "ai_usage_event" ADD COLUMN "exam_work_item_id" uuid;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD COLUMN "exam_operation_key" text;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_exam_work_item_id_exam_grade_work_item_id_fk"
FOREIGN KEY ("exam_work_item_id") REFERENCES "public"."exam_grade_work_item"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE UNIQUE INDEX "ai_usage_event_exam_work_operation_uq"
ON "ai_usage_event" ("exam_work_item_id", "exam_operation_key")
WHERE "exam_work_item_id" IS NOT NULL AND "exam_operation_key" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_exam_work_shape_ck"
CHECK (("exam_work_item_id" IS NULL AND "exam_operation_key" IS NULL) OR
("exam_work_item_id" IS NOT NULL AND "run_id" IS NULL AND "conversation_id" IS NULL
AND "operation_key" IS NULL AND "kind" = 'model' AND length("exam_operation_key") BETWEEN 1 AND 160));
--> statement-breakpoint
CREATE FUNCTION exam_ai_usage_work_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.exam_work_item_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM exam_grade_work_item item
JOIN teacher_membership teacher ON teacher.id = item.teacher_membership_id
WHERE item.id = NEW.exam_work_item_id
AND teacher.account_id = NEW.account_id
AND NEW.scope_key = CASE WHEN item.school_id IS NULL THEN 'personal' ELSE 'school:' || item.school_id::text END
) THEN RAISE EXCEPTION 'exam AI usage work item scope mismatch'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER ai_usage_event_exam_work_scope BEFORE INSERT ON ai_usage_event
FOR EACH ROW EXECUTE FUNCTION exam_ai_usage_work_scope_guard();

ALTER TABLE "exam_draft_question" ADD COLUMN "grading_recipe" jsonb;
--> statement-breakpoint
ALTER TABLE "exam_draft_question" DROP CONSTRAINT "exam_draft_question_mode_ck";
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_mode_ck"
CHECK ("grading_mode" IN ('exact', 'jev', 'llm', 'teacher', 'recipe'));
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_recipe_ck"
CHECK (("grading_mode" = 'recipe') = ("grading_recipe" IS NOT NULL AND jsonb_typeof("grading_recipe") = 'object'));
--> statement-breakpoint
ALTER TABLE "exam_grade_item" ADD COLUMN "reason_code" text;
--> statement-breakpoint
ALTER TABLE "exam_grade_item" ADD COLUMN "reason_codes" text[] DEFAULT '{}'::text[] NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_grade_item" ADD CONSTRAINT "exam_grade_item_reason_codes_ck"
CHECK (cardinality("reason_codes") <= 20 AND ("reason_code" IS NULL OR "reason_code" = "reason_codes"[1]));

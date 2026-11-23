ALTER TABLE "exam_draft_question" ADD COLUMN "min_answer_chars" integer;
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD COLUMN "max_answer_chars" integer;
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_answer_chars_ck"
CHECK (("min_answer_chars" IS NULL OR "min_answer_chars" >= 0)
AND ("max_answer_chars" IS NULL OR "max_answer_chars" BETWEEN 1 AND 10000)
AND ("min_answer_chars" IS NULL OR "max_answer_chars" IS NULL OR "min_answer_chars" <= "max_answer_chars"));

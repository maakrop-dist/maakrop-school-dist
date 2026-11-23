ALTER TABLE "exam_draft_question" ADD COLUMN "media" jsonb;
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD CONSTRAINT "exam_draft_question_media_ck" CHECK ("media" IS NULL OR (jsonb_typeof("media") = 'array' AND jsonb_array_length("media") <= 3));

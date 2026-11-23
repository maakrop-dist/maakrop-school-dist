ALTER TABLE "ai_message_feedback"
ADD COLUMN "reason_code" text,
ADD COLUMN "reason_note" text;
--> statement-breakpoint
ALTER TABLE "ai_message_feedback"
ADD CONSTRAINT "ai_message_feedback_reason_code_ck"
CHECK (
"reason_code" IS NULL
OR "reason_code" IN ('incorrect', 'not_followed', 'incomplete', 'confusing', 'tool_problem')
),
ADD CONSTRAINT "ai_message_feedback_reason_note_length_ck"
CHECK ("reason_note" IS NULL OR char_length("reason_note") <= 1000),
ADD CONSTRAINT "ai_message_feedback_reason_only_down_ck"
CHECK ("rating" = 'down' OR ("reason_code" IS NULL AND "reason_note" IS NULL));

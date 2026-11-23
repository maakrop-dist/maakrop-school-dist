ALTER TABLE "exam" ADD COLUMN "completion_message" jsonb;
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_completion_message_ck"
CHECK ("completion_message" IS NULL OR (jsonb_typeof("completion_message") = 'object' AND "completion_message" ->> 'type' = 'doc'));
--> statement-breakpoint
ALTER TABLE "exam" ADD COLUMN "appearance" jsonb;
--> statement-breakpoint
ALTER TABLE "exam" ADD CONSTRAINT "exam_appearance_ck" CHECK ("appearance" IS NULL OR jsonb_typeof("appearance") = 'object');

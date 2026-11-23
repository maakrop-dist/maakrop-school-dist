ALTER TABLE "exam_delivery" ADD COLUMN "shuffle_questions" boolean DEFAULT false NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "shuffle_choices" boolean DEFAULT false NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_shuffle_mode_ck"
CHECK ("mode" = 'online' OR (NOT "shuffle_questions" AND NOT "shuffle_choices"));
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD COLUMN "shuffle_seed" text;
--> statement-breakpoint
ALTER TABLE "exam_attempt" ADD CONSTRAINT "exam_attempt_shuffle_seed_ck"
CHECK ("shuffle_seed" IS NULL OR ("source" = 'online' AND "shuffle_seed" ~ '^[A-Za-z0-9_-]{22}$'));
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD COLUMN "pin_position" boolean DEFAULT false NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_draft_question" ADD COLUMN "lock_choice_order" boolean DEFAULT false NOT NULL;

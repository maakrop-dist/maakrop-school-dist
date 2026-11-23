ALTER TYPE "public"."notification_audience" ADD VALUE IF NOT EXISTS 'teacher';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'submission_returned';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'grading_exception_granted';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'grading_window_changed';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'school_announcement';--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "notification_inbox_idx" ON "notification" ("recipient_account_id", "audience", "read_at");

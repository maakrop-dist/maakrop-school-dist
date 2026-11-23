ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'classwork_assigned';
--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'classwork_due_soon';
--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'classwork_returned';
--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'classwork_comment';

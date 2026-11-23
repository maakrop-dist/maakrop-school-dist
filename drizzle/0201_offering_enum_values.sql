ALTER TYPE "public"."submission_ref_type" ADD VALUE IF NOT EXISTS 'offering_attendance';--> statement-breakpoint
ALTER TYPE "public"."submission_ref_type" ADD VALUE IF NOT EXISTS 'offering_score';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'offering_proposal_status';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'offering_staff_invite';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'offering_registration';--> statement-breakpoint
ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'offering_roster_changed';

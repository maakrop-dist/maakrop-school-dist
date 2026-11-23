ALTER TYPE "public"."notification_event_type" ADD VALUE IF NOT EXISTS 'cert_issued';--> statement-breakpoint
ALTER TABLE "home_location_submission" ADD COLUMN IF NOT EXISTS "province_code" text;
ALTER TABLE "home_location_submission" ADD COLUMN IF NOT EXISTS "district_code" text;
ALTER TABLE "home_location_submission" ADD COLUMN IF NOT EXISTS "subdistrict_code" text;
ALTER TABLE "home_location_submission" ADD COLUMN IF NOT EXISTS "postal_code" text;

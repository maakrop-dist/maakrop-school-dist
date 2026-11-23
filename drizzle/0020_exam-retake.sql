ALTER TYPE "public"."assessment_type" ADD VALUE 'midterm';--> statement-breakpoint
ALTER TYPE "public"."assessment_type" ADD VALUE 'final';--> statement-breakpoint
ALTER TABLE "assessment" ADD COLUMN "pass_score" numeric(6, 2);
ALTER TABLE "score" ADD COLUMN "retake_value" numeric(8, 2);

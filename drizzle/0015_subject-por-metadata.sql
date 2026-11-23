CREATE TYPE "public"."course_type" AS ENUM('basic', 'additional', 'activity');--> statement-breakpoint
CREATE TYPE "public"."learning_area" AS ENUM('thai', 'math', 'science_tech', 'social', 'health_pe', 'arts', 'career', 'foreign_lang');--> statement-breakpoint
ALTER TABLE "subject" ADD COLUMN "course_type" "course_type";
ALTER TABLE "subject" ADD COLUMN "learning_area" "learning_area";
ALTER TABLE "subject" ADD COLUMN "hours_per_week" integer;
ALTER TABLE "subject" ADD COLUMN "total_hours" integer;

ALTER TABLE "teacher_portfolio_folder" ADD COLUMN IF NOT EXISTS "color" smallint DEFAULT 0 NOT NULL;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" ADD COLUMN IF NOT EXISTS "pinned_at" timestamp with time zone;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_file" ADD COLUMN IF NOT EXISTS "pinned_at" timestamp with time zone;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" DROP CONSTRAINT IF EXISTS "teacher_portfolio_folder_color_ck";
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" ADD CONSTRAINT "teacher_portfolio_folder_color_ck" CHECK ("teacher_portfolio_folder"."color" between 0 and 8);
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" DROP CONSTRAINT IF EXISTS "teacher_portfolio_folder_system_state_ck";
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" ADD CONSTRAINT "teacher_portfolio_folder_system_state_ck" CHECK ("teacher_portfolio_folder"."folder_kind" = 'user' or ("teacher_portfolio_folder"."is_starred" = false and "teacher_portfolio_folder"."trashed_at" is null and "teacher_portfolio_folder"."pinned_at" is null and "teacher_portfolio_folder"."color" = 0));
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_file" DROP CONSTRAINT IF EXISTS "teacher_portfolio_file_source_state_ck";
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_file" ADD CONSTRAINT "teacher_portfolio_file_source_state_ck" CHECK ("teacher_portfolio_file"."placement_kind" = 'user' or ("teacher_portfolio_file"."is_starred" = false and "teacher_portfolio_file"."trashed_at" is null and "teacher_portfolio_file"."pinned_at" is null));

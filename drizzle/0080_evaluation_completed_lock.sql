ALTER TABLE "course_evaluation" ADD COLUMN IF NOT EXISTS "completed_at" timestamp with time zone;
ALTER TABLE "course_evaluation" ADD COLUMN IF NOT EXISTS "completed_by" uuid;
DO $$ BEGIN
ALTER TABLE "course_evaluation"
ADD CONSTRAINT "course_evaluation_completed_by_account_id_fk"
FOREIGN KEY ("completed_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION
WHEN duplicate_object THEN NULL;
END $$;

ALTER TABLE "cohort_classroom" ALTER COLUMN "workspace_id" DROP NOT NULL;
ALTER TABLE "cohort_classroom" ADD CONSTRAINT "cohort_classroom_scope_ck" CHECK (workspace_id IS NOT NULL OR school_id IS NOT NULL);
CREATE UNIQUE INDEX "cohort_classroom_school_entry_uq" ON "cohort_classroom" ("school_id", "education_level", "entry_grade_number", "entry_year", "room_number") WHERE school_id IS NOT NULL;

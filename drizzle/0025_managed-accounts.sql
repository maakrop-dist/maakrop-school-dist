ALTER TABLE "account" ADD COLUMN "managed_by_school_id" uuid;
ALTER TABLE "account" ADD COLUMN "must_change_password" boolean DEFAULT false NOT NULL;
CREATE INDEX "account_managed_school_idx" ON "account" ("managed_by_school_id") WHERE "managed_by_school_id" IS NOT NULL;
ALTER TABLE "school" ADD COLUMN "student_account_match_field" text;

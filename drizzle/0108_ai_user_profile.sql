CREATE TABLE IF NOT EXISTS "ai_user_profile" (
"account_id" uuid PRIMARY KEY NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"teaching_subjects" text,
"grade_levels" text,
"response_style" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_user_profile_not_empty_ck" CHECK (
"teaching_subjects" IS NOT NULL OR "grade_levels" IS NOT NULL OR "response_style" IS NOT NULL
),
CONSTRAINT "ai_user_profile_subjects_length_ck" CHECK (
"teaching_subjects" IS NULL OR char_length("teaching_subjects") <= 600
),
CONSTRAINT "ai_user_profile_levels_length_ck" CHECK (
"grade_levels" IS NULL OR char_length("grade_levels") <= 400
),
CONSTRAINT "ai_user_profile_style_length_ck" CHECK (
"response_style" IS NULL OR char_length("response_style") <= 800
)
);
--> statement-breakpoint
ALTER TABLE "ai_user_profile" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_user_profile" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_user_profile_self ON ai_user_profile;
CREATE POLICY ai_user_profile_self ON ai_user_profile
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_user_profile" TO app_rls;

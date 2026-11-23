ALTER TABLE "ai_analysis_learner_ref"
ADD COLUMN "analysis_data" jsonb NOT NULL DEFAULT '{}'::jsonb;
--> statement-breakpoint
ALTER TABLE "ai_analysis_learner_ref"
ADD CONSTRAINT "ai_analysis_learner_ref_data_object_ck"
CHECK (jsonb_typeof("analysis_data") = 'object');
--> statement-breakpoint
ALTER TABLE "ai_analysis_learner_ref"
ADD CONSTRAINT "ai_analysis_learner_ref_data_size_ck"
CHECK (octet_length("analysis_data"::text) <= 65536);

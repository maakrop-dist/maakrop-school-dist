CREATE TABLE "score_policy" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"exam_eligibility_min_pct" numeric(5, 2),
"incomplete_rule" jsonb,
"free_mode" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "score_policy_ta_uq" UNIQUE("teaching_assignment_id")
);
--> statement-breakpoint
ALTER TABLE "score_policy" ADD CONSTRAINT "score_policy_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;

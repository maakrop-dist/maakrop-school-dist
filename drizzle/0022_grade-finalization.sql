CREATE TABLE "grade_finalization" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"teaching_assignment_id" uuid NOT NULL,
"round" integer NOT NULL,
"cut_at" timestamp with time zone DEFAULT now() NOT NULL,
"actor_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "grade_finalization_ta_round_uq" UNIQUE("teaching_assignment_id","round")
);
--> statement-breakpoint
CREATE TABLE "grade_finalization_result" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"finalization_id" uuid NOT NULL,
"student_id" uuid NOT NULL,
"percent" numeric(6, 2),
"grade_band_id" uuid,
"grade_label" text NOT NULL,
"auto_flag" text,
"remediable" boolean DEFAULT false NOT NULL,
"waived_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "grade_finalization_result_uq" UNIQUE("finalization_id","student_id")
);
--> statement-breakpoint
ALTER TABLE "grade_finalization" ADD CONSTRAINT "grade_finalization_actor_account_id_account_id_fk" FOREIGN KEY ("actor_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_finalization" ADD CONSTRAINT "grade_finalization_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_finalization_result" ADD CONSTRAINT "grade_finalization_result_finalization_id_grade_finalization_id_fk" FOREIGN KEY ("finalization_id") REFERENCES "public"."grade_finalization"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "grade_finalization_result" ADD CONSTRAINT "grade_finalization_result_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "grade_finalization_result" ADD CONSTRAINT "grade_finalization_result_grade_band_id_grade_band_id_fk" FOREIGN KEY ("grade_band_id") REFERENCES "public"."grade_band"("id") ON DELETE no action ON UPDATE no action;

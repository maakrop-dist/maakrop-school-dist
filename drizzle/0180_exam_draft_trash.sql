CREATE TABLE "exam_draft_trash" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL,
"school_id" uuid,
"teacher_membership_id" uuid NOT NULL,
"exam_id" uuid NOT NULL,
"item_type" text NOT NULL,
"payload" jsonb NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "exam_draft_trash_type_ck" CHECK ("item_type" IN ('questions', 'section'))
);
--> statement-breakpoint
ALTER TABLE "exam_draft_trash" ADD CONSTRAINT "exam_draft_trash_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_draft_trash" ADD CONSTRAINT "exam_draft_trash_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_draft_trash" ADD CONSTRAINT "exam_draft_trash_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "exam_draft_trash" ADD CONSTRAINT "exam_draft_trash_exam_id_exam_id_fk" FOREIGN KEY ("exam_id") REFERENCES "public"."exam"("id") ON DELETE no action ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "exam_draft_trash_exam_idx" ON "exam_draft_trash" USING btree ("exam_id", "created_at");
--> statement-breakpoint
ALTER TABLE exam_draft_trash ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_draft_trash FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_draft_trash_teacher_owner ON exam_draft_trash FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = exam_draft_trash.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.workspace_id = exam_draft_trash.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_draft_trash.school_id)
) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm
WHERE tm.id = exam_draft_trash.teacher_membership_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND tm.workspace_id = exam_draft_trash.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_draft_trash.school_id)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_draft_trash TO app_rls;

CREATE TYPE "teacher_assistant_item_state_value" AS ENUM ('dismissed', 'snoozed', 'acknowledged');
--> statement-breakpoint
CREATE TABLE "teacher_assistant_item_state" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"teacher_membership_id" uuid NOT NULL REFERENCES "teacher_membership"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"academic_term_id" uuid NOT NULL REFERENCES "academic_term"("id") ON DELETE CASCADE,
"item_key" text NOT NULL,
"fingerprint" text NOT NULL,
"state" "teacher_assistant_item_state_value" NOT NULL,
"snoozed_until" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_assistant_item_state_scope_ck" CHECK ((("workspace_id" IS NOT NULL)::int + ("school_id" IS NOT NULL)::int) = 1),
CONSTRAINT "teacher_assistant_item_state_snooze_ck" CHECK (("state" = 'snoozed' AND "snoozed_until" IS NOT NULL) OR ("state" <> 'snoozed' AND "snoozed_until" IS NULL))
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_assistant_item_state_identity_uq" ON "teacher_assistant_item_state" ("account_id", "item_key", "fingerprint");
--> statement-breakpoint
CREATE INDEX "teacher_assistant_item_state_term_snooze_idx" ON "teacher_assistant_item_state" ("account_id", "academic_term_id", "snoozed_until");
--> statement-breakpoint
CREATE INDEX "teacher_assistant_item_state_membership_idx" ON "teacher_assistant_item_state" ("teacher_membership_id");
--> statement-breakpoint
ALTER TABLE "teacher_assistant_item_state" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_assistant_item_state" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_assistant_item_state_owner" ON "teacher_assistant_item_state"
FOR ALL TO app_rls
USING (
"account_id" = app_current_account()
AND EXISTS (
SELECT 1 FROM "teacher_membership" tm
WHERE tm."id" = "teacher_assistant_item_state"."teacher_membership_id"
AND tm."account_id" = app_current_account()
AND tm."status" = 'active'
AND (
("teacher_assistant_item_state"."workspace_id" IS NOT NULL
AND tm."workspace_id" = "teacher_assistant_item_state"."workspace_id"
AND tm."school_id" IS NULL)
OR
("teacher_assistant_item_state"."school_id" IS NOT NULL
AND tm."school_id" = "teacher_assistant_item_state"."school_id")
)
)
AND EXISTS (
SELECT 1 FROM "academic_term" term
WHERE term."id" = "teacher_assistant_item_state"."academic_term_id"
AND term."workspace_id" IS NOT DISTINCT FROM "teacher_assistant_item_state"."workspace_id"
AND term."school_id" IS NOT DISTINCT FROM "teacher_assistant_item_state"."school_id"
)
)
WITH CHECK (
"account_id" = app_current_account()
AND EXISTS (
SELECT 1 FROM "teacher_membership" tm
WHERE tm."id" = "teacher_assistant_item_state"."teacher_membership_id"
AND tm."account_id" = app_current_account()
AND tm."status" = 'active'
AND (
("teacher_assistant_item_state"."workspace_id" IS NOT NULL
AND tm."workspace_id" = "teacher_assistant_item_state"."workspace_id"
AND tm."school_id" IS NULL)
OR
("teacher_assistant_item_state"."school_id" IS NOT NULL
AND tm."school_id" = "teacher_assistant_item_state"."school_id")
)
)
AND EXISTS (
SELECT 1 FROM "academic_term" term
WHERE term."id" = "teacher_assistant_item_state"."academic_term_id"
AND term."workspace_id" IS NOT DISTINCT FROM "teacher_assistant_item_state"."workspace_id"
AND term."school_id" IS NOT DISTINCT FROM "teacher_assistant_item_state"."school_id"
)
);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_assistant_item_state" TO app_rls;

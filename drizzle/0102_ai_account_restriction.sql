CREATE TABLE IF NOT EXISTS "ai_account_restriction" (
"account_id" uuid PRIMARY KEY NOT NULL,
"mode" text NOT NULL DEFAULT 'blocked',
"credits_per_day" integer,
"reason" text,
"created_by" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_account_restriction_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_account_restriction_created_by_fk" FOREIGN KEY ("created_by") REFERENCES "account"("id") ON DELETE SET NULL,
CONSTRAINT "ai_account_restriction_mode_ck" CHECK ("mode" IN ('blocked', 'limited')),
CONSTRAINT "ai_account_restriction_shape_ck" CHECK (
("mode" = 'blocked' AND "credits_per_day" IS NULL)
OR ("mode" = 'limited' AND "credits_per_day" IS NOT NULL AND "credits_per_day" >= 0)
)
);
--> statement-breakpoint
ALTER TABLE "ai_account_restriction" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_account_restriction" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON "ai_account_restriction" FROM app_rls;

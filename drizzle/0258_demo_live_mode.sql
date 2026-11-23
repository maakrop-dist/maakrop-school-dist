ALTER TABLE "account" ADD COLUMN IF NOT EXISTS "is_demo" boolean DEFAULT false NOT NULL;
--> statement-breakpoint
ALTER TABLE "account" ADD COLUMN IF NOT EXISTS "expires_at" timestamp with time zone;
--> statement-breakpoint
ALTER TABLE "workspace" ADD COLUMN IF NOT EXISTS "is_demo" boolean DEFAULT false NOT NULL;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "account_is_demo_idx" ON "account" ("is_demo");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "workspace_is_demo_idx" ON "workspace" ("is_demo");

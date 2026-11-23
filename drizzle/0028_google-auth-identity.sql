CREATE INDEX IF NOT EXISTS "auth_session_user_idx" ON "auth_session" USING btree ("user_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "auth_account_user_idx" ON "auth_account" USING btree ("user_id");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "auth_account_provider_account_uq" ON "auth_account" USING btree ("provider_id", "account_id");

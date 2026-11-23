ALTER TABLE "audit_log" ALTER COLUMN "actor_account_id" DROP NOT NULL;
ALTER TABLE "audit_log" ADD COLUMN "actor_kind" text DEFAULT 'account' NOT NULL;--> statement-breakpoint
ALTER TABLE "audit_log" ADD CONSTRAINT "audit_log_actor_kind_ck" CHECK (("actor_kind" = 'account' AND "actor_account_id" IS NOT NULL) OR ("actor_kind" = 'guest' AND "actor_account_id" IS NULL));

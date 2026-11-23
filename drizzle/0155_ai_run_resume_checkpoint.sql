ALTER TABLE "ai_run" ADD COLUMN "interruption_reason" text;
--> statement-breakpoint
ALTER TABLE "ai_run" ADD COLUMN "resume_checkpoint" jsonb;
--> statement-breakpoint
ALTER TABLE "ai_run" ADD COLUMN "resumed_from_run_id" uuid;
--> statement-breakpoint
ALTER TABLE "ai_run" DROP CONSTRAINT IF EXISTS "ai_run_status_ck";
--> statement-breakpoint
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_status_ck" CHECK ("status" IN ('queued', 'running', 'awaiting_approval', 'succeeded', 'failed', 'cancelled', 'interrupted'));
--> statement-breakpoint
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_interruption_reason_ck" CHECK ("interruption_reason" IS NULL OR "interruption_reason" IN ('credit_exhausted', 'connection_interrupted', 'user_stopped'));
--> statement-breakpoint
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_interrupted_shape_ck" CHECK ("status" <> 'interrupted' OR "interruption_reason" IS NOT NULL);
--> statement-breakpoint
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_resumed_from_run_id_ai_run_id_fk" FOREIGN KEY ("resumed_from_run_id") REFERENCES "public"."ai_run"("id") ON DELETE set null ON UPDATE no action;
--> statement-breakpoint
CREATE INDEX "ai_run_resumed_from_idx" ON "ai_run" USING btree ("resumed_from_run_id") WHERE "resumed_from_run_id" IS NOT NULL;

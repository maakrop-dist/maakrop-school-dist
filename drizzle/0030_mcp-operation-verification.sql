CREATE TABLE IF NOT EXISTS "integration_operation_verification" (
"operation_id" uuid PRIMARY KEY NOT NULL,
"account_id" uuid NOT NULL,
"client_id" text NOT NULL,
"approved_changes" jsonb NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"expires_at" timestamp with time zone DEFAULT (now() + interval '24 hours') NOT NULL
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_verification_account_client_idx" ON "integration_operation_verification" USING btree ("account_id", "client_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "integration_operation_verification_expiry_idx" ON "integration_operation_verification" USING btree ("expires_at");
--> statement-breakpoint
ALTER TABLE "integration_operation_verification" ADD CONSTRAINT "integration_operation_verification_operation_id_integration_operation_id_fk" FOREIGN KEY ("operation_id") REFERENCES "public"."integration_operation"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
ALTER TABLE "integration_operation_verification" ADD CONSTRAINT "integration_operation_verification_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE cascade ON UPDATE no action;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION "archive_integration_operation_for_verification"()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
IF NEW.tool_name = 'teacher_change_set'
AND NEW.status = 'committed'
AND OLD.proposed_changes IS NOT NULL
AND NEW.proposed_changes IS NULL
THEN
INSERT INTO integration_operation_verification (
operation_id,
account_id,
client_id,
approved_changes,
created_at,
expires_at
) VALUES (
NEW.id,
NEW.account_id,
NEW.client_id,
OLD.proposed_changes,
COALESCE(NEW.committed_at, now()),
COALESCE(NEW.committed_at, now()) + interval '24 hours'
)
ON CONFLICT (operation_id) DO NOTHING;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS "integration_operation_archive_verification_trg" ON "integration_operation";
--> statement-breakpoint
CREATE TRIGGER "integration_operation_archive_verification_trg"
AFTER UPDATE OF "status", "proposed_changes" ON "integration_operation"
FOR EACH ROW
EXECUTE FUNCTION "archive_integration_operation_for_verification"();

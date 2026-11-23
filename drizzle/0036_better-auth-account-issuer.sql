ALTER TABLE "auth_account" ADD COLUMN "issuer" text;
--> statement-breakpoint
CREATE FUNCTION "auth_account_fill_issuer"()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
IF NEW."issuer" IS NULL THEN
NEW."issuer" := CASE
WHEN NEW."provider_id" = 'credential' THEN 'local:credential'
WHEN NEW."provider_id" = 'google' THEN 'https://accounts.google.com'
ELSE NULL
END;
END IF;
IF NEW."issuer" IS NULL THEN
RAISE EXCEPTION
'Better Auth account issuer mapping is missing for provider_id=%',
NEW."provider_id"
USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER "auth_account_fill_issuer_before_write"
BEFORE INSERT OR UPDATE ON "auth_account"
FOR EACH ROW
EXECUTE FUNCTION "auth_account_fill_issuer"();
--> statement-breakpoint
UPDATE "auth_account"
SET "issuer" = CASE
WHEN "provider_id" = 'credential' THEN 'local:credential'
WHEN "provider_id" = 'google' THEN 'https://accounts.google.com'
ELSE NULL
END
WHERE "issuer" IS NULL;
--> statement-breakpoint
DO $$
BEGIN
IF EXISTS (
SELECT 1
FROM "auth_account"
WHERE "issuer" IS NULL
) THEN
RAISE EXCEPTION
'Better Auth account issuer backfill requires a reviewed mapping for every provider_id';
END IF;
END
$$;
--> statement-breakpoint
ALTER TABLE "auth_account" ALTER COLUMN "issuer" SET NOT NULL;
--> statement-breakpoint
DROP INDEX "auth_account_provider_account_uq";
--> statement-breakpoint
CREATE UNIQUE INDEX "auth_account_provider_account_uq"
ON "auth_account" USING btree ("issuer", "account_id");

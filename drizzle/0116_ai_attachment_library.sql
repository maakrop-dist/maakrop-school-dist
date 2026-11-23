ALTER TABLE "ai_attachment" ADD COLUMN IF NOT EXISTS "asset_id" uuid;
--> statement-breakpoint
ALTER TABLE "ai_attachment" DROP CONSTRAINT IF EXISTS "ai_attachment_asset_id_fkey";
ALTER TABLE "ai_attachment" DROP CONSTRAINT IF EXISTS "ai_attachment_asset_id_teacher_asset_id_fk";
ALTER TABLE "ai_attachment" DROP CONSTRAINT IF EXISTS "ai_attachment_asset_fk";
ALTER TABLE "ai_attachment" ADD CONSTRAINT "ai_attachment_asset_fk"
FOREIGN KEY ("asset_id") REFERENCES "teacher_asset"("id") ON DELETE CASCADE;
--> statement-breakpoint
ALTER TABLE "ai_attachment" ALTER COLUMN "storage_key" DROP NOT NULL;
--> statement-breakpoint
DROP INDEX IF EXISTS "ai_attachment_storage_key_uq";
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_attachment_storage_key_uq"
ON "ai_attachment" ("storage_key") WHERE "storage_key" IS NOT NULL;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_attachment_asset_idx"
ON "ai_attachment" ("asset_id") WHERE "asset_id" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "ai_attachment" DROP CONSTRAINT IF EXISTS "ai_attachment_source_ck";
ALTER TABLE "ai_attachment" ADD CONSTRAINT "ai_attachment_source_ck"
CHECK (num_nonnulls("storage_key", "asset_id") >= 1);

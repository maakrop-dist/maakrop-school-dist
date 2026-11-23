DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'material_file_kind') THEN
CREATE TYPE "public"."material_file_kind" AS ENUM('html', 'pdf', 'image', 'document', 'archive', 'other');
END IF;
END
$$;
--> statement-breakpoint
ALTER TABLE "teaching_material"
ADD COLUMN IF NOT EXISTS "features" text[] DEFAULT '{}' NOT NULL,
ADD COLUMN IF NOT EXISTS "allow_camera" boolean DEFAULT false NOT NULL,
ADD COLUMN IF NOT EXISTS "allow_microphone" boolean DEFAULT false NOT NULL,
ADD COLUMN IF NOT EXISTS "allow_download" boolean DEFAULT false NOT NULL,
ADD COLUMN IF NOT EXISTS "file_kind" "material_file_kind" DEFAULT 'html' NOT NULL,
ADD COLUMN IF NOT EXISTS "file_name" text,
ADD COLUMN IF NOT EXISTS "mime_type" text,
ADD COLUMN IF NOT EXISTS "guide_doc" jsonb,
ADD COLUMN IF NOT EXISTS "guide_html" text;
--> statement-breakpoint
UPDATE "teaching_material" SET "mime_type" = 'text/html' WHERE "mime_type" IS NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "material_favorite" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"material_id" uuid NOT NULL REFERENCES "teaching_material"("id") ON DELETE CASCADE,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "material_favorite_once_uq" ON "material_favorite" ("account_id", "material_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "material_favorite_account_idx" ON "material_favorite" ("account_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "teaching_material_kind_idx" ON "teaching_material" ("status", "file_kind");

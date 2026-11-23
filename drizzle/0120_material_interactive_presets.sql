ALTER TABLE "teaching_material"
ADD COLUMN IF NOT EXISTS "bridge_protocol_version" integer,
ADD COLUMN IF NOT EXISTS "config_schema_version" integer,
ADD COLUMN IF NOT EXISTS "bridge_validated_at" timestamp with time zone;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "material_preset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"material_id" uuid NOT NULL REFERENCES "teaching_material"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"name" text NOT NULL,
"config" jsonb NOT NULL,
"config_schema_version" integer NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "material_preset_name_nonempty" CHECK (length(btrim("name")) BETWEEN 1 AND 120),
CONSTRAINT "material_preset_schema_positive" CHECK ("config_schema_version" > 0),
CONSTRAINT "material_preset_config_object" CHECK (jsonb_typeof("config") = 'object')
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "material_preset_owner_material_name_uq"
ON "material_preset" ("owner_account_id", "material_id", "name");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "material_preset_owner_material_updated_idx"
ON "material_preset" ("owner_account_id", "material_id", "updated_at" DESC);
--> statement-breakpoint
ALTER TABLE "material_preset" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "material_preset" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "material_preset_owner" ON "material_preset";
CREATE POLICY "material_preset_owner" ON "material_preset"
USING      ("owner_account_id" = app_current_account())
WITH CHECK ("owner_account_id" = app_current_account());
GRANT SELECT, INSERT, UPDATE, DELETE ON "material_preset" TO app_rls;

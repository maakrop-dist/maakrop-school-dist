CREATE TYPE "teacher_portfolio_block_kind" AS ENUM ('hero', 'about', 'works', 'gallery', 'stats', 'timeline', 'text', 'video', 'certificates', 'contact', 'divider');
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ADD COLUMN IF NOT EXISTS "kind" "teacher_portfolio_block_kind" DEFAULT 'works' NOT NULL;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ADD COLUMN IF NOT EXISTS "settings" jsonb DEFAULT '{}'::jsonb NOT NULL;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ADD COLUMN IF NOT EXISTS "collection_id" uuid;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ALTER COLUMN "title" SET DEFAULT '';
--> statement-breakpoint
DO $$ BEGIN
ALTER TABLE "teacher_portfolio_section" ADD CONSTRAINT "teacher_portfolio_section_collection_fk" FOREIGN KEY ("collection_id") REFERENCES "teacher_work_collection"("id") ON DELETE set null;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "teacher_portfolio_section_collection_idx" ON "teacher_portfolio_section" ("collection_id");
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" DROP CONSTRAINT IF EXISTS "teacher_portfolio_section_title_ck";
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ADD CONSTRAINT "teacher_portfolio_section_title_ck" CHECK (length(btrim("teacher_portfolio_section"."title")) <= 240);
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" DROP CONSTRAINT IF EXISTS "teacher_portfolio_section_settings_ck";
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ADD CONSTRAINT "teacher_portfolio_section_settings_ck" CHECK (pg_column_size("teacher_portfolio_section"."settings") <= 8000);
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" DROP CONSTRAINT IF EXISTS "teacher_portfolio_section_collection_ck";
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ADD CONSTRAINT "teacher_portfolio_section_collection_ck" CHECK ("teacher_portfolio_section"."collection_id" is null or "teacher_portfolio_section"."kind" = 'works');
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "teacher_portfolio_block_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"block_id" uuid NOT NULL REFERENCES "teacher_portfolio_section"("id") ON DELETE cascade,
"site_id" uuid NOT NULL REFERENCES "teacher_portfolio_site"("id") ON DELETE cascade,
"asset_id" uuid NOT NULL REFERENCES "teacher_asset"("id") ON DELETE restrict,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE cascade,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE cascade,
"school_id" uuid REFERENCES "school"("id") ON DELETE cascade,
"caption" text,
"sort_order" integer DEFAULT 0 NOT NULL,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_block_asset_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_portfolio_block_asset_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_block_asset_caption_ck" CHECK ("caption" is null or length("caption") <= 500),
CONSTRAINT "teacher_portfolio_block_asset_order_ck" CHECK ("sort_order" between 0 and 9999)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "teacher_portfolio_block_asset_uq" ON "teacher_portfolio_block_asset" ("block_id", "asset_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "teacher_portfolio_block_asset_order_idx" ON "teacher_portfolio_block_asset" ("block_id", "sort_order", "id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "teacher_portfolio_block_asset_site_idx" ON "teacher_portfolio_block_asset" ("site_id");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_portfolio_site_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE site_row teacher_portfolio_site%ROWTYPE; section_row teacher_portfolio_section%ROWTYPE; entry_row teacher_portfolio_entry%ROWTYPE;
BEGIN
IF TG_TABLE_NAME = 'teacher_portfolio_site' THEN
IF NEW.cover_asset_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM teacher_asset a WHERE a.id=NEW.cover_asset_id AND a.owner_account_id=NEW.owner_account_id AND a.kind='image' AND a.status='ready' AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id) THEN RAISE EXCEPTION 'portfolio cover scope mismatch' USING ERRCODE='23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_portfolio_section' THEN
SELECT * INTO site_row FROM teacher_portfolio_site WHERE id=NEW.site_id;
IF site_row.id IS NULL OR site_row.owner_account_id<>NEW.owner_account_id OR site_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR site_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio section scope mismatch' USING ERRCODE='23514'; END IF;
IF NEW.collection_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM teacher_work_collection c WHERE c.id=NEW.collection_id AND c.owner_account_id=NEW.owner_account_id AND c.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND c.school_id IS NOT DISTINCT FROM NEW.school_id) THEN RAISE EXCEPTION 'portfolio block collection scope mismatch' USING ERRCODE='23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_portfolio_entry' THEN
SELECT * INTO site_row FROM teacher_portfolio_site WHERE id=NEW.site_id; SELECT * INTO section_row FROM teacher_portfolio_section WHERE id=NEW.section_id;
IF site_row.id IS NULL OR section_row.id IS NULL OR section_row.site_id<>NEW.site_id OR site_row.owner_account_id<>NEW.owner_account_id OR site_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR site_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio entry scope mismatch' USING ERRCODE='23514'; END IF;
IF NOT EXISTS (SELECT 1 FROM teacher_work w WHERE w.id=NEW.work_id AND w.owner_account_id=NEW.owner_account_id AND w.trashed_at IS NULL AND w.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND w.school_id IS NOT DISTINCT FROM NEW.school_id) THEN RAISE EXCEPTION 'portfolio work scope mismatch' USING ERRCODE='23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_portfolio_block_asset' THEN
SELECT * INTO site_row FROM teacher_portfolio_site WHERE id=NEW.site_id; SELECT * INTO section_row FROM teacher_portfolio_section WHERE id=NEW.block_id;
IF site_row.id IS NULL OR section_row.id IS NULL OR section_row.site_id<>NEW.site_id OR site_row.owner_account_id<>NEW.owner_account_id OR site_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR site_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio block asset scope mismatch' USING ERRCODE='23514'; END IF;
IF NOT EXISTS (SELECT 1 FROM teacher_asset a WHERE a.id=NEW.asset_id AND a.owner_account_id=NEW.owner_account_id AND a.status='ready' AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id) THEN RAISE EXCEPTION 'portfolio block asset is not publishable' USING ERRCODE='23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_portfolio_entry_resource' THEN
SELECT * INTO entry_row FROM teacher_portfolio_entry WHERE id=NEW.entry_id;
IF entry_row.id IS NULL OR entry_row.owner_account_id<>NEW.owner_account_id OR entry_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR entry_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio resource scope mismatch' USING ERRCODE='23514'; END IF;
IF NOT EXISTS (SELECT 1 FROM teacher_work_resource r WHERE r.id=NEW.work_resource_id AND r.work_id=entry_row.work_id AND r.owner_account_id=NEW.owner_account_id AND r.kind IN ('asset','external_link')) THEN RAISE EXCEPTION 'portfolio resource is not publishable' USING ERRCODE='23514'; END IF;
END IF; RETURN NEW;
END $$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS teacher_portfolio_block_asset_scope_guard ON "teacher_portfolio_block_asset";
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_block_asset_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_block_asset" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_site_scope_guard();
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_block_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_block_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS "teacher_portfolio_block_asset_owner" ON "teacher_portfolio_block_asset";
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_block_asset_owner" ON "teacher_portfolio_block_asset" USING ("owner_account_id"=app_current_account()) WITH CHECK ("owner_account_id"=app_current_account() AND "created_by"=app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_portfolio_block_asset" TO app_rls;

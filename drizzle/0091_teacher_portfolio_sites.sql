CREATE TYPE "teacher_portfolio_template" AS ENUM ('simple', 'teaching_story', 'highlights');
--> statement-breakpoint
CREATE TYPE "teacher_portfolio_visibility" AS ENUM ('private', 'link', 'public');
--> statement-breakpoint
CREATE TABLE "teacher_portfolio_site" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL, "owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE, "school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"title" text NOT NULL, "intro" text, "template" "teacher_portfolio_template" DEFAULT 'simple' NOT NULL,
"slug" text NOT NULL, "visibility" "teacher_portfolio_visibility" DEFAULT 'private' NOT NULL,
"cover_asset_id" uuid REFERENCES "teacher_asset"("id") ON DELETE SET NULL, "published_at" timestamp with time zone,
"created_by" uuid NOT NULL REFERENCES "account"("id"), "created_at" timestamp with time zone DEFAULT now() NOT NULL, "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_site_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_portfolio_site_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_site_title_ck" CHECK (length(btrim("title")) between 1 and 240),
CONSTRAINT "teacher_portfolio_site_intro_ck" CHECK ("intro" is null or length("intro") <= 6000),
CONSTRAINT "teacher_portfolio_site_slug_ck" CHECK ("slug" ~ '^[a-z0-9]{20}$')
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_site_slug_uq" ON "teacher_portfolio_site" ("slug");
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_site_catalog_idx" ON "teacher_portfolio_site" ("owner_account_id", "updated_at");
--> statement-breakpoint
CREATE TABLE "teacher_portfolio_section" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL, "site_id" uuid NOT NULL REFERENCES "teacher_portfolio_site"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE, "workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE, "school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"title" text NOT NULL, "description" text, "sort_order" integer DEFAULT 0 NOT NULL, "created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL, "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_section_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1), CONSTRAINT "teacher_portfolio_section_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_section_title_ck" CHECK (length(btrim("title")) between 1 and 240), CONSTRAINT "teacher_portfolio_section_description_ck" CHECK ("description" is null or length("description") <= 4000),
CONSTRAINT "teacher_portfolio_section_order_ck" CHECK ("sort_order" between 0 and 9999)
);
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_section_order_idx" ON "teacher_portfolio_section" ("site_id", "sort_order", "id");
--> statement-breakpoint
CREATE TABLE "teacher_portfolio_entry" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL, "site_id" uuid NOT NULL REFERENCES "teacher_portfolio_site"("id") ON DELETE CASCADE,
"section_id" uuid NOT NULL REFERENCES "teacher_portfolio_section"("id") ON DELETE CASCADE, "work_id" uuid NOT NULL REFERENCES "teacher_work"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE, "workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE, "school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"note" text, "visible_fields" text[] DEFAULT ARRAY['summary','work_type','dates','tags','outcome']::text[] NOT NULL, "sort_order" integer DEFAULT 0 NOT NULL,
"created_by" uuid NOT NULL REFERENCES "account"("id"), "created_at" timestamp with time zone DEFAULT now() NOT NULL, "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_entry_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1), CONSTRAINT "teacher_portfolio_entry_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_entry_note_ck" CHECK ("note" is null or length("note") <= 4000),
CONSTRAINT "teacher_portfolio_entry_fields_ck" CHECK ("visible_fields" <@ ARRAY['summary','description','work_type','roles','dates','method','outcome','reflection','tags','facts']::text[]),
CONSTRAINT "teacher_portfolio_entry_order_ck" CHECK ("sort_order" between 0 and 9999)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_entry_work_uq" ON "teacher_portfolio_entry" ("site_id", "work_id");
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_entry_order_idx" ON "teacher_portfolio_entry" ("section_id", "sort_order", "id");
--> statement-breakpoint
CREATE TABLE "teacher_portfolio_entry_resource" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL, "entry_id" uuid NOT NULL REFERENCES "teacher_portfolio_entry"("id") ON DELETE CASCADE,
"work_resource_id" uuid NOT NULL REFERENCES "teacher_work_resource"("id") ON DELETE CASCADE, "owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE, "school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE, "sort_order" integer DEFAULT 0 NOT NULL,
"created_by" uuid NOT NULL REFERENCES "account"("id"), "created_at" timestamp with time zone DEFAULT now() NOT NULL, "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_entry_resource_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1), CONSTRAINT "teacher_portfolio_entry_resource_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_entry_resource_order_ck" CHECK ("sort_order" between 0 and 9999)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_entry_resource_uq" ON "teacher_portfolio_entry_resource" ("entry_id", "work_resource_id");
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_entry_resource_order_idx" ON "teacher_portfolio_entry_resource" ("entry_id", "sort_order", "id");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_portfolio_site_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE site_row teacher_portfolio_site%ROWTYPE; section_row teacher_portfolio_section%ROWTYPE; entry_row teacher_portfolio_entry%ROWTYPE;
BEGIN
IF TG_TABLE_NAME = 'teacher_portfolio_site' THEN
IF NEW.cover_asset_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM teacher_asset a WHERE a.id=NEW.cover_asset_id AND a.owner_account_id=NEW.owner_account_id AND a.kind='image' AND a.status='ready' AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id) THEN RAISE EXCEPTION 'portfolio cover scope mismatch' USING ERRCODE='23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_portfolio_section' THEN
SELECT * INTO site_row FROM teacher_portfolio_site WHERE id=NEW.site_id;
IF site_row.id IS NULL OR site_row.owner_account_id<>NEW.owner_account_id OR site_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR site_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio section scope mismatch' USING ERRCODE='23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_portfolio_entry' THEN
SELECT * INTO site_row FROM teacher_portfolio_site WHERE id=NEW.site_id; SELECT * INTO section_row FROM teacher_portfolio_section WHERE id=NEW.section_id;
IF site_row.id IS NULL OR section_row.id IS NULL OR section_row.site_id<>NEW.site_id OR site_row.owner_account_id<>NEW.owner_account_id OR site_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR site_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio entry scope mismatch' USING ERRCODE='23514'; END IF;
IF NOT EXISTS (SELECT 1 FROM teacher_work w WHERE w.id=NEW.work_id AND w.owner_account_id=NEW.owner_account_id AND w.trashed_at IS NULL AND w.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND w.school_id IS NOT DISTINCT FROM NEW.school_id) THEN RAISE EXCEPTION 'portfolio work scope mismatch' USING ERRCODE='23514'; END IF;
ELSE
SELECT * INTO entry_row FROM teacher_portfolio_entry WHERE id=NEW.entry_id;
IF entry_row.id IS NULL OR entry_row.owner_account_id<>NEW.owner_account_id OR entry_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR entry_row.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'portfolio resource scope mismatch' USING ERRCODE='23514'; END IF;
IF NOT EXISTS (SELECT 1 FROM teacher_work_resource r WHERE r.id=NEW.work_resource_id AND r.work_id=entry_row.work_id AND r.owner_account_id=NEW.owner_account_id AND r.kind IN ('asset','external_link')) THEN RAISE EXCEPTION 'portfolio resource is not publishable' USING ERRCODE='23514'; END IF;
END IF; RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_site_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_site" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_site_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_section_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_section" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_site_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_entry_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_entry" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_site_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_entry_resource_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_entry_resource" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_site_scope_guard();
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_site" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_site" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_site_owner" ON "teacher_portfolio_site" USING ("owner_account_id"=app_current_account()) WITH CHECK ("owner_account_id"=app_current_account() AND "created_by"=app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_section" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_section_owner" ON "teacher_portfolio_section" USING ("owner_account_id"=app_current_account()) WITH CHECK ("owner_account_id"=app_current_account() AND "created_by"=app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_entry" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_entry" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_entry_owner" ON "teacher_portfolio_entry" USING ("owner_account_id"=app_current_account()) WITH CHECK ("owner_account_id"=app_current_account() AND "created_by"=app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_entry_resource" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_entry_resource" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_entry_resource_owner" ON "teacher_portfolio_entry_resource" USING ("owner_account_id"=app_current_account()) WITH CHECK ("owner_account_id"=app_current_account() AND "created_by"=app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_portfolio_site", "teacher_portfolio_section", "teacher_portfolio_entry", "teacher_portfolio_entry_resource" TO app_rls;

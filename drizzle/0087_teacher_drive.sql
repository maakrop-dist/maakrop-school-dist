CREATE TYPE "teacher_portfolio_folder_kind" AS ENUM ('user', 'system');
--> statement-breakpoint
CREATE TYPE "teacher_portfolio_system_kind" AS ENUM ('teaching_root', 'activity_root', 'academic_year', 'academic_term', 'subject', 'classroom', 'teaching_log', 'activity');
--> statement-breakpoint
CREATE TYPE "teacher_portfolio_placement_kind" AS ENUM ('user', 'source');
--> statement-breakpoint
CREATE TYPE "teacher_portfolio_source_kind" AS ENUM ('manual', 'teaching_log', 'activity');
--> statement-breakpoint
CREATE TABLE "teacher_portfolio_folder" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"parent_id" uuid,
"folder_kind" "teacher_portfolio_folder_kind" NOT NULL,
"system_kind" "teacher_portfolio_system_kind",
"system_key" text,
"academic_term_id" uuid REFERENCES "academic_term"("id") ON DELETE CASCADE,
"subject_id" uuid REFERENCES "subject"("id") ON DELETE CASCADE,
"classroom_id" uuid REFERENCES "classroom"("id") ON DELETE CASCADE,
"teaching_log_id" uuid REFERENCES "teaching_log"("id") ON DELETE CASCADE,
"activity_event_id" uuid REFERENCES "activity_event"("id") ON DELETE CASCADE,
"name" text NOT NULL,
"description" text,
"is_starred" boolean DEFAULT false NOT NULL,
"trashed_at" timestamp with time zone,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_folder_parent_fk" FOREIGN KEY ("parent_id") REFERENCES "teacher_portfolio_folder"("id") ON DELETE CASCADE,
CONSTRAINT "teacher_portfolio_folder_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_portfolio_folder_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_folder_name_ck" CHECK (length(btrim("name")) between 1 and 160),
CONSTRAINT "teacher_portfolio_folder_description_ck" CHECK ("description" is null or length("description") <= 1000),
CONSTRAINT "teacher_portfolio_folder_kind_ck" CHECK (("folder_kind" = 'user' and "system_kind" is null and "system_key" is null) or ("folder_kind" = 'system' and "system_kind" is not null and "system_key" is not null)),
CONSTRAINT "teacher_portfolio_folder_system_state_ck" CHECK ("folder_kind" = 'user' or ("is_starred" = false and "trashed_at" is null))
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_folder_workspace_system_uq" ON "teacher_portfolio_folder" ("owner_account_id", "workspace_id", "system_key") WHERE "system_key" is not null and "workspace_id" is not null;
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_folder_school_system_uq" ON "teacher_portfolio_folder" ("owner_account_id", "school_id", "system_key") WHERE "system_key" is not null and "school_id" is not null;
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_folder_workspace_root_uq" ON "teacher_portfolio_folder" ("owner_account_id", "workspace_id") WHERE "folder_kind" = 'user' and "parent_id" is null and "name" = '__root__' and "workspace_id" is not null;
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_folder_school_root_uq" ON "teacher_portfolio_folder" ("owner_account_id", "school_id") WHERE "folder_kind" = 'user' and "parent_id" is null and "name" = '__root__' and "school_id" is not null;
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_folder_browse_idx" ON "teacher_portfolio_folder" ("owner_account_id", "parent_id", "trashed_at", "name");
--> statement-breakpoint
CREATE TABLE "teacher_portfolio_file" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"folder_id" uuid NOT NULL REFERENCES "teacher_portfolio_folder"("id") ON DELETE CASCADE,
"asset_id" uuid NOT NULL REFERENCES "teacher_asset"("id") ON DELETE RESTRICT,
"placement_kind" "teacher_portfolio_placement_kind" NOT NULL,
"source_kind" "teacher_portfolio_source_kind" NOT NULL,
"source_id" uuid,
"source_reference_id" uuid,
"display_name" text NOT NULL,
"description" text,
"caption" text,
"is_starred" boolean DEFAULT false NOT NULL,
"trashed_at" timestamp with time zone,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_portfolio_file_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_portfolio_file_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_portfolio_file_name_ck" CHECK (length(btrim("display_name")) between 1 and 255),
CONSTRAINT "teacher_portfolio_file_description_ck" CHECK ("description" is null or length("description") <= 2000),
CONSTRAINT "teacher_portfolio_file_caption_ck" CHECK ("caption" is null or length("caption") <= 500),
CONSTRAINT "teacher_portfolio_file_source_ck" CHECK (("placement_kind" = 'user' and "source_kind" = 'manual' and "source_id" is null and "source_reference_id" is null) or ("placement_kind" = 'source' and "source_kind" in ('teaching_log', 'activity') and "source_id" is not null and "source_reference_id" is not null)),
CONSTRAINT "teacher_portfolio_file_source_state_ck" CHECK ("placement_kind" = 'user' or ("is_starred" = false and "trashed_at" is null))
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_portfolio_file_source_reference_uq" ON "teacher_portfolio_file" ("source_kind", "source_reference_id") WHERE "placement_kind" = 'source' and "source_reference_id" is not null;
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_file_browse_idx" ON "teacher_portfolio_file" ("owner_account_id", "folder_id", "trashed_at", "display_name");
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_file_asset_idx" ON "teacher_portfolio_file" ("asset_id");
--> statement-breakpoint
CREATE INDEX "teacher_portfolio_file_recent_idx" ON "teacher_portfolio_file" ("owner_account_id", "created_at");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_portfolio_scope_guard() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE parent_row teacher_portfolio_folder%ROWTYPE;
DECLARE folder_row teacher_portfolio_folder%ROWTYPE;
BEGIN
IF TG_TABLE_NAME = 'teacher_portfolio_folder' THEN
IF NEW.parent_id IS NOT NULL THEN
SELECT * INTO parent_row FROM teacher_portfolio_folder WHERE id = NEW.parent_id;
IF parent_row.id IS NULL OR parent_row.owner_account_id <> NEW.owner_account_id
OR parent_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR parent_row.school_id IS DISTINCT FROM NEW.school_id THEN
RAISE EXCEPTION 'portfolio parent owner/scope mismatch' USING ERRCODE = '23514';
END IF;
IF EXISTS (
WITH RECURSIVE ancestors AS (
SELECT id, parent_id FROM teacher_portfolio_folder WHERE id = NEW.parent_id
UNION ALL SELECT f.id, f.parent_id FROM teacher_portfolio_folder f JOIN ancestors a ON f.id = a.parent_id
) SELECT 1 FROM ancestors WHERE id = NEW.id
) THEN RAISE EXCEPTION 'portfolio folder cycle' USING ERRCODE = '23514'; END IF;
END IF;
ELSE
SELECT * INTO folder_row FROM teacher_portfolio_folder WHERE id = NEW.folder_id;
IF folder_row.id IS NULL OR folder_row.owner_account_id <> NEW.owner_account_id
OR folder_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR folder_row.school_id IS DISTINCT FROM NEW.school_id THEN
RAISE EXCEPTION 'portfolio file folder owner/scope mismatch' USING ERRCODE = '23514';
END IF;
IF NOT EXISTS (
SELECT 1 FROM teacher_asset a WHERE a.id = NEW.asset_id AND a.owner_account_id = NEW.owner_account_id
AND a.status = 'ready' AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'portfolio asset owner/scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.placement_kind = 'user' AND folder_row.folder_kind <> 'user' THEN
RAISE EXCEPTION 'user placement requires user folder' USING ERRCODE = '23514';
ELSIF NEW.placement_kind = 'source' AND folder_row.folder_kind <> 'system' THEN
RAISE EXCEPTION 'source placement requires system folder' USING ERRCODE = '23514';
END IF;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_folder_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_folder" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_file_scope_guard BEFORE INSERT OR UPDATE ON "teacher_portfolio_file" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_scope_guard();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_portfolio_system_immutable() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE system_write boolean := COALESCE(current_setting('app.portfolio_system_write', true), '') = 'on' OR pg_trigger_depth() > 1;
BEGIN
IF NOT system_write AND ((TG_OP = 'INSERT' AND NEW.folder_kind = 'system') OR (TG_OP <> 'INSERT' AND OLD.folder_kind = 'system')) THEN
RAISE EXCEPTION 'system portfolio folders are immutable' USING ERRCODE = '42501';
END IF;
IF TG_OP = 'DELETE' THEN
RETURN OLD;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_folder_immutable BEFORE INSERT OR UPDATE OR DELETE ON "teacher_portfolio_folder" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_system_immutable();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_portfolio_source_immutable() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE system_write boolean := COALESCE(current_setting('app.portfolio_system_write', true), '') = 'on' OR pg_trigger_depth() > 1;
BEGIN
IF NOT system_write AND ((TG_OP = 'INSERT' AND NEW.placement_kind = 'source') OR (TG_OP <> 'INSERT' AND OLD.placement_kind = 'source')) THEN
RAISE EXCEPTION 'source portfolio placements are immutable' USING ERRCODE = '42501';
END IF;
IF TG_OP = 'DELETE' THEN
RETURN OLD;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_portfolio_file_immutable BEFORE INSERT OR UPDATE OR DELETE ON "teacher_portfolio_file" FOR EACH ROW EXECUTE FUNCTION teacher_portfolio_source_immutable();
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_folder" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_folder_owner" ON "teacher_portfolio_folder" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_file" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_portfolio_file" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_portfolio_file_owner" ON "teacher_portfolio_file" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_portfolio_folder" TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_portfolio_file" TO app_rls;

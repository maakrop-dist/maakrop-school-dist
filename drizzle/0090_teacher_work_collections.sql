CREATE TABLE "teacher_work_collection" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"title" text NOT NULL,
"description" text,
"cover_asset_id" uuid REFERENCES "teacher_asset"("id") ON DELETE SET NULL,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_collection_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_collection_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_collection_title_ck" CHECK (length(btrim("title")) between 1 and 240),
CONSTRAINT "teacher_work_collection_description_ck" CHECK ("description" is null or length("description") <= 4000)
);
--> statement-breakpoint
CREATE INDEX "teacher_work_collection_catalog_idx" ON "teacher_work_collection" ("owner_account_id", "updated_at");
--> statement-breakpoint
CREATE INDEX "teacher_work_collection_cover_idx" ON "teacher_work_collection" ("cover_asset_id");
--> statement-breakpoint
CREATE TABLE "teacher_work_collection_item" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"collection_id" uuid NOT NULL REFERENCES "teacher_work_collection"("id") ON DELETE CASCADE,
"work_id" uuid NOT NULL REFERENCES "teacher_work"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"sort_order" integer DEFAULT 0 NOT NULL,
"note_override" text,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_collection_item_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_collection_item_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_collection_item_order_ck" CHECK ("sort_order" between 0 and 9999),
CONSTRAINT "teacher_work_collection_item_note_ck" CHECK ("note_override" is null or length("note_override") <= 2000)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_collection_item_uq" ON "teacher_work_collection_item" ("collection_id", "work_id");
--> statement-breakpoint
CREATE INDEX "teacher_work_collection_item_order_idx" ON "teacher_work_collection_item" ("collection_id", "sort_order", "id");
--> statement-breakpoint
CREATE INDEX "teacher_work_collection_item_work_idx" ON "teacher_work_collection_item" ("work_id");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_collection_scope_guard() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE collection_row teacher_work_collection%ROWTYPE;
BEGIN
IF TG_TABLE_NAME = 'teacher_work_collection' THEN
IF NEW.cover_asset_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM teacher_work_collection_item i
JOIN teacher_work_resource r ON r.work_id = i.work_id AND r.asset_id = NEW.cover_asset_id
JOIN teacher_asset a ON a.id = r.asset_id
WHERE i.collection_id = NEW.id AND a.kind = 'image' AND a.status = 'ready'
AND a.owner_account_id = NEW.owner_account_id
AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id
AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'collection cover must belong to a work in the collection' USING ERRCODE = '23514'; END IF;
ELSE
SELECT * INTO collection_row FROM teacher_work_collection WHERE id = NEW.collection_id;
IF collection_row.id IS NULL OR collection_row.owner_account_id <> NEW.owner_account_id
OR collection_row.workspace_id IS DISTINCT FROM NEW.workspace_id
OR collection_row.school_id IS DISTINCT FROM NEW.school_id THEN
RAISE EXCEPTION 'collection item scope mismatch' USING ERRCODE = '23514';
END IF;
IF NOT EXISTS (
SELECT 1 FROM teacher_work w WHERE w.id = NEW.work_id AND w.trashed_at IS NULL
AND w.owner_account_id = NEW.owner_account_id
AND w.workspace_id IS NOT DISTINCT FROM NEW.workspace_id
AND w.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'collection work scope mismatch' USING ERRCODE = '23514'; END IF;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_collection_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_collection" FOR EACH ROW EXECUTE FUNCTION teacher_work_collection_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_collection_item_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_collection_item" FOR EACH ROW EXECUTE FUNCTION teacher_work_collection_scope_guard();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_collection_cover_cleanup() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
IF TG_TABLE_NAME = 'teacher_work_collection_item' THEN
UPDATE teacher_work_collection c SET cover_asset_id = NULL, updated_at = now()
WHERE c.id = OLD.collection_id AND c.cover_asset_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM teacher_work_collection_item i
JOIN teacher_work_resource r ON r.work_id = i.work_id AND r.asset_id = c.cover_asset_id
WHERE i.collection_id = c.id
);
ELSIF OLD.asset_id IS NOT NULL THEN
UPDATE teacher_work_collection c SET cover_asset_id = NULL, updated_at = now()
WHERE c.cover_asset_id = OLD.asset_id AND NOT EXISTS (
SELECT 1 FROM teacher_work_collection_item i
JOIN teacher_work_resource r ON r.work_id = i.work_id AND r.asset_id = c.cover_asset_id
WHERE i.collection_id = c.id
);
END IF;
RETURN OLD;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_collection_item_cover_cleanup AFTER DELETE ON "teacher_work_collection_item" FOR EACH ROW EXECUTE FUNCTION teacher_work_collection_cover_cleanup();
--> statement-breakpoint
CREATE TRIGGER teacher_work_resource_collection_cover_cleanup AFTER DELETE OR UPDATE OF "asset_id" ON "teacher_work_resource" FOR EACH ROW EXECUTE FUNCTION teacher_work_collection_cover_cleanup();
--> statement-breakpoint
ALTER TABLE "teacher_work_collection" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_collection" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_collection_owner" ON "teacher_work_collection" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_work_collection_item" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_collection_item" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_collection_item_owner" ON "teacher_work_collection_item" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_work_collection", "teacher_work_collection_item" TO app_rls;

CREATE TYPE "teacher_asset_lifecycle" AS ENUM ('library', 'staging', 'referenced');
--> statement-breakpoint
ALTER TABLE "teacher_asset" ADD COLUMN "lifecycle" "teacher_asset_lifecycle" DEFAULT 'library' NOT NULL;
--> statement-breakpoint
ALTER TABLE "teaching_log" DROP CONSTRAINT "teaching_log_content_ck";
--> statement-breakpoint
ALTER TABLE "teaching_log" DROP CONSTRAINT "teaching_log_capture_method_ck";
--> statement-breakpoint
ALTER TABLE "teaching_log" ADD CONSTRAINT "teaching_log_content_ck"
CHECK (length(btrim("note_text")) > 0 OR cardinality("quick_tags") > 0 OR (length(btrim("note_text")) = 0 AND cardinality("quick_tags") = 0));
--> statement-breakpoint
ALTER TABLE "teaching_log" ADD CONSTRAINT "teaching_log_capture_method_ck"
CHECK (
("capture_method" = 'text' AND length(btrim("note_text")) > 0)
OR ("capture_method" = 'quick_tag' AND length(btrim("note_text")) = 0 AND cardinality("quick_tags") > 0)
OR (length(btrim("note_text")) = 0 AND cardinality("quick_tags") = 0)
);
--> statement-breakpoint
CREATE TABLE "teaching_log_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"teaching_log_id" uuid NOT NULL REFERENCES "teaching_log"("id") ON DELETE CASCADE,
"asset_id" uuid NOT NULL REFERENCES "teacher_asset"("id") ON DELETE RESTRICT,
"sort_order" integer DEFAULT 0 NOT NULL,
"caption" text,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teaching_log_asset_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teaching_log_asset_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teaching_log_asset_sort_ck" CHECK ("sort_order" >= 0),
CONSTRAINT "teaching_log_asset_caption_ck" CHECK ("caption" IS NULL OR length("caption") <= 500)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teaching_log_asset_identity_uq" ON "teaching_log_asset" ("teaching_log_id", "asset_id");
--> statement-breakpoint
CREATE INDEX "teaching_log_asset_asset_idx" ON "teaching_log_asset" ("asset_id");
--> statement-breakpoint
CREATE INDEX "teaching_log_asset_owner_idx" ON "teaching_log_asset" ("owner_account_id", "teaching_log_id", "sort_order");
--> statement-breakpoint
CREATE TABLE "activity_event_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"activity_event_id" uuid NOT NULL REFERENCES "activity_event"("id") ON DELETE CASCADE,
"asset_id" uuid NOT NULL REFERENCES "teacher_asset"("id") ON DELETE RESTRICT,
"sort_order" integer DEFAULT 0 NOT NULL,
"caption" text,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "activity_event_asset_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "activity_event_asset_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "activity_event_asset_sort_ck" CHECK ("sort_order" >= 0),
CONSTRAINT "activity_event_asset_caption_ck" CHECK ("caption" IS NULL OR length("caption") <= 500)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "activity_event_asset_identity_uq" ON "activity_event_asset" ("activity_event_id", "asset_id");
--> statement-breakpoint
CREATE INDEX "activity_event_asset_asset_idx" ON "activity_event_asset" ("asset_id");
--> statement-breakpoint
CREATE INDEX "activity_event_asset_owner_idx" ON "activity_event_asset" ("owner_account_id", "activity_event_id", "sort_order");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_asset_reference_scope_guard() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM teacher_asset a
WHERE a.id = NEW.asset_id
AND a.owner_account_id = NEW.owner_account_id
AND a.status = 'ready'
AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id
AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN
RAISE EXCEPTION 'teacher asset owner/scope mismatch' USING ERRCODE = '23514';
END IF;
IF TG_TABLE_NAME = 'teaching_log_asset' THEN
IF NOT EXISTS (
SELECT 1 FROM teaching_log l
JOIN teacher_membership tm ON tm.id = l.teacher_membership_id
WHERE l.id = NEW.teaching_log_id
AND tm.account_id = NEW.owner_account_id
AND l.workspace_id IS NOT DISTINCT FROM NEW.workspace_id
AND l.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN
RAISE EXCEPTION 'teaching log owner/scope mismatch' USING ERRCODE = '23514';
END IF;
ELSIF TG_TABLE_NAME = 'activity_event_asset' THEN
IF NOT EXISTS (
SELECT 1 FROM activity_event e
JOIN teacher_membership tm ON tm.id = e.creator_teacher_membership_id
WHERE e.id = NEW.activity_event_id
AND tm.account_id = NEW.owner_account_id
AND e.workspace_id IS NOT DISTINCT FROM NEW.workspace_id
AND e.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN
RAISE EXCEPTION 'activity owner/scope mismatch' USING ERRCODE = '23514';
END IF;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teaching_log_asset_scope_guard
BEFORE INSERT OR UPDATE ON "teaching_log_asset"
FOR EACH ROW EXECUTE FUNCTION teacher_asset_reference_scope_guard();
--> statement-breakpoint
CREATE TRIGGER activity_event_asset_scope_guard
BEFORE INSERT OR UPDATE ON "activity_event_asset"
FOR EACH ROW EXECUTE FUNCTION teacher_asset_reference_scope_guard();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION enforce_teaching_log_content_or_asset() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
target_id uuid;
BEGIN
target_id := CASE WHEN TG_TABLE_NAME = 'teaching_log' THEN COALESCE(NEW.id, OLD.id) ELSE COALESCE(NEW.teaching_log_id, OLD.teaching_log_id) END;
IF EXISTS (
SELECT 1 FROM teaching_log l
WHERE l.id = target_id
AND length(btrim(l.note_text)) = 0
AND cardinality(l.quick_tags) = 0
AND NOT EXISTS (SELECT 1 FROM teaching_log_asset a WHERE a.teaching_log_id = l.id)
) THEN
RAISE EXCEPTION 'teaching log requires text, quick tag, or attachment' USING ERRCODE = '23514';
END IF;
RETURN COALESCE(NEW, OLD);
END;
$$;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER teaching_log_content_guard
AFTER INSERT OR UPDATE ON "teaching_log"
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION enforce_teaching_log_content_or_asset();
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER teaching_log_asset_content_guard
AFTER INSERT OR UPDATE OR DELETE ON "teaching_log_asset"
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION enforce_teaching_log_content_or_asset();
--> statement-breakpoint
ALTER TABLE "teaching_log_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teaching_log_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teaching_log_asset_owner" ON "teaching_log_asset"
USING ("owner_account_id" = app_current_account())
WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "activity_event_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "activity_event_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "activity_event_asset_owner" ON "activity_event_asset"
USING ("owner_account_id" = app_current_account())
WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teaching_log_asset" TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "activity_event_asset" TO app_rls;

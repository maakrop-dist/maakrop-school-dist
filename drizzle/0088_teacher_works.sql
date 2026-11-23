CREATE TYPE "teacher_work_type" AS ENUM ('learning_management', 'learner_development', 'activity', 'media_innovation', 'project', 'research_development', 'professional_development', 'award_certificate', 'publication', 'other');
--> statement-breakpoint
CREATE TYPE "teacher_work_role" AS ENUM ('instructor', 'organizer', 'developer', 'speaker', 'participant', 'coordinator', 'other');
--> statement-breakpoint
CREATE TYPE "teacher_work_resource_kind" AS ENUM ('asset', 'teaching_log', 'activity', 'external_link');
--> statement-breakpoint
CREATE TABLE "teacher_work" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"title" text NOT NULL,
"summary" text,
"description" text,
"work_type" "teacher_work_type",
"role" "teacher_work_role",
"occurred_start" date,
"occurred_end" date,
"academic_term_id" uuid REFERENCES "academic_term"("id") ON DELETE SET NULL,
"method" text,
"outcome" text,
"reflection" text,
"tags" text[] DEFAULT '{}'::text[] NOT NULL,
"cover_asset_id" uuid REFERENCES "teacher_asset"("id") ON DELETE SET NULL,
"folder_id" uuid REFERENCES "teacher_portfolio_folder"("id") ON DELETE SET NULL,
"content_version" integer DEFAULT 1 NOT NULL,
"index_fingerprint" uuid DEFAULT uuidv7() NOT NULL,
"search_document" tsvector DEFAULT ''::tsvector NOT NULL,
"is_starred" boolean DEFAULT false NOT NULL,
"trashed_at" timestamp with time zone,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_title_ck" CHECK (length(btrim("title")) between 1 and 240),
CONSTRAINT "teacher_work_summary_ck" CHECK ("summary" is null or length("summary") <= 1000),
CONSTRAINT "teacher_work_description_ck" CHECK ("description" is null or length("description") <= 12000),
CONSTRAINT "teacher_work_method_ck" CHECK ("method" is null or length("method") <= 8000),
CONSTRAINT "teacher_work_outcome_ck" CHECK ("outcome" is null or length("outcome") <= 8000),
CONSTRAINT "teacher_work_reflection_ck" CHECK ("reflection" is null or length("reflection") <= 8000),
CONSTRAINT "teacher_work_dates_ck" CHECK ("occurred_end" is null or "occurred_start" is null or "occurred_end" >= "occurred_start"),
CONSTRAINT "teacher_work_tags_ck" CHECK (cardinality("tags") <= 30)
);
--> statement-breakpoint
CREATE INDEX "teacher_work_catalog_idx" ON "teacher_work" ("owner_account_id", "trashed_at", "updated_at");
--> statement-breakpoint
CREATE INDEX "teacher_work_type_idx" ON "teacher_work" ("owner_account_id", "work_type", "role");
--> statement-breakpoint
CREATE INDEX "teacher_work_term_idx" ON "teacher_work" ("owner_account_id", "academic_term_id", "occurred_start");
--> statement-breakpoint
CREATE INDEX "teacher_work_tags_idx" ON "teacher_work" USING gin ("tags");
--> statement-breakpoint
CREATE INDEX "teacher_work_search_idx" ON "teacher_work" USING gin ("search_document");
--> statement-breakpoint
CREATE TABLE "teacher_work_resource" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"work_id" uuid NOT NULL REFERENCES "teacher_work"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"kind" "teacher_work_resource_kind" NOT NULL,
"asset_id" uuid REFERENCES "teacher_asset"("id") ON DELETE RESTRICT,
"teaching_log_id" uuid REFERENCES "teaching_log"("id") ON DELETE CASCADE,
"activity_event_id" uuid REFERENCES "activity_event"("id") ON DELETE CASCADE,
"external_url" text,
"label" text,
"description" text,
"sort_order" integer DEFAULT 0 NOT NULL,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_resource_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_resource_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_resource_shape_ck" CHECK (
("kind" = 'asset' and num_nonnulls("asset_id", "teaching_log_id", "activity_event_id", "external_url") = 1 and "asset_id" is not null)
or ("kind" = 'teaching_log' and num_nonnulls("asset_id", "teaching_log_id", "activity_event_id", "external_url") = 1 and "teaching_log_id" is not null)
or ("kind" = 'activity' and num_nonnulls("asset_id", "teaching_log_id", "activity_event_id", "external_url") = 1 and "activity_event_id" is not null)
or ("kind" = 'external_link' and num_nonnulls("asset_id", "teaching_log_id", "activity_event_id", "external_url") = 1 and "external_url" is not null)
),
CONSTRAINT "teacher_work_resource_label_ck" CHECK ("label" is null or length("label") <= 255),
CONSTRAINT "teacher_work_resource_description_ck" CHECK ("description" is null or length("description") <= 2000),
CONSTRAINT "teacher_work_resource_url_ck" CHECK ("external_url" is null or length("external_url") <= 2048),
CONSTRAINT "teacher_work_resource_order_ck" CHECK ("sort_order" between 0 and 9999)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_resource_asset_uq" ON "teacher_work_resource" ("work_id", "asset_id") WHERE "kind" = 'asset';
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_resource_teaching_log_uq" ON "teacher_work_resource" ("work_id", "teaching_log_id") WHERE "kind" = 'teaching_log';
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_resource_activity_uq" ON "teacher_work_resource" ("work_id", "activity_event_id") WHERE "kind" = 'activity';
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_resource_external_uq" ON "teacher_work_resource" ("work_id", "external_url") WHERE "kind" = 'external_link';
--> statement-breakpoint
CREATE INDEX "teacher_work_resource_order_idx" ON "teacher_work_resource" ("work_id", "sort_order", "id");
--> statement-breakpoint
CREATE INDEX "teacher_work_resource_asset_idx" ON "teacher_work_resource" ("asset_id");
--> statement-breakpoint
CREATE TABLE "teacher_work_subject" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"work_id" uuid NOT NULL REFERENCES "teacher_work"("id") ON DELETE CASCADE,
"subject_id" uuid NOT NULL REFERENCES "subject"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_subject_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_subject_owner_ck" CHECK ("owner_account_id" = "created_by")
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_subject_uq" ON "teacher_work_subject" ("work_id", "subject_id");
--> statement-breakpoint
CREATE INDEX "teacher_work_subject_filter_idx" ON "teacher_work_subject" ("owner_account_id", "subject_id", "work_id");
--> statement-breakpoint
CREATE TABLE "teacher_work_classroom" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"work_id" uuid NOT NULL REFERENCES "teacher_work"("id") ON DELETE CASCADE,
"classroom_id" uuid NOT NULL REFERENCES "classroom"("id") ON DELETE CASCADE,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_classroom_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_classroom_owner_ck" CHECK ("owner_account_id" = "created_by")
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_classroom_uq" ON "teacher_work_classroom" ("work_id", "classroom_id");
--> statement-breakpoint
CREATE INDEX "teacher_work_classroom_filter_idx" ON "teacher_work_classroom" ("owner_account_id", "classroom_id", "work_id");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_scope_guard() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE work_row teacher_work%ROWTYPE;
BEGIN
IF TG_TABLE_NAME = 'teacher_work' THEN
IF NEW.academic_term_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM academic_term t WHERE t.id = NEW.academic_term_id
AND t.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND t.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work term scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.folder_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM teacher_portfolio_folder f WHERE f.id = NEW.folder_id AND f.owner_account_id = NEW.owner_account_id
AND f.folder_kind = 'user' AND f.trashed_at IS NULL
AND f.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND f.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work folder scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.cover_asset_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM teacher_asset a WHERE a.id = NEW.cover_asset_id AND a.owner_account_id = NEW.owner_account_id AND a.status = 'ready'
AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work cover scope mismatch' USING ERRCODE = '23514'; END IF;
ELSE
SELECT * INTO work_row FROM teacher_work WHERE id = NEW.work_id;
IF work_row.id IS NULL OR work_row.owner_account_id <> NEW.owner_account_id
OR work_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR work_row.school_id IS DISTINCT FROM NEW.school_id THEN
RAISE EXCEPTION 'teacher work child scope mismatch' USING ERRCODE = '23514';
END IF;
IF TG_TABLE_NAME = 'teacher_work_resource' THEN
IF NEW.kind = 'asset' AND NOT EXISTS (
SELECT 1 FROM teacher_asset a WHERE a.id = NEW.asset_id AND a.owner_account_id = NEW.owner_account_id AND a.status = 'ready'
AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work asset scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.kind = 'teaching_log' AND NOT EXISTS (
SELECT 1 FROM teaching_log l WHERE l.id = NEW.teaching_log_id AND l.created_by = NEW.owner_account_id
AND l.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND l.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work teaching log scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.kind = 'activity' AND NOT EXISTS (
SELECT 1 FROM activity_event e JOIN teacher_membership m ON m.id = e.creator_teacher_membership_id
WHERE e.id = NEW.activity_event_id AND m.account_id = NEW.owner_account_id
AND e.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND e.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work activity scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.kind = 'external_link' AND NEW.external_url !~ '^https?://' THEN
RAISE EXCEPTION 'teacher work external URL must be http(s)' USING ERRCODE = '23514';
END IF;
ELSIF TG_TABLE_NAME = 'teacher_work_subject' AND NOT EXISTS (
SELECT 1 FROM subject s WHERE s.id = NEW.subject_id
AND s.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND s.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work subject scope mismatch' USING ERRCODE = '23514';
ELSIF TG_TABLE_NAME = 'teacher_work_classroom' AND NOT EXISTS (
SELECT 1 FROM classroom c WHERE c.id = NEW.classroom_id
AND c.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND c.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work classroom scope mismatch' USING ERRCODE = '23514';
END IF;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_resource_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_resource" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_subject_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_subject" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_classroom_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_classroom" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_bump_version() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE target_work_id uuid := CASE WHEN TG_OP = 'DELETE' THEN OLD.work_id ELSE NEW.work_id END;
BEGIN
IF pg_trigger_depth() > 1 THEN
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END IF;
UPDATE teacher_work SET content_version = content_version + 1, index_fingerprint = uuidv7(), updated_at = now() WHERE id = target_work_id;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_resource_bump AFTER INSERT OR UPDATE OR DELETE ON "teacher_work_resource" FOR EACH ROW EXECUTE FUNCTION teacher_work_bump_version();
--> statement-breakpoint
CREATE TRIGGER teacher_work_subject_bump AFTER INSERT OR UPDATE OR DELETE ON "teacher_work_subject" FOR EACH ROW EXECUTE FUNCTION teacher_work_bump_version();
--> statement-breakpoint
CREATE TRIGGER teacher_work_classroom_bump AFTER INSERT OR UPDATE OR DELETE ON "teacher_work_classroom" FOR EACH ROW EXECUTE FUNCTION teacher_work_bump_version();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_content_version() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
IF ROW(NEW.title, NEW.summary, NEW.description, NEW.work_type, NEW.role, NEW.occurred_start, NEW.occurred_end, NEW.academic_term_id, NEW.method, NEW.outcome, NEW.reflection, NEW.tags, NEW.cover_asset_id, NEW.folder_id)
IS DISTINCT FROM ROW(OLD.title, OLD.summary, OLD.description, OLD.work_type, OLD.role, OLD.occurred_start, OLD.occurred_end, OLD.academic_term_id, OLD.method, OLD.outcome, OLD.reflection, OLD.tags, OLD.cover_asset_id, OLD.folder_id) THEN
NEW.content_version := OLD.content_version + 1;
NEW.index_fingerprint := uuidv7();
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_content_version BEFORE UPDATE ON "teacher_work" FOR EACH ROW EXECUTE FUNCTION teacher_work_content_version();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_search_document() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
NEW.search_document := to_tsvector('simple',
coalesce(NEW.title, '') || ' ' || coalesce(NEW.summary, '') || ' ' || coalesce(NEW.description, '') || ' ' ||
coalesce(NEW.method, '') || ' ' || coalesce(NEW.outcome, '') || ' ' || coalesce(NEW.reflection, '') || ' ' ||
coalesce(array_to_string(NEW.tags, ' '), '')
);
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_search_document BEFORE INSERT OR UPDATE OF "title", "summary", "description", "method", "outcome", "reflection", "tags" ON "teacher_work" FOR EACH ROW EXECUTE FUNCTION teacher_work_search_document();
--> statement-breakpoint
ALTER TABLE "teacher_work" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_owner" ON "teacher_work" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_work_resource" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_resource" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_resource_owner" ON "teacher_work_resource" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_work_subject" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_subject" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_subject_owner" ON "teacher_work_subject" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_work_classroom" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_classroom" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_classroom_owner" ON "teacher_work_classroom" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_work", "teacher_work_resource", "teacher_work_subject", "teacher_work_classroom" TO app_rls;

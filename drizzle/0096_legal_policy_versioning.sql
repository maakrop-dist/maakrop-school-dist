DO $$ BEGIN
CREATE TYPE "legal_document_type" AS ENUM ('terms', 'privacy', 'cookies');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "legal_document_status" AS ENUM ('draft', 'published');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "legal_change_kind" AS ENUM ('editorial', 'material');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "legal_required_action" AS ENUM ('none', 'acknowledge', 'accept');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "legal_account_action" AS ENUM ('accepted', 'acknowledged', 'declined');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
DO $$ BEGIN
CREATE TYPE "legal_action_source" AS ENUM ('signup', 'in_app_review', 'settings');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "legal_document_version" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"document_type" "legal_document_type" NOT NULL,
"revision_no" integer NOT NULL,
"version_label" text NOT NULL,
"status" "legal_document_status" DEFAULT 'draft' NOT NULL,
"change_kind" "legal_change_kind" DEFAULT 'editorial' NOT NULL,
"required_action" "legal_required_action" DEFAULT 'none' NOT NULL,
"change_summary" text,
"effective_at" timestamp with time zone,
"published_at" timestamp with time zone,
"supersedes_version_id" uuid,
"created_by_account_id" uuid,
"published_by_account_id" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "legal_document_version_created_by_fk" FOREIGN KEY ("created_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "legal_document_version_published_by_fk" FOREIGN KEY ("published_by_account_id") REFERENCES "account"("id"),
CONSTRAINT "legal_document_version_supersedes_fk" FOREIGN KEY ("supersedes_version_id") REFERENCES "legal_document_version"("id"),
CONSTRAINT "legal_document_version_publish_shape_ck" CHECK (
("status" = 'draft' AND "published_at" IS NULL)
OR ("status" = 'published' AND "published_at" IS NOT NULL AND "effective_at" IS NOT NULL)
),
CONSTRAINT "legal_document_version_accept_terms_only_ck" CHECK (
"required_action" <> 'accept' OR "document_type" = 'terms'
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "legal_document_version_type_revision_uq"
ON "legal_document_version" ("document_type", "revision_no");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "legal_document_version_type_label_uq"
ON "legal_document_version" ("document_type", "version_label");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "legal_document_version_type_status_idx"
ON "legal_document_version" ("document_type", "status");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "legal_document_version_published_idx"
ON "legal_document_version" ("published_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "legal_document_content" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"version_id" uuid NOT NULL,
"locale" text NOT NULL,
"title" text NOT NULL,
"body_markdown" text NOT NULL,
"content_sha256" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "legal_document_content_version_fk" FOREIGN KEY ("version_id")
REFERENCES "legal_document_version"("id") ON DELETE CASCADE,
CONSTRAINT "legal_document_content_locale_ck" CHECK ("locale" IN ('th', 'en')),
CONSTRAINT "legal_document_content_hash_ck" CHECK (length("content_sha256") = 64)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "legal_document_content_version_locale_uq"
ON "legal_document_content" ("version_id", "locale");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "legal_document_content_version_idx"
ON "legal_document_content" ("version_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "legal_document_current" (
"document_type" "legal_document_type" PRIMARY KEY NOT NULL,
"current_version_id" uuid NOT NULL,
"required_version_id" uuid,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "legal_document_current_current_fk" FOREIGN KEY ("current_version_id") REFERENCES "legal_document_version"("id"),
CONSTRAINT "legal_document_current_required_fk" FOREIGN KEY ("required_version_id") REFERENCES "legal_document_version"("id")
);
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "legal_manifest_state" (
"id" integer PRIMARY KEY DEFAULT 1 NOT NULL,
"generation" integer DEFAULT 0 NOT NULL,
"action_generation" integer DEFAULT 0 NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "legal_manifest_state_singleton_ck" CHECK ("id" = 1)
);
--> statement-breakpoint
INSERT INTO "legal_manifest_state" ("id", "generation", "action_generation")
VALUES (1, 0, 0)
ON CONFLICT ("id") DO NOTHING;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "legal_account_state" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"document_type" "legal_document_type" NOT NULL,
"version_id" uuid NOT NULL,
"action" "legal_account_action" NOT NULL,
"acted_at" timestamp with time zone DEFAULT now() NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "legal_account_state_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "legal_account_state_version_fk" FOREIGN KEY ("version_id") REFERENCES "legal_document_version"("id")
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "legal_account_state_account_type_uq"
ON "legal_account_state" ("account_id", "document_type");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "legal_account_state_version_idx"
ON "legal_account_state" ("version_id");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "legal_account_action_history" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"document_version_id" uuid NOT NULL,
"action" "legal_account_action" NOT NULL,
"source" "legal_action_source" NOT NULL,
"locale" text DEFAULT 'th' NOT NULL,
"occurred_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "legal_account_action_history_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "legal_account_action_history_version_fk" FOREIGN KEY ("document_version_id") REFERENCES "legal_document_version"("id"),
CONSTRAINT "legal_account_action_history_locale_ck" CHECK ("locale" IN ('th', 'en'))
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "legal_account_action_history_account_version_action_uq"
ON "legal_account_action_history" ("account_id", "document_version_id", "action");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "legal_account_action_history_account_idx"
ON "legal_account_action_history" ("account_id", "occurred_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "legal_account_action_history_version_idx"
ON "legal_account_action_history" ("document_version_id");
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_published_legal_version()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
IF TG_OP = 'DELETE' THEN
IF OLD.status = 'published' THEN
RAISE EXCEPTION 'published legal versions are immutable';
END IF;
RETURN OLD;
END IF;
IF OLD.status = 'published' THEN
IF NEW.document_type IS DISTINCT FROM OLD.document_type
OR NEW.revision_no IS DISTINCT FROM OLD.revision_no
OR NEW.version_label IS DISTINCT FROM OLD.version_label
OR NEW.status IS DISTINCT FROM OLD.status
OR NEW.change_kind IS DISTINCT FROM OLD.change_kind
OR NEW.required_action IS DISTINCT FROM OLD.required_action
OR NEW.change_summary IS DISTINCT FROM OLD.change_summary
OR NEW.effective_at IS DISTINCT FROM OLD.effective_at
OR NEW.published_at IS DISTINCT FROM OLD.published_at
OR NEW.supersedes_version_id IS DISTINCT FROM OLD.supersedes_version_id
OR NEW.created_by_account_id IS DISTINCT FROM OLD.created_by_account_id
OR NEW.published_by_account_id IS DISTINCT FROM OLD.published_by_account_id
THEN
RAISE EXCEPTION 'published legal versions are immutable';
END IF;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS legal_document_version_immutable_guard ON "legal_document_version";
--> statement-breakpoint
CREATE TRIGGER legal_document_version_immutable_guard
BEFORE UPDATE OR DELETE ON "legal_document_version"
FOR EACH ROW EXECUTE FUNCTION app_guard_published_legal_version();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_published_legal_content()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
target_version_id uuid;
is_published boolean;
BEGIN
IF TG_OP = 'DELETE' THEN
target_version_id := OLD.version_id;
ELSE
target_version_id := NEW.version_id;
END IF;
SELECT (status = 'published') INTO is_published
FROM legal_document_version
WHERE id = target_version_id;
IF COALESCE(is_published, false) THEN
RAISE EXCEPTION 'published legal content is immutable';
END IF;
IF TG_OP = 'DELETE' THEN
RETURN OLD;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS legal_document_content_immutable_guard ON "legal_document_content";
--> statement-breakpoint
CREATE TRIGGER legal_document_content_immutable_guard
BEFORE INSERT OR UPDATE OR DELETE ON "legal_document_content"
FOR EACH ROW EXECUTE FUNCTION app_guard_published_legal_content();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_legal_history_append_only()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION 'legal account action history is append-only';
END;
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS legal_account_action_history_append_only_guard ON "legal_account_action_history";
--> statement-breakpoint
CREATE TRIGGER legal_account_action_history_append_only_guard
BEFORE UPDATE OR DELETE ON "legal_account_action_history"
FOR EACH ROW EXECUTE FUNCTION app_guard_legal_history_append_only();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_validate_legal_document_current()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
current_type legal_document_type;
current_status legal_document_status;
required_type legal_document_type;
required_status legal_document_status;
pointed_required_action legal_required_action;
BEGIN
SELECT document_type, status
INTO current_type, current_status
FROM legal_document_version
WHERE id = NEW.current_version_id;
IF current_type IS NULL OR current_type <> NEW.document_type OR current_status <> 'published' THEN
RAISE EXCEPTION 'current legal pointer must reference a published version of the same document type';
END IF;
IF NEW.required_version_id IS NOT NULL THEN
SELECT document_type, status, required_action
INTO required_type, required_status, pointed_required_action
FROM legal_document_version
WHERE id = NEW.required_version_id;
IF required_type IS NULL
OR required_type <> NEW.document_type
OR required_status <> 'published'
OR pointed_required_action = 'none'
THEN
RAISE EXCEPTION 'required legal pointer must reference a published action-required version of the same document type';
END IF;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS legal_document_current_integrity_guard ON "legal_document_current";
--> statement-breakpoint
CREATE TRIGGER legal_document_current_integrity_guard
BEFORE INSERT OR UPDATE ON "legal_document_current"
FOR EACH ROW EXECUTE FUNCTION app_validate_legal_document_current();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_validate_legal_account_state()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
version_type legal_document_type;
version_status legal_document_status;
BEGIN
SELECT document_type, status
INTO version_type, version_status
FROM legal_document_version
WHERE id = NEW.version_id;
IF version_type IS NULL OR version_type <> NEW.document_type OR version_status <> 'published' THEN
RAISE EXCEPTION 'legal account state must reference a published version of the same document type';
END IF;
IF NEW.document_type = 'terms' AND NEW.action <> 'accepted' THEN
RAISE EXCEPTION 'terms account state must be accepted';
END IF;
IF NEW.document_type IN ('privacy', 'cookies') AND NEW.action <> 'acknowledged' THEN
RAISE EXCEPTION 'privacy/cookies account state must be acknowledged';
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS legal_account_state_integrity_guard ON "legal_account_state";
--> statement-breakpoint
CREATE TRIGGER legal_account_state_integrity_guard
BEFORE INSERT OR UPDATE ON "legal_account_state"
FOR EACH ROW EXECUTE FUNCTION app_validate_legal_account_state();
--> statement-breakpoint
ALTER TABLE "legal_document_version" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_document_content" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_document_current" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_manifest_state" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_account_state" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_account_action_history" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_document_version" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_document_content" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_document_current" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_manifest_state" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_account_state" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "legal_account_action_history" FORCE ROW LEVEL SECURITY;

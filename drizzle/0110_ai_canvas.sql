CREATE TABLE IF NOT EXISTS "ai_document" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"folder_id" uuid REFERENCES "teacher_portfolio_folder"("id") ON DELETE SET NULL,
"source_conversation_id" uuid REFERENCES "ai_conversation"("id") ON DELETE SET NULL,
"kind" text DEFAULT 'document' NOT NULL,
"title" text NOT NULL,
"content_json" jsonb,
"content_html" text,
"source_text" text,
"version" integer DEFAULT 1 NOT NULL,
"last_edited_by" text DEFAULT 'teacher' NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_document_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "ai_document_kind_ck" CHECK ("kind" IN ('document', 'html')),
CONSTRAINT "ai_document_title_ck" CHECK (char_length(btrim("title")) BETWEEN 1 AND 240),
CONSTRAINT "ai_document_version_ck" CHECK ("version" >= 1),
CONSTRAINT "ai_document_editor_ck" CHECK ("last_edited_by" IN ('teacher', 'ai')),
CONSTRAINT "ai_document_content_shape_ck" CHECK (
("kind" = 'document' AND "content_json" IS NOT NULL AND "content_html" IS NOT NULL AND "source_text" IS NULL)
OR ("kind" = 'html' AND "content_json" IS NULL AND "content_html" IS NULL AND "source_text" IS NOT NULL)
)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_document_account_recent_idx" ON "ai_document" ("account_id", "updated_at");
CREATE INDEX IF NOT EXISTS "ai_document_conversation_idx" ON "ai_document" ("source_conversation_id", "updated_at");
CREATE INDEX IF NOT EXISTS "ai_document_folder_idx" ON "ai_document" ("folder_id", "updated_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_document_revision" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"document_id" uuid NOT NULL REFERENCES "ai_document"("id") ON DELETE CASCADE,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"version" integer NOT NULL,
"title" text NOT NULL,
"content_json" jsonb,
"content_html" text,
"source_text" text,
"edited_by" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_document_revision_version_uq" UNIQUE("document_id", "version"),
CONSTRAINT "ai_document_revision_version_ck" CHECK ("version" >= 1),
CONSTRAINT "ai_document_revision_editor_ck" CHECK ("edited_by" IN ('teacher', 'ai')),
CONSTRAINT "ai_document_revision_content_shape_ck" CHECK (
("content_json" IS NOT NULL AND "content_html" IS NOT NULL AND "source_text" IS NULL)
OR ("content_json" IS NULL AND "content_html" IS NULL AND "source_text" IS NOT NULL)
)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_document_revision_account_idx"
ON "ai_document_revision" ("account_id", "document_id", "version");
--> statement-breakpoint
ALTER TABLE "ai_document" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_document" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_document_self ON ai_document;
CREATE POLICY ai_document_self ON ai_document
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_document" TO app_rls;
--> statement-breakpoint
ALTER TABLE "ai_document_revision" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_document_revision" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_document_revision_self ON ai_document_revision;
CREATE POLICY ai_document_revision_self ON ai_document_revision
USING (
account_id = current_setting('app.current_account_id', true)::uuid
AND EXISTS (
SELECT 1 FROM ai_document parent
WHERE parent.id = ai_document_revision.document_id
AND parent.account_id = ai_document_revision.account_id
)
)
WITH CHECK (
account_id = current_setting('app.current_account_id', true)::uuid
AND EXISTS (
SELECT 1 FROM ai_document parent
WHERE parent.id = ai_document_revision.document_id
AND parent.account_id = ai_document_revision.account_id
)
);
GRANT SELECT, INSERT ON "ai_document_revision" TO app_rls;

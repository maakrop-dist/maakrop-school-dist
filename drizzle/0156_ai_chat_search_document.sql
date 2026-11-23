CREATE EXTENSION IF NOT EXISTS lakebase_vector CASCADE;
--> statement-breakpoint
CREATE EXTENSION IF NOT EXISTS lakebase_text CASCADE;
--> statement-breakpoint
ALTER TABLE "ai_conversation" ADD COLUMN "search_indexed_at" timestamp with time zone;
--> statement-breakpoint
CREATE TABLE "ai_chat_search_document" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL,
"conversation_id" uuid NOT NULL,
"document_type" text NOT NULL,
"context_generation" integer DEFAULT 1 NOT NULL,
"first_message_id" uuid,
"last_message_id" uuid,
"chunk_index" integer DEFAULT 0 NOT NULL,
"chunk_count" integer DEFAULT 1 NOT NULL,
"source_key" text NOT NULL,
"content" text NOT NULL,
"content_hash" text NOT NULL,
"token_estimate" integer NOT NULL,
"document_version" text NOT NULL,
"search_tsv" tsvector GENERATED ALWAYS AS (to_tsvector('simple', "content")) STORED NOT NULL,
"embedding" vector(1536),
"embedding_model" text,
"embedding_version" text,
"embedding_dimensions" integer,
"indexed_at" timestamp with time zone DEFAULT now() NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_chat_search_document_account_fk" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE CASCADE,
CONSTRAINT "ai_chat_search_document_conversation_fk" FOREIGN KEY ("conversation_id") REFERENCES "ai_conversation"("id") ON DELETE CASCADE,
CONSTRAINT "ai_chat_search_document_conversation_account_fk" FOREIGN KEY ("conversation_id", "account_id") REFERENCES "ai_conversation"("id", "account_id") ON DELETE CASCADE,
CONSTRAINT "ai_chat_search_document_first_message_fk" FOREIGN KEY ("first_message_id") REFERENCES "ai_message"("id") ON DELETE CASCADE,
CONSTRAINT "ai_chat_search_document_last_message_fk" FOREIGN KEY ("last_message_id") REFERENCES "ai_message"("id") ON DELETE CASCADE,
CONSTRAINT "ai_chat_search_document_type_ck" CHECK ("document_type" IN ('user_message', 'assistant_message', 'turn_pair', 'conversation_summary', 'semantic_episode')),
CONSTRAINT "ai_chat_search_document_generation_ck" CHECK ("context_generation" >= 1),
CONSTRAINT "ai_chat_search_document_chunk_ck" CHECK ("chunk_index" >= 0 AND "chunk_count" >= 1 AND "chunk_index" < "chunk_count"),
CONSTRAINT "ai_chat_search_document_source_key_ck" CHECK (char_length("source_key") = 64),
CONSTRAINT "ai_chat_search_document_hash_ck" CHECK (char_length("content_hash") = 64),
CONSTRAINT "ai_chat_search_document_token_ck" CHECK ("token_estimate" >= 0),
CONSTRAINT "ai_chat_search_document_embedding_scope_ck" CHECK (
"embedding" IS NULL OR "document_type" IN ('conversation_summary', 'semantic_episode')
),
CONSTRAINT "ai_chat_search_document_embedding_shape_ck" CHECK (
(
"embedding" IS NULL
AND "embedding_model" IS NULL
AND "embedding_version" IS NULL
AND "embedding_dimensions" IS NULL
)
OR (
"embedding" IS NOT NULL
AND "embedding_model" = 'openai/text-embedding-3-small'
AND "embedding_version" = 'openai-text-embedding-3-small-1536-v1'
AND "embedding_dimensions" = 1536
AND vector_dims("embedding") = 1536
)
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "ai_chat_search_document_source_uq"
ON "ai_chat_search_document" ("conversation_id", "source_key");
--> statement-breakpoint
CREATE INDEX "ai_chat_search_document_account_conversation_idx"
ON "ai_chat_search_document" ("account_id", "conversation_id", "context_generation", "document_type");
--> statement-breakpoint
CREATE INDEX "ai_chat_search_document_pending_embedding_idx"
ON "ai_chat_search_document" ("account_id", "indexed_at")
WHERE "embedding" IS NULL AND "document_type" IN ('conversation_summary', 'semantic_episode');
--> statement-breakpoint
CREATE INDEX "ai_chat_search_document_ann_idx"
ON "ai_chat_search_document" USING lakebase_ann ("embedding" vector_cosine_ops);
--> statement-breakpoint
CREATE INDEX "ai_chat_search_document_bm25_idx"
ON "ai_chat_search_document" USING lakebase_bm25 ("search_tsv") WITH (default_limit=50);
--> statement-breakpoint
ALTER TABLE "ai_chat_search_document" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "ai_chat_search_document" FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ai_chat_search_document_self ON ai_chat_search_document;
CREATE POLICY ai_chat_search_document_self ON ai_chat_search_document
USING (account_id = current_setting('app.current_account_id', true)::uuid)
WITH CHECK (account_id = current_setting('app.current_account_id', true)::uuid);
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "ai_chat_search_document" TO app_rls;

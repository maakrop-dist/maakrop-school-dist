ALTER TABLE "plan_feature_entitlement" ALTER COLUMN "limit_value" TYPE bigint;
--> statement-breakpoint
CREATE TYPE "teacher_asset_kind" AS ENUM ('image', 'document', 'video', 'html');
--> statement-breakpoint
CREATE TYPE "teacher_asset_status" AS ENUM ('pending', 'ready', 'blocked', 'deleted');
--> statement-breakpoint
CREATE TYPE "teacher_asset_variant_kind" AS ENUM ('image_thumbnail', 'image_web_display', 'video_poster', 'video_web_preview');
--> statement-breakpoint
CREATE TYPE "teacher_asset_variant_status" AS ENUM ('pending', 'processing', 'ready', 'failed', 'deleted');
--> statement-breakpoint
CREATE TABLE "teacher_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"owner_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"workspace_id" uuid REFERENCES "workspace"("id") ON DELETE CASCADE,
"school_id" uuid REFERENCES "school"("id") ON DELETE CASCADE,
"kind" "teacher_asset_kind" NOT NULL,
"status" "teacher_asset_status" DEFAULT 'pending' NOT NULL,
"storage_key" text NOT NULL,
"original_filename" text NOT NULL,
"content_type" text NOT NULL,
"declared_size_bytes" bigint NOT NULL,
"size_bytes" bigint,
"checksum_sha256" text,
"width" integer,
"height" integer,
"duration_ms" integer,
"upload_expires_at" timestamp with time zone NOT NULL,
"reservation_expires_at" timestamp with time zone NOT NULL,
"ready_at" timestamp with time zone,
"deleted_at" timestamp with time zone,
"created_by" uuid NOT NULL REFERENCES "account"("id"),
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_asset_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_asset_declared_size_ck" CHECK ("declared_size_bytes" > 0),
CONSTRAINT "teacher_asset_size_ck" CHECK ("size_bytes" IS NULL OR "size_bytes" >= 0),
CONSTRAINT "teacher_asset_ready_size_ck" CHECK ("status" <> 'ready' OR ("size_bytes" IS NOT NULL AND "ready_at" IS NOT NULL)),
CONSTRAINT "teacher_asset_creator_ck" CHECK ("owner_account_id" = "created_by")
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_asset_storage_key_uq" ON "teacher_asset" ("storage_key");
--> statement-breakpoint
CREATE INDEX "teacher_asset_owner_status_idx" ON "teacher_asset" ("owner_account_id", "status", "created_at");
--> statement-breakpoint
CREATE INDEX "teacher_asset_reservation_idx" ON "teacher_asset" ("owner_account_id", "reservation_expires_at");
--> statement-breakpoint
CREATE TABLE "teacher_asset_variant" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"asset_id" uuid NOT NULL REFERENCES "teacher_asset"("id") ON DELETE CASCADE,
"kind" "teacher_asset_variant_kind" NOT NULL,
"status" "teacher_asset_variant_status" DEFAULT 'pending' NOT NULL,
"storage_key" text NOT NULL,
"content_type" text NOT NULL,
"size_bytes" bigint,
"width" integer,
"height" integer,
"duration_ms" integer,
"codec" text,
"pipeline_version" integer DEFAULT 1 NOT NULL,
"attempt_count" integer DEFAULT 0 NOT NULL,
"error_code" text,
"ready_at" timestamp with time zone,
"deleted_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_asset_variant_size_ck" CHECK ("size_bytes" IS NULL OR "size_bytes" >= 0),
CONSTRAINT "teacher_asset_variant_attempt_ck" CHECK ("attempt_count" >= 0),
CONSTRAINT "teacher_asset_variant_ready_ck" CHECK ("status" <> 'ready' OR ("size_bytes" IS NOT NULL AND "ready_at" IS NOT NULL))
);
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_asset_variant_identity_uq" ON "teacher_asset_variant" ("asset_id", "kind", "pipeline_version");
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_asset_variant_storage_key_uq" ON "teacher_asset_variant" ("storage_key");
--> statement-breakpoint
CREATE INDEX "teacher_asset_variant_work_idx" ON "teacher_asset_variant" ("status", "kind", "updated_at");
--> statement-breakpoint
ALTER TABLE "teacher_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_asset_owner" ON "teacher_asset"
USING ("owner_account_id" = app_current_account())
WITH CHECK (
"owner_account_id" = app_current_account()
AND "created_by" = app_current_account()
AND (
("workspace_id" IS NOT NULL AND "school_id" IS NULL AND EXISTS (
SELECT 1 FROM "workspace" w
WHERE w."id" = "teacher_asset"."workspace_id"
AND w."owner_account_id" = app_current_account()
))
OR
("school_id" IS NOT NULL AND "workspace_id" IS NULL AND EXISTS (
SELECT 1 FROM "teacher_membership" tm
WHERE tm."school_id" = "teacher_asset"."school_id"
AND tm."account_id" = app_current_account()
AND tm."status" = 'active'
))
)
);
--> statement-breakpoint
ALTER TABLE "teacher_asset_variant" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_asset_variant" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_asset_variant_owner_read" ON "teacher_asset_variant" FOR SELECT
USING (EXISTS (
SELECT 1 FROM "teacher_asset" a
WHERE a."id" = "teacher_asset_variant"."asset_id"
AND a."owner_account_id" = app_current_account()
));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_asset" TO app_rls;
--> statement-breakpoint
GRANT SELECT ON "teacher_asset_variant" TO app_rls;
--> statement-breakpoint
INSERT INTO "feature_definition" ("key", "category", "value_type", "unit_key", "restriction_mode", "scopes", "sort_order")
VALUES
('portfolio.core', 'documents', 'state', NULL, 'read_only', '["personal", "school"]'::jsonb, 420),
('portfolio.storage_bytes', 'documents', 'quota', 'bytes', 'create_only', '["personal", "school"]'::jsonb, 430)
ON CONFLICT ("key") DO UPDATE SET
"category" = EXCLUDED."category",
"value_type" = EXCLUDED."value_type",
"unit_key" = EXCLUDED."unit_key",
"restriction_mode" = EXCLUDED."restriction_mode",
"scopes" = EXCLUDED."scopes",
"sort_order" = EXCLUDED."sort_order",
"active" = true,
"updated_at" = now();
--> statement-breakpoint
WITH values_to_seed("plan_key", "feature_key", "state", "limit_value") AS (
VALUES
('free', 'portfolio.core', 'off', NULL::bigint),
('teacher_pro', 'portfolio.core', 'on', NULL::bigint),
('teacher_pro_plus', 'portfolio.core', 'on', NULL::bigint),
('school_annual', 'portfolio.core', 'on', NULL::bigint),
('free', 'portfolio.storage_bytes', NULL, 0::bigint),
('teacher_pro', 'portfolio.storage_bytes', NULL, 5368709120::bigint),
('teacher_pro_plus', 'portfolio.storage_bytes', NULL, 21474836480::bigint),
('school_annual', 'portfolio.storage_bytes', NULL, 21474836480::bigint)
)
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state", "limit_value")
SELECT seed."plan_key", fd."id", seed."state", seed."limit_value"
FROM values_to_seed seed
JOIN "feature_definition" fd ON fd."key" = seed."feature_key"
ON CONFLICT ("plan_key", "feature_id") DO UPDATE SET
"state" = EXCLUDED."state",
"limit_value" = EXCLUDED."limit_value",
"number_value" = NULL,
"updated_at" = now();

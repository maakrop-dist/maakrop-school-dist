CREATE TYPE "public"."teacher_work_fact_kind" AS ENUM('number', 'percentage', 'text', 'date');
--> statement-breakpoint
CREATE TYPE "public"."teacher_work_metadata_status" AS ENUM('derived', 'suggested', 'user_curated');
--> statement-breakpoint
CREATE TYPE "public"."teacher_work_metadata_source" AS ENUM('teaching_log', 'activity', 'drive', 'system', 'user', 'ai');
--> statement-breakpoint
ALTER TABLE "teacher_work" ADD COLUMN "custom_type_label" text;
--> statement-breakpoint
ALTER TABLE "teacher_work" ADD CONSTRAINT "teacher_work_custom_type_ck" CHECK ("custom_type_label" is null or ("work_type" = 'other' and length(btrim("custom_type_label")) between 1 and 120));
--> statement-breakpoint
CREATE TABLE "teacher_work_role_item" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"work_id" uuid NOT NULL,
"role" "teacher_work_role",
"custom_label" text,
"sort_order" integer DEFAULT 0 NOT NULL,
"owner_account_id" uuid NOT NULL,
"workspace_id" uuid,
"school_id" uuid,
"created_by" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_role_item_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_role_item_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_role_item_shape_ck" CHECK (num_nonnulls("role", "custom_label") = 1),
CONSTRAINT "teacher_work_role_item_custom_ck" CHECK ("custom_label" is null or length(btrim("custom_label")) between 1 and 120),
CONSTRAINT "teacher_work_role_item_order_ck" CHECK ("sort_order" between 0 and 99)
);
--> statement-breakpoint
CREATE TABLE "teacher_work_fact" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"work_id" uuid NOT NULL,
"label" text NOT NULL,
"kind" "teacher_work_fact_kind" NOT NULL,
"numeric_value" numeric(18,4),
"text_value" text,
"date_value" date,
"unit" text,
"sort_order" integer DEFAULT 0 NOT NULL,
"owner_account_id" uuid NOT NULL,
"workspace_id" uuid,
"school_id" uuid,
"created_by" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_fact_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_fact_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_fact_label_ck" CHECK (length(btrim("label")) between 1 and 160),
CONSTRAINT "teacher_work_fact_unit_ck" CHECK ("unit" is null or length(btrim("unit")) between 1 and 40),
CONSTRAINT "teacher_work_fact_text_ck" CHECK ("text_value" is null or length("text_value") <= 1000),
CONSTRAINT "teacher_work_fact_shape_ck" CHECK (
("kind" in ('number', 'percentage') and "numeric_value" is not null and num_nonnulls("numeric_value", "text_value", "date_value") = 1)
or ("kind" = 'text' and "text_value" is not null and num_nonnulls("numeric_value", "text_value", "date_value") = 1)
or ("kind" = 'date' and "date_value" is not null and num_nonnulls("numeric_value", "text_value", "date_value") = 1)
),
CONSTRAINT "teacher_work_fact_percentage_ck" CHECK ("kind" <> 'percentage' or ("numeric_value" >= 0 and "numeric_value" <= 100)),
CONSTRAINT "teacher_work_fact_order_ck" CHECK ("sort_order" between 0 and 99)
);
--> statement-breakpoint
CREATE TABLE "teacher_work_metadata_state" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"work_id" uuid NOT NULL,
"field_key" text NOT NULL,
"status" "teacher_work_metadata_status" NOT NULL,
"source" "teacher_work_metadata_source" NOT NULL,
"source_id" uuid,
"explanation" text,
"owner_account_id" uuid NOT NULL,
"workspace_id" uuid,
"school_id" uuid,
"created_by" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "teacher_work_metadata_state_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "teacher_work_metadata_state_owner_ck" CHECK ("owner_account_id" = "created_by"),
CONSTRAINT "teacher_work_metadata_state_field_ck" CHECK ("field_key" in ('title','summary','work_type','roles','occurred_start','occurred_end','academic_term','tags','subjects','classrooms','method','outcome','reflection','cover')),
CONSTRAINT "teacher_work_metadata_state_explanation_ck" CHECK ("explanation" is null or length("explanation") <= 500),
CONSTRAINT "teacher_work_metadata_state_source_ck" CHECK (("source" in ('teaching_log','activity','drive','ai') and "source_id" is not null) or ("source" in ('system','user') and "source_id" is null))
);
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" ADD CONSTRAINT "teacher_work_role_item_work_id_teacher_work_id_fk" FOREIGN KEY ("work_id") REFERENCES "public"."teacher_work"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" ADD CONSTRAINT "teacher_work_role_item_owner_account_id_account_id_fk" FOREIGN KEY ("owner_account_id") REFERENCES "public"."account"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" ADD CONSTRAINT "teacher_work_role_item_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" ADD CONSTRAINT "teacher_work_role_item_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" ADD CONSTRAINT "teacher_work_role_item_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id");
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" ADD CONSTRAINT "teacher_work_fact_work_id_teacher_work_id_fk" FOREIGN KEY ("work_id") REFERENCES "public"."teacher_work"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" ADD CONSTRAINT "teacher_work_fact_owner_account_id_account_id_fk" FOREIGN KEY ("owner_account_id") REFERENCES "public"."account"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" ADD CONSTRAINT "teacher_work_fact_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" ADD CONSTRAINT "teacher_work_fact_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" ADD CONSTRAINT "teacher_work_fact_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id");
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" ADD CONSTRAINT "teacher_work_metadata_state_work_id_teacher_work_id_fk" FOREIGN KEY ("work_id") REFERENCES "public"."teacher_work"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" ADD CONSTRAINT "teacher_work_metadata_state_owner_account_id_account_id_fk" FOREIGN KEY ("owner_account_id") REFERENCES "public"."account"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" ADD CONSTRAINT "teacher_work_metadata_state_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" ADD CONSTRAINT "teacher_work_metadata_state_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE cascade;
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" ADD CONSTRAINT "teacher_work_metadata_state_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id");
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_role_item_role_uq" ON "teacher_work_role_item" USING btree ("work_id", "role") WHERE "role" is not null;
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_role_item_custom_uq" ON "teacher_work_role_item" USING btree ("work_id", lower(btrim("custom_label"))) WHERE "custom_label" is not null;
--> statement-breakpoint
CREATE INDEX "teacher_work_role_item_order_idx" ON "teacher_work_role_item" USING btree ("work_id", "sort_order", "id");
--> statement-breakpoint
CREATE INDEX "teacher_work_fact_order_idx" ON "teacher_work_fact" USING btree ("work_id", "sort_order", "id");
--> statement-breakpoint
CREATE INDEX "teacher_work_fact_search_idx" ON "teacher_work_fact" USING btree ("owner_account_id", "kind", "label");
--> statement-breakpoint
CREATE UNIQUE INDEX "teacher_work_metadata_state_uq" ON "teacher_work_metadata_state" USING btree ("work_id", "field_key");
--> statement-breakpoint
CREATE INDEX "teacher_work_metadata_state_status_idx" ON "teacher_work_metadata_state" USING btree ("owner_account_id", "status", "source");
--> statement-breakpoint
INSERT INTO "teacher_work_role_item" ("work_id", "role", "sort_order", "owner_account_id", "workspace_id", "school_id", "created_by", "created_at", "updated_at")
SELECT "id", "role", 0, "owner_account_id", "workspace_id", "school_id", "created_by", "created_at", "updated_at" FROM "teacher_work" WHERE "role" is not null;
--> statement-breakpoint
CREATE TRIGGER teacher_work_role_item_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_role_item" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_fact_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_fact" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_metadata_state_scope_guard BEFORE INSERT OR UPDATE ON "teacher_work_metadata_state" FOR EACH ROW EXECUTE FUNCTION teacher_work_scope_guard();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_metadata_source_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.source = 'teaching_log' AND NOT EXISTS (
SELECT 1 FROM teaching_log l WHERE l.id = NEW.source_id AND l.created_by = NEW.owner_account_id
AND l.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND l.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work metadata teaching log mismatch' USING ERRCODE = '23514';
ELSIF NEW.source = 'activity' AND NOT EXISTS (
SELECT 1 FROM activity_event e JOIN teacher_membership m ON m.id = e.creator_teacher_membership_id
WHERE e.id = NEW.source_id AND m.account_id = NEW.owner_account_id
AND e.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND e.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work metadata activity mismatch' USING ERRCODE = '23514';
ELSIF NEW.source = 'drive' AND NOT EXISTS (
SELECT 1 FROM teacher_portfolio_file f WHERE f.id = NEW.source_id AND f.owner_account_id = NEW.owner_account_id
AND f.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND f.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work metadata drive mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER teacher_work_metadata_source_guard BEFORE INSERT OR UPDATE ON "teacher_work_metadata_state" FOR EACH ROW EXECUTE FUNCTION teacher_work_metadata_source_guard();
--> statement-breakpoint
CREATE TRIGGER teacher_work_role_item_bump AFTER INSERT OR UPDATE OR DELETE ON "teacher_work_role_item" FOR EACH ROW EXECUTE FUNCTION teacher_work_bump_version();
--> statement-breakpoint
CREATE TRIGGER teacher_work_fact_bump AFTER INSERT OR UPDATE OR DELETE ON "teacher_work_fact" FOR EACH ROW EXECUTE FUNCTION teacher_work_bump_version();
--> statement-breakpoint
CREATE TRIGGER teacher_work_metadata_state_bump AFTER INSERT OR UPDATE OR DELETE ON "teacher_work_metadata_state" FOR EACH ROW EXECUTE FUNCTION teacher_work_bump_version();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION teacher_work_content_version() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF ROW(NEW.title, NEW.summary, NEW.description, NEW.work_type, NEW.custom_type_label, NEW.role, NEW.occurred_start, NEW.occurred_end, NEW.academic_term_id, NEW.method, NEW.outcome, NEW.reflection, NEW.tags, NEW.cover_asset_id, NEW.folder_id)
IS DISTINCT FROM ROW(OLD.title, OLD.summary, OLD.description, OLD.work_type, OLD.custom_type_label, OLD.role, OLD.occurred_start, OLD.occurred_end, OLD.academic_term_id, OLD.method, OLD.outcome, OLD.reflection, OLD.tags, OLD.cover_asset_id, OLD.folder_id) THEN
NEW.content_version := OLD.content_version + 1;
NEW.index_fingerprint := uuidv7();
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_role_item" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_role_item_owner" ON "teacher_work_role_item" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_fact" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_fact_owner" ON "teacher_work_fact" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "teacher_work_metadata_state" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "teacher_work_metadata_state_owner" ON "teacher_work_metadata_state" USING ("owner_account_id" = app_current_account()) WITH CHECK ("owner_account_id" = app_current_account() AND "created_by" = app_current_account());
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON "teacher_work_role_item", "teacher_work_fact", "teacher_work_metadata_state" TO app_rls;

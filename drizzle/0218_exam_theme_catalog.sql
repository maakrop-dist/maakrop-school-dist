CREATE TABLE exam_theme (
id uuid PRIMARY KEY DEFAULT uuidv7(),
key text NOT NULL CONSTRAINT exam_theme_key_ck CHECK (key ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
name jsonb NOT NULL CONSTRAINT exam_theme_name_ck CHECK (jsonb_typeof(name) = 'object' AND name ? 'th' AND name ? 'en'),
status text NOT NULL DEFAULT 'draft' CONSTRAINT exam_theme_status_ck CHECK (status IN ('draft', 'published', 'retired')),
access text NOT NULL DEFAULT 'premium' CONSTRAINT exam_theme_access_ck CHECK (access IN ('free', 'premium')),
sort_order integer NOT NULL DEFAULT 0,
current_release_id uuid,
created_by uuid REFERENCES account(id) ON DELETE SET NULL,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_theme_key_uq UNIQUE (key),
CONSTRAINT exam_theme_published_release_ck CHECK (status <> 'published' OR current_release_id IS NOT NULL)
);
--> statement-breakpoint
CREATE TABLE exam_theme_release (
id uuid PRIMARY KEY DEFAULT uuidv7(),
theme_id uuid NOT NULL REFERENCES exam_theme(id),
version integer NOT NULL CONSTRAINT exam_theme_release_version_ck CHECK (version >= 1),
manifest jsonb NOT NULL CONSTRAINT exam_theme_release_manifest_ck CHECK (
jsonb_typeof(manifest) = 'object' AND octet_length(manifest::text) <= 65536),
asset_prefix text NOT NULL CONSTRAINT exam_theme_release_prefix_ck CHECK (
asset_prefix ~ '^public/exam-themes/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/$'),
file_count integer NOT NULL CONSTRAINT exam_theme_release_files_ck CHECK (file_count BETWEEN 0 AND 60),
byte_total integer NOT NULL CONSTRAINT exam_theme_release_bytes_ck CHECK (byte_total BETWEEN 0 AND 2097152),
checksum text NOT NULL CONSTRAINT exam_theme_release_checksum_ck CHECK (checksum ~ '^[0-9a-f]{64}$'),
created_by uuid REFERENCES account(id) ON DELETE SET NULL,
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_theme_release_version_uq UNIQUE (theme_id, version),
CONSTRAINT exam_theme_release_theme_uq UNIQUE (id, theme_id)
);
--> statement-breakpoint
ALTER TABLE exam_theme ADD CONSTRAINT exam_theme_current_release_fk
FOREIGN KEY (current_release_id, id) REFERENCES exam_theme_release(id, theme_id);
--> statement-breakpoint
CREATE FUNCTION exam_theme_release_immutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
RAISE EXCEPTION 'exam_theme_release rows are immutable' USING ERRCODE = 'check_violation';
END;
$$;
--> statement-breakpoint
CREATE TRIGGER exam_theme_release_immutable BEFORE UPDATE ON exam_theme_release
FOR EACH ROW EXECUTE FUNCTION exam_theme_release_immutable();

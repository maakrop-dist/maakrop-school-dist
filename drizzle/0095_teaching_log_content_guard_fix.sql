CREATE OR REPLACE FUNCTION enforce_teaching_log_content_or_asset() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
target_id uuid;
BEGIN
IF TG_OP = 'DELETE' THEN
IF TG_TABLE_NAME = 'teaching_log' THEN
target_id := OLD.id;
ELSE
target_id := OLD.teaching_log_id;
END IF;
ELSE
IF TG_TABLE_NAME = 'teaching_log' THEN
target_id := NEW.id;
ELSE
target_id := NEW.teaching_log_id;
END IF;
END IF;
IF target_id IS NULL THEN
RETURN COALESCE(NEW, OLD);
END IF;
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

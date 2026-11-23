CREATE TABLE sticker_set (
id uuid PRIMARY KEY DEFAULT uuidv7(),
key text NOT NULL CONSTRAINT sticker_set_key_ck CHECK (key ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
name jsonb NOT NULL CONSTRAINT sticker_set_name_ck CHECK (jsonb_typeof(name) = 'object' AND name ? 'th' AND name ? 'en'),
status text NOT NULL DEFAULT 'draft' CONSTRAINT sticker_set_status_ck CHECK (status IN ('draft', 'published', 'retired')),
sort_order integer NOT NULL DEFAULT 0,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT sticker_set_key_uq UNIQUE (key)
);
--> statement-breakpoint
CREATE TABLE sticker (
id uuid PRIMARY KEY DEFAULT uuidv7(),
set_id uuid NOT NULL REFERENCES sticker_set(id),
key text NOT NULL CONSTRAINT sticker_key_ck CHECK (key ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
builtin_path text CONSTRAINT sticker_builtin_path_ck CHECK (builtin_path IS NULL OR builtin_path ~ '^/exam-stickers/[a-z0-9-]+/[a-z0-9-]+\.(svg|webp|png)$'),
object_key text,
mood text CONSTRAINT sticker_mood_ck CHECK (mood IS NULL OR mood IN ('fun', 'love', 'easy', 'hard', 'confused', 'shock', 'tired')),
alt jsonb NOT NULL CONSTRAINT sticker_alt_ck CHECK (jsonb_typeof(alt) = 'object' AND alt ? 'th' AND alt ? 'en'),
animated boolean NOT NULL DEFAULT false,
status text NOT NULL DEFAULT 'active' CONSTRAINT sticker_status_ck CHECK (status IN ('active', 'retired')),
sort_order integer NOT NULL DEFAULT 0,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT sticker_source_ck CHECK ((builtin_path IS NOT NULL) <> (object_key IS NOT NULL)),
CONSTRAINT sticker_key_uq UNIQUE (set_id, key)
);
--> statement-breakpoint
CREATE INDEX sticker_set_idx ON sticker(set_id, sort_order);
--> statement-breakpoint
INSERT INTO sticker_set (id, key, name, status, sort_order)
VALUES ('019a2b3c-0000-7000-8000-000000000001', 'basic', '{"th": "หน้าแสดงอารมณ์", "en": "Feelings"}'::jsonb, 'published', 0)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO sticker (id, set_id, key, builtin_path, mood, alt, sort_order)
SELECT v.id::uuid, s.id, v.key, '/exam-stickers/basic/' || v.key || '.svg', v.mood, v.alt::jsonb, v.sort_order
FROM sticker_set s
CROSS JOIN (VALUES
('019a2b3c-0000-7000-8000-000000000101', 'haha', 'fun', '{"th": "ขำ", "en": "Haha"}', 1),
('019a2b3c-0000-7000-8000-000000000102', 'love', 'love', '{"th": "ชอบ", "en": "Love it"}', 2),
('019a2b3c-0000-7000-8000-000000000103', 'cool', 'easy', '{"th": "สบาย ๆ", "en": "Easy"}', 3),
('019a2b3c-0000-7000-8000-000000000104', 'wow', 'shock', '{"th": "ว้าว", "en": "Wow"}', 4),
('019a2b3c-0000-7000-8000-000000000105', 'confused', 'confused', '{"th": "งง", "en": "Confused"}', 5),
('019a2b3c-0000-7000-8000-000000000106', 'sweat', 'hard', '{"th": "ยากอยู่นะ", "en": "Tough"}', 6),
('019a2b3c-0000-7000-8000-000000000107', 'cry', 'hard', '{"th": "ร้องไห้", "en": "Crying"}', 7),
('019a2b3c-0000-7000-8000-000000000108', 'sleepy', 'tired', '{"th": "ง่วง", "en": "Sleepy"}', 8)
) AS v(id, key, mood, alt, sort_order)
WHERE s.key = 'basic'
ON CONFLICT (set_id, key) DO NOTHING;
--> statement-breakpoint
ALTER TABLE exam_delivery ADD COLUMN reactions_mode text NOT NULL DEFAULT 'off';
--> statement-breakpoint
ALTER TABLE exam_delivery ADD COLUMN reaction_palette jsonb;
--> statement-breakpoint
ALTER TABLE exam_delivery ADD CONSTRAINT exam_delivery_reactions_mode_ck CHECK (
reactions_mode IN ('off', 'private', 'after_submit', 'live') AND (mode = 'online' OR reactions_mode = 'off'));
--> statement-breakpoint
ALTER TABLE exam_delivery ADD CONSTRAINT exam_delivery_reaction_palette_ck CHECK (
reaction_palette IS NULL OR (jsonb_typeof(reaction_palette) = 'array' AND jsonb_array_length(reaction_palette) <= 24));
--> statement-breakpoint
CREATE TABLE exam_reaction (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
delivery_id uuid NOT NULL REFERENCES exam_delivery(id),
attempt_id uuid NOT NULL REFERENCES exam_attempt(id),
question_id uuid NOT NULL,
sticker_id uuid NOT NULL REFERENCES sticker(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_reaction_attempt_question_uq UNIQUE (attempt_id, question_id)
);
--> statement-breakpoint
CREATE INDEX exam_reaction_delivery_question_idx ON exam_reaction(delivery_id, question_id);
--> statement-breakpoint
CREATE INDEX exam_reaction_teacher_membership_idx ON exam_reaction(teacher_membership_id);
--> statement-breakpoint
ALTER TABLE exam_reaction ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_reaction FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_reaction_teacher_owner ON exam_reaction FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_reaction.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_reaction.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_reaction.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_reaction.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_reaction
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_reaction.school_id))
WITH CHECK (app_host_allows_school(exam_reaction.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_reaction TO app_rls;
--> statement-breakpoint
CREATE FUNCTION exam_reaction_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE parent exam_attempt%ROWTYPE;
BEGIN
SELECT * INTO parent FROM exam_attempt WHERE id = NEW.attempt_id;
IF parent.id IS NULL OR parent.source <> 'online' OR parent.delivery_id <> NEW.delivery_id OR parent.workspace_id <> NEW.workspace_id OR parent.teacher_membership_id <> NEW.teacher_membership_id OR parent.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'exam reaction scope mismatch'; END IF;
IF TG_OP = 'UPDATE' AND (NEW.attempt_id <> OLD.attempt_id OR NEW.delivery_id <> OLD.delivery_id OR NEW.question_id <> OLD.question_id OR NEW.workspace_id <> OLD.workspace_id OR NEW.teacher_membership_id <> OLD.teacher_membership_id OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN RAISE EXCEPTION 'exam reaction identity immutable'; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER exam_reaction_scope BEFORE INSERT OR UPDATE ON exam_reaction FOR EACH ROW EXECUTE FUNCTION exam_reaction_scope_guard();

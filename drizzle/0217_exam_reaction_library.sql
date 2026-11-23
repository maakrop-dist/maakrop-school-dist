ALTER TABLE sticker_set ADD COLUMN kind text NOT NULL DEFAULT 'sticker';
--> statement-breakpoint
ALTER TABLE sticker_set ADD CONSTRAINT sticker_set_kind_ck CHECK (kind IN ('sticker', 'meme'));
--> statement-breakpoint
ALTER TABLE sticker ADD COLUMN mime_type text;
--> statement-breakpoint
ALTER TABLE sticker ADD COLUMN width integer;
--> statement-breakpoint
ALTER TABLE sticker ADD COLUMN height integer;
--> statement-breakpoint
ALTER TABLE sticker ADD COLUMN byte_size integer;
--> statement-breakpoint
ALTER TABLE sticker ADD CONSTRAINT sticker_object_key_ck CHECK (
object_key IS NULL OR (object_key ~ '^public/exam-stickers/platform/[0-9a-f-]{36}\.webp$' AND mime_type = 'image/webp'
AND width BETWEEN 1 AND 1024 AND height BETWEEN 1 AND 1024 AND byte_size BETWEEN 1 AND 2000000));
--> statement-breakpoint
CREATE TABLE teacher_sticker (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
kind text NOT NULL CONSTRAINT teacher_sticker_kind_ck CHECK (kind IN ('sticker', 'meme')),
label text NOT NULL CONSTRAINT teacher_sticker_label_ck CHECK (char_length(btrim(label)) BETWEEN 1 AND 60),
mood text CONSTRAINT teacher_sticker_mood_ck CHECK (mood IS NULL OR mood IN ('fun', 'love', 'easy', 'hard', 'confused', 'shock', 'tired')),
object_key text NOT NULL CONSTRAINT teacher_sticker_object_key_ck CHECK (object_key ~ '^public/exam-stickers/teacher/[0-9a-f-]{36}/[0-9a-f-]{36}\.webp$'),
mime_type text NOT NULL CONSTRAINT teacher_sticker_mime_ck CHECK (mime_type = 'image/webp'),
width integer NOT NULL CONSTRAINT teacher_sticker_width_ck CHECK (width BETWEEN 1 AND 1024),
height integer NOT NULL CONSTRAINT teacher_sticker_height_ck CHECK (height BETWEEN 1 AND 1024),
byte_size integer NOT NULL CONSTRAINT teacher_sticker_size_ck CHECK (byte_size BETWEEN 1 AND 2000000),
animated boolean NOT NULL DEFAULT false,
status text NOT NULL DEFAULT 'active' CONSTRAINT teacher_sticker_status_ck CHECK (status IN ('active', 'deleted', 'blocked')),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT teacher_sticker_object_key_uq UNIQUE (object_key)
);
--> statement-breakpoint
CREATE INDEX teacher_sticker_owner_idx ON teacher_sticker(teacher_membership_id, status, created_at);
--> statement-breakpoint
CREATE INDEX teacher_sticker_review_idx ON teacher_sticker(created_at);
--> statement-breakpoint
ALTER TABLE teacher_sticker ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teacher_sticker FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY teacher_sticker_teacher_owner ON teacher_sticker FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = teacher_sticker.workspace_id AND tm.school_id IS NOT DISTINCT FROM teacher_sticker.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = teacher_sticker.workspace_id AND tm.school_id IS NOT DISTINCT FROM teacher_sticker.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teacher_sticker
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(teacher_sticker.school_id))
WITH CHECK (app_host_allows_school(teacher_sticker.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON teacher_sticker TO app_rls;
--> statement-breakpoint
ALTER TABLE exam_reaction ALTER COLUMN sticker_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE exam_reaction ADD COLUMN teacher_sticker_id uuid REFERENCES teacher_sticker(id);
--> statement-breakpoint
ALTER TABLE exam_reaction ADD CONSTRAINT exam_reaction_one_sticker_ck CHECK (num_nonnulls(sticker_id, teacher_sticker_id) = 1);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION exam_reaction_scope_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE parent exam_attempt%ROWTYPE; owner_membership uuid;
BEGIN
SELECT * INTO parent FROM exam_attempt WHERE id = NEW.attempt_id;
IF parent.id IS NULL OR parent.source <> 'online' OR parent.delivery_id <> NEW.delivery_id OR parent.workspace_id <> NEW.workspace_id OR parent.teacher_membership_id <> NEW.teacher_membership_id OR parent.school_id IS DISTINCT FROM NEW.school_id THEN RAISE EXCEPTION 'exam reaction scope mismatch'; END IF;
IF NEW.teacher_sticker_id IS NOT NULL THEN
SELECT teacher_membership_id INTO owner_membership FROM teacher_sticker WHERE id = NEW.teacher_sticker_id;
IF owner_membership IS DISTINCT FROM NEW.teacher_membership_id THEN RAISE EXCEPTION 'exam reaction sticker scope mismatch'; END IF;
END IF;
IF TG_OP = 'UPDATE' AND (NEW.attempt_id <> OLD.attempt_id OR NEW.delivery_id <> OLD.delivery_id OR NEW.question_id <> OLD.question_id OR NEW.workspace_id <> OLD.workspace_id OR NEW.teacher_membership_id <> OLD.teacher_membership_id OR NEW.school_id IS DISTINCT FROM OLD.school_id) THEN RAISE EXCEPTION 'exam reaction identity immutable'; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE INDEX exam_reaction_teacher_sticker_idx ON exam_reaction(teacher_sticker_id) WHERE teacher_sticker_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE exam_delivery DROP CONSTRAINT exam_delivery_reaction_palette_ck;
--> statement-breakpoint
ALTER TABLE exam_delivery ADD CONSTRAINT exam_delivery_reaction_palette_ck CHECK (
reaction_palette IS NULL OR (jsonb_typeof(reaction_palette) = 'array' AND jsonb_array_length(reaction_palette) <= 48));
--> statement-breakpoint
INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exam_custom_stickers', 'grading', 'quota', 'create_only', '["personal", "school"]'::jsonb, 212)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state, limit_value)
SELECT profile.plan_key, fd.id, 'on', profile.limit_value
FROM feature_definition fd
CROSS JOIN (
VALUES ('free', 0), ('teacher_pro', 30), ('teacher_pro_plus', 200), ('teacher_max', 200), ('school_annual', 200)
) AS profile(plan_key, limit_value)
WHERE fd.key = 'grading.exam_custom_stickers'
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state, limit_value)
SELECT existing.subscription_id, fd.id, 'on', 0
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key = 'grading.exam_custom_stickers'
ON CONFLICT (subscription_id, feature_id) DO NOTHING;

CREATE TABLE game_avatar_set (
id uuid PRIMARY KEY DEFAULT uuidv7(),
key text NOT NULL CONSTRAINT game_avatar_set_key_ck CHECK (key ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
name jsonb NOT NULL CONSTRAINT game_avatar_set_name_ck CHECK (jsonb_typeof(name) = 'object' AND name ? 'th' AND name ? 'en'),
status text NOT NULL DEFAULT 'active' CONSTRAINT game_avatar_set_status_ck CHECK (status IN ('active', 'disabled')),
builtin boolean NOT NULL DEFAULT false,
sort_order integer NOT NULL DEFAULT 0,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT game_avatar_set_key_uq UNIQUE (key)
);
--> statement-breakpoint
CREATE TABLE game_avatar (
id uuid PRIMARY KEY DEFAULT uuidv7(),
set_id uuid NOT NULL REFERENCES game_avatar_set(id),
key text NOT NULL CONSTRAINT game_avatar_key_ck CHECK (key ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
kind text NOT NULL CONSTRAINT game_avatar_kind_ck CHECK (kind IN ('builtin', 'image')),
object_key text,
bg_color text NOT NULL CONSTRAINT game_avatar_bg_ck CHECK (bg_color ~ '^#[0-9a-f]{6}$'),
label jsonb NOT NULL CONSTRAINT game_avatar_label_ck CHECK (jsonb_typeof(label) = 'object' AND label ? 'th' AND label ? 'en'),
status text NOT NULL DEFAULT 'active' CONSTRAINT game_avatar_status_ck CHECK (status IN ('active', 'disabled', 'deleted')),
sort_order integer NOT NULL DEFAULT 0,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT game_avatar_key_uq UNIQUE (key),
CONSTRAINT game_avatar_source_ck CHECK ((kind = 'image') = (object_key IS NOT NULL))
);
--> statement-breakpoint
CREATE INDEX game_avatar_set_idx ON game_avatar(set_id, sort_order);
--> statement-breakpoint
CREATE TABLE game_music_track (
id uuid PRIMARY KEY DEFAULT uuidv7(),
slot text NOT NULL CONSTRAINT game_music_track_slot_ck CHECK (slot IN ('lobby', 'play', 'end')),
title text NOT NULL CONSTRAINT game_music_track_title_ck CHECK (char_length(btrim(title)) BETWEEN 1 AND 80),
object_key text NOT NULL,
mime_type text NOT NULL,
byte_size integer NOT NULL,
status text NOT NULL DEFAULT 'active' CONSTRAINT game_music_track_status_ck CHECK (status IN ('active', 'disabled')),
sort_order integer NOT NULL DEFAULT 0,
created_by uuid REFERENCES account(id) ON DELETE SET NULL,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now()
);
--> statement-breakpoint
CREATE INDEX game_music_track_slot_idx ON game_music_track(slot, sort_order);
--> statement-breakpoint
ALTER TABLE exam_game_player DROP CONSTRAINT exam_game_player_avatar_ck;
--> statement-breakpoint
ALTER TABLE exam_game_player ADD CONSTRAINT exam_game_player_avatar_ck CHECK (avatar_key ~ '^[a-z0-9][a-z0-9-]{1,39}$');
--> statement-breakpoint
INSERT INTO game_avatar_set (key, name, builtin, sort_order)
VALUES ('animals', '{"th": "สัตว์น่ารัก", "en": "Cute animals"}', true, 0);
--> statement-breakpoint
INSERT INTO game_avatar (set_id, key, kind, bg_color, label, sort_order)
SELECT s.id, v.key, 'builtin', v.bg, v.label::jsonb, v.sort_order
FROM game_avatar_set s
CROSS JOIN (VALUES
('cat', '#fff1c9', '{"th": "แมว", "en": "Cat"}', 1),
('dog', '#d9f0ff', '{"th": "หมา", "en": "Dog"}', 2),
('rabbit', '#ffd6e2', '{"th": "กระต่าย", "en": "Rabbit"}', 3),
('panda', '#cfeedd', '{"th": "แพนด้า", "en": "Panda"}', 4),
('fox', '#dff3ff', '{"th": "จิ้งจอก", "en": "Fox"}', 5),
('owl', '#ffe7c2', '{"th": "นกฮูก", "en": "Owl"}', 6),
('frog', '#fff3b8', '{"th": "กบ", "en": "Frog"}', 7),
('tiger', '#e5dcff', '{"th": "เสือ", "en": "Tiger"}', 8),
('penguin', '#cfe9ff', '{"th": "เพนกวิน", "en": "Penguin"}', 9),
('koala', '#e8f6d4', '{"th": "โคอาลา", "en": "Koala"}', 10),
('otter', '#d7f2ec', '{"th": "นาก", "en": "Otter"}', 11),
('duck', '#d6e6ff', '{"th": "เป็ด", "en": "Duck"}', 12),
('bear', '#ffe1cc', '{"th": "หมี", "en": "Bear"}', 13),
('monkey', '#fdf0c4', '{"th": "ลิง", "en": "Monkey"}', 14),
('elephant', '#ffdfe8', '{"th": "ช้าง", "en": "Elephant"}', 15),
('turtle', '#e3f1ff', '{"th": "เต่า", "en": "Turtle"}', 16)
) AS v(key, bg, label, sort_order)
WHERE s.key = 'animals';

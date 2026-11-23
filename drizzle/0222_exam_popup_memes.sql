INSERT INTO sticker_set (id, key, name, kind, status, sort_order)
VALUES ('019a2b3c-0000-7000-8000-000000000002', 'popup-memes', '{"th": "มีมป๊อปอัป", "en": "Popup memes"}'::jsonb, 'sticker', 'published', 1)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO sticker (id, set_id, key, builtin_path, mood, alt, popup, sort_order)
SELECT v.id::uuid, s.id, v.key, '/exam-stickers/popup/' || v.key || '.svg', v.mood, v.alt::jsonb, v.popup::jsonb, v.sort_order
FROM sticker_set s
CROSS JOIN (VALUES
('019a2b3c-0000-7000-8000-000000000301', 'shook', 'shock', '{"th": "ช็อก", "en": "Shook"}', '{"v": 1, "scene": "lightning", "caption": {"th": "ช็อกตาตั้ง", "en": "SHOOK", "style": "impact"}}', 1),
('019a2b3c-0000-7000-8000-000000000302', 'on-fire', 'fun', '{"th": "ไฟลุก", "en": "On fire"}', '{"v": 1, "scene": "fire", "caption": {"th": "ไฟลุก!", "en": "ON FIRE", "style": "impact"}}', 2),
('019a2b3c-0000-7000-8000-000000000303', 'sob', 'hard', '{"th": "ร้องไห้หนัก", "en": "Sobbing"}', '{"v": 1, "scene": "rain_cloud", "caption": {"th": "ไม่ไหวแล้ว", "en": "I can''t", "style": "bubble"}}', 3),
('019a2b3c-0000-7000-8000-000000000304', 'genius', 'easy', '{"th": "เทพ", "en": "Genius"}', '{"v": 1, "scene": "holy_light", "caption": {"th": "รู้แจ้งแล้ว", "en": "Enlightened", "style": "bubble"}}', 4),
('019a2b3c-0000-7000-8000-000000000305', 'huh', 'confused', '{"th": "ห๊ะ?", "en": "Huh?"}', '{"v": 1, "scene": "question_rain", "caption": {"th": "ห๊ะ?", "en": "HUH?", "style": "impact"}}', 5),
('019a2b3c-0000-7000-8000-000000000306', 'crickets', 'confused', '{"th": "เงียบกริบ", "en": "Crickets"}', '{"v": 1, "scene": "tumbleweed", "caption": {"th": "...", "en": "...", "style": "bubble"}}', 6),
('019a2b3c-0000-7000-8000-000000000307', 'party', 'fun', '{"th": "ปาร์ตี้", "en": "Party"}', '{"v": 1, "scene": "confetti", "caption": {"th": "เย้!", "en": "YAY!", "style": "impact"}}', 7),
('019a2b3c-0000-7000-8000-000000000308', 'heart-eyes', 'love', '{"th": "ตาเป็นหัวใจ", "en": "Heart eyes"}', '{"v": 1, "scene": "hearts"}', 8),
('019a2b3c-0000-7000-8000-000000000309', 'mind-blown', 'shock', '{"th": "สมองระเบิด", "en": "Mind blown"}', '{"v": 1, "scene": "explosion"}', 9),
('019a2b3c-0000-7000-8000-000000000310', 'sleepy-moon', 'tired', '{"th": "ง่วงแล้ว", "en": "So sleepy"}', '{"v": 1, "scene": "sleepy_night", "caption": {"th": "ขอนอนแป๊บ", "en": "Nap time", "style": "bubble"}}', 10),
('019a2b3c-0000-7000-8000-000000000311', 'champion', 'easy', '{"th": "แชมป์", "en": "Champion"}', '{"v": 1, "scene": "sunburst", "caption": {"th": "ง่ายมาก", "en": "EZ", "style": "impact"}}', 11),
('019a2b3c-0000-7000-8000-000000000312', 'drama', 'shock', '{"th": "ดราม่า", "en": "Drama"}', '{"v": 1, "scene": "dramatic_zoom"}', 12)
) AS v(id, key, mood, alt, popup, sort_order)
WHERE s.key = 'popup-memes'
ON CONFLICT (set_id, key) DO NOTHING;

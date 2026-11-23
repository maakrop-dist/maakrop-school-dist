ALTER TABLE game_music_track DROP CONSTRAINT game_music_track_slot_ck;
ALTER TABLE game_music_track ADD CONSTRAINT game_music_track_slot_ck CHECK (slot IN ('lobby', 'play', 'end', 'countdown', 'timeup'));

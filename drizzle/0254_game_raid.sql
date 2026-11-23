ALTER TABLE exam_game_session ADD COLUMN raid_lineup jsonb;
--> statement-breakpoint
ALTER TABLE exam_game_session ADD CONSTRAINT exam_game_session_raid_lineup_check CHECK (raid_lineup IS NULL OR CASE WHEN jsonb_typeof(raid_lineup) = 'object' AND jsonb_typeof(raid_lineup->'bosses') = 'array' THEN jsonb_array_length(raid_lineup->'bosses') BETWEEN 1 AND 5 ELSE false END);
--> statement-breakpoint
ALTER TABLE exam_game_round ADD COLUMN raid_hits integer;
--> statement-breakpoint
ALTER TABLE exam_game_round ADD COLUMN raid_crits integer;
--> statement-breakpoint
ALTER TABLE exam_game_round ADD CONSTRAINT exam_game_round_raid_hits_check CHECK ((raid_hits IS NULL AND raid_crits IS NULL) OR (raid_hits IS NOT NULL AND raid_crits IS NOT NULL AND raid_hits >= 0 AND raid_crits >= 0 AND raid_crits <= raid_hits));

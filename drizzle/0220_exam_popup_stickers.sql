ALTER TABLE sticker ADD COLUMN popup jsonb;
--> statement-breakpoint
ALTER TABLE sticker ADD CONSTRAINT sticker_popup_ck CHECK (
popup IS NULL OR (jsonb_typeof(popup) = 'object' AND octet_length(popup::text) < 1024));
--> statement-breakpoint
ALTER TABLE teacher_sticker ADD COLUMN popup jsonb;
--> statement-breakpoint
ALTER TABLE teacher_sticker ADD CONSTRAINT teacher_sticker_popup_ck CHECK (
popup IS NULL OR (jsonb_typeof(popup) = 'object' AND octet_length(popup::text) < 1024));
--> statement-breakpoint
ALTER TABLE exam_delivery ADD COLUMN reaction_popups boolean NOT NULL DEFAULT true;

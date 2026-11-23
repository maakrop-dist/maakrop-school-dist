ALTER TABLE notification
ADD COLUMN IF NOT EXISTS dedupe_key text;
CREATE UNIQUE INDEX IF NOT EXISTS notification_dedupe_key_uq
ON notification (dedupe_key)
WHERE dedupe_key IS NOT NULL;

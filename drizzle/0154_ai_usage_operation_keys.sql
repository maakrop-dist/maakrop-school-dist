ALTER TABLE "ai_usage_event" ADD COLUMN "operation_key" text;
CREATE UNIQUE INDEX "ai_usage_event_run_operation_uq"
ON "ai_usage_event" ("run_id", "operation_key")
WHERE "operation_key" IS NOT NULL;
ALTER TABLE "ai_usage_event"
ADD CONSTRAINT "ai_usage_event_operation_key_ck"
CHECK (
"operation_key" IS NULL
OR ("run_id" IS NOT NULL AND length("operation_key") BETWEEN 1 AND 160)
);

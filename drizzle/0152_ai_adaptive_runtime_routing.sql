ALTER TABLE "ai_run" ADD COLUMN "route_kind" text;
ALTER TABLE "ai_run" ADD COLUMN "route_source" text;
ALTER TABLE "ai_run" ADD COLUMN "route_metadata" jsonb;
ALTER TABLE "ai_run" ADD COLUMN "exposed_tool_count" integer DEFAULT 0 NOT NULL;
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_route_kind_ck" CHECK (
"route_kind" IS NULL OR "route_kind" IN ('social', 'general', 'writing', 'math', 'web', 'maakrop_read', 'maakrop_write', 'file', 'image', 'agent', 'full')
);
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_route_source_ck" CHECK (
"route_source" IS NULL OR "route_source" IN ('deterministic', 'model', 'fallback')
);
ALTER TABLE "ai_run" ADD CONSTRAINT "ai_run_exposed_tool_count_ck" CHECK ("exposed_tool_count" >= 0);
ALTER TABLE "ai_usage_event" DROP CONSTRAINT "ai_usage_event_kind_ck";
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_kind_ck" CHECK (
"kind" IN ('model', 'router', 'summary', 'memory', 'web_search', 'file', 'tool', 'adjustment', 'grant', 'assist', 'transcribe')
);
ALTER TABLE "ai_task_routing" DROP CONSTRAINT "ai_task_routing_task_ck";
ALTER TABLE "ai_task_routing" ADD CONSTRAINT "ai_task_routing_task_ck" CHECK (
"task_key" IN ('intent_route', 'text_rewrite', 'voice_transcribe')
);

ALTER TABLE "ai_usage_event" DROP CONSTRAINT "ai_usage_event_kind_ck";
ALTER TABLE "ai_usage_event" ADD CONSTRAINT "ai_usage_event_kind_ck" CHECK (
"kind" IN ('model', 'router', 'summary', 'memory', 'web_search', 'file', 'tool', 'adjustment', 'grant', 'assist', 'transcribe', 'image')
);
ALTER TABLE "ai_task_routing" DROP CONSTRAINT "ai_task_routing_task_ck";
ALTER TABLE "ai_task_routing" ADD CONSTRAINT "ai_task_routing_task_ck" CHECK (
"task_key" IN ('intent_route', 'text_rewrite', 'voice_transcribe', 'image_generate', 'image_edit')
);

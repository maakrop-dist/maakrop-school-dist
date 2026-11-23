INSERT INTO "ai_tool_price" ("tool_key", "unit", "price_micro", "currency", "effective_from")
SELECT 'subagent_run', 'call', 25, 'USD', now()
WHERE NOT EXISTS (
SELECT 1 FROM "ai_tool_price"
WHERE "tool_key" = 'subagent_run' AND "effective_to" IS NULL
);
--> statement-breakpoint
INSERT INTO "platform_setting" ("key", "value") VALUES
('ai.agent.max_subagents', '4'::jsonb),
('ai.agent.subagent_max_steps', '6'::jsonb)
ON CONFLICT ("key") DO NOTHING;

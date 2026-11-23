INSERT INTO "ai_tool_price" ("tool_key", "unit", "price_micro", "currency", "effective_from")
SELECT 'web_search', 'call', 14000, 'USD', now()
WHERE NOT EXISTS (
SELECT 1
FROM "ai_tool_price"
WHERE "tool_key" = 'web_search'
AND "unit" = 'call'
AND "effective_to" IS NULL
);

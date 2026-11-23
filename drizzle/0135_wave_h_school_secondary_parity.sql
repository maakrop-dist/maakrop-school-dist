UPDATE "feature_definition"
SET
"scopes" = '["personal", "school"]'::jsonb,
"updated_at" = now()
WHERE "key" IN ('teaching.classroom_tools', 'materials.core');

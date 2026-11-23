CREATE EXTENSION IF NOT EXISTS pg_trgm;
--> statement-breakpoint
CREATE INDEX CONCURRENTLY IF NOT EXISTS student_workspace_page_idx
ON student (workspace_id, (coalesce(student_number, '~')), first_name, id)
WHERE workspace_id IS NOT NULL;
--> statement-breakpoint
CREATE INDEX CONCURRENTLY IF NOT EXISTS student_school_page_idx
ON student (school_id, (coalesce(student_number, '~')), first_name, id)
WHERE school_id IS NOT NULL;
--> statement-breakpoint
CREATE INDEX CONCURRENTLY IF NOT EXISTS student_search_trgm_idx
ON student USING gin (
(first_name || ' ' || last_name || ' ' || coalesce(student_number, '') || ' ' || coalesce(prefix, ''))
gin_trgm_ops
);

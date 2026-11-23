ALTER TABLE academic_term
DROP CONSTRAINT IF EXISTS academic_term_scope_ck;
--> statement-breakpoint
ALTER TABLE academic_term
ADD CONSTRAINT academic_term_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1);
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS academic_term_one_active_workspace_uq
ON academic_term (workspace_id)
WHERE is_active AND workspace_id IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS academic_term_one_active_school_uq
ON academic_term (school_id)
WHERE is_active AND school_id IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS academic_term_workspace_year_semester_uq
ON academic_term (workspace_id, year, semester)
WHERE workspace_id IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS academic_term_school_year_semester_uq
ON academic_term (school_id, year, semester)
WHERE school_id IS NOT NULL;

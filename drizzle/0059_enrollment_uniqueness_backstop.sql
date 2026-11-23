CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS enrollment_active_student_uq
ON enrollment (classroom_id, student_id)
WHERE status = 'active';
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS enrollment_active_number_uq
ON enrollment (classroom_id, number)
WHERE status = 'active' AND number IS NOT NULL;

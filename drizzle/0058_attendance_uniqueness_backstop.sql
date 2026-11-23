CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS attendance_record_session_student_uq
ON attendance_record (session_id, student_id)
INCLUDE (status);
--> statement-breakpoint
DROP INDEX CONCURRENTLY IF EXISTS mcp_attendance_record_session_student_idx;
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS attendance_session_subject_uq
ON attendance_session (teacher_membership_id, classroom_id, subject_id, date, period_no)
NULLS NOT DISTINCT
WHERE session_kind = 'subject';
--> statement-breakpoint
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS attendance_session_homeroom_uq
ON attendance_session (classroom_id, date)
WHERE session_kind = 'homeroom';

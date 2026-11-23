CREATE INDEX IF NOT EXISTS mcp_classroom_term_page_idx
ON classroom (academic_term_id, id);
CREATE INDEX IF NOT EXISTS mcp_enrollment_active_roster_idx
ON enrollment (classroom_id, number, student_id)
WHERE status = 'active';
CREATE INDEX IF NOT EXISTS mcp_enrollment_student_classroom_idx
ON enrollment (student_id, classroom_id);
CREATE INDEX IF NOT EXISTS mcp_teaching_assignment_teacher_scope_idx
ON teaching_assignment (teacher_membership_id, subject_id, classroom_id, id);
CREATE INDEX IF NOT EXISTS mcp_assessment_teacher_page_idx
ON assessment (teacher_membership_id, id)
INCLUDE (subject_id, classroom_id);
CREATE INDEX IF NOT EXISTS mcp_attendance_session_teacher_range_idx
ON attendance_session (teacher_membership_id, date, classroom_id, subject_id, id);
CREATE INDEX IF NOT EXISTS mcp_attendance_record_session_student_idx
ON attendance_record (session_id, student_id)
INCLUDE (status);

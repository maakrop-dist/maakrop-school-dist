CREATE INDEX IF NOT EXISTS timetable_slot_teaching_assignment_idx ON timetable_slot (teaching_assignment_id);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS teaching_assignment_classroom_idx ON teaching_assignment (classroom_id);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS classroom_workspace_term_idx ON classroom (workspace_id, academic_term_id);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS subject_workspace_idx ON subject (workspace_id);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS assessment_classroom_idx ON assessment (classroom_id);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS score_student_idx ON score (student_id);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS attendance_record_student_idx ON attendance_record (student_id);

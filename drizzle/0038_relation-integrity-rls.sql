CREATE OR REPLACE FUNCTION app_valid_assessment_scope(
p_teacher_membership_id uuid,
p_subject_id uuid,
p_classroom_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teacher_membership tm
JOIN classroom c ON c.id = p_classroom_id
JOIN subject s ON s.id = p_subject_id
WHERE tm.id = p_teacher_membership_id
AND (
(
c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND s.workspace_id = c.workspace_id
AND s.school_id IS NULL
AND tm.workspace_id = c.workspace_id
AND tm.school_id IS NULL
)
OR
(
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND s.school_id = c.school_id
AND s.workspace_id IS NULL
AND tm.school_id = c.school_id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_assessment_scope(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_assessment_scope(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_assessment_student_scope(
p_assessment_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM assessment a
JOIN classroom c ON c.id = a.classroom_id
JOIN student st ON st.id = p_student_id
JOIN enrollment e
ON e.classroom_id = c.id
AND e.student_id = st.id
WHERE a.id = p_assessment_id
AND app_valid_assessment_scope(
a.teacher_membership_id,
a.subject_id,
a.classroom_id
)
AND (
(
c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND st.workspace_id = c.workspace_id
AND st.school_id IS NULL
)
OR
(
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND st.school_id = c.school_id
AND st.workspace_id IS NULL
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_assessment_student_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_assessment_student_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_attendance_session_scope(
p_teacher_membership_id uuid,
p_subject_id uuid,
p_classroom_id uuid,
p_session_kind attendance_session_kind
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teacher_membership tm
JOIN classroom c ON c.id = p_classroom_id
LEFT JOIN subject s ON s.id = p_subject_id
WHERE tm.id = p_teacher_membership_id
AND (
(p_session_kind = 'homeroom' AND p_subject_id IS NULL)
OR
(
p_session_kind = 'subject'
AND p_subject_id IS NOT NULL
AND (
(
c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND s.workspace_id = c.workspace_id
AND s.school_id IS NULL
)
OR
(
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND s.school_id = c.school_id
AND s.workspace_id IS NULL
)
)
)
)
AND (
(
c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND tm.workspace_id = c.workspace_id
AND tm.school_id IS NULL
)
OR
(
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND tm.school_id = c.school_id
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_attendance_session_scope(uuid, uuid, uuid, attendance_session_kind) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_attendance_session_scope(uuid, uuid, uuid, attendance_session_kind) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_attendance_record_scope(
p_session_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM attendance_session sess
JOIN classroom c ON c.id = sess.classroom_id
JOIN student st ON st.id = p_student_id
JOIN enrollment e
ON e.classroom_id = c.id
AND e.student_id = st.id
WHERE sess.id = p_session_id
AND app_valid_attendance_session_scope(
sess.teacher_membership_id,
sess.subject_id,
sess.classroom_id,
sess.session_kind
)
AND (
(
c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND st.workspace_id = c.workspace_id
AND st.school_id IS NULL
)
OR
(
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND st.school_id = c.school_id
AND st.workspace_id IS NULL
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_attendance_record_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_attendance_record_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_assignment_student_scope(
p_teaching_assignment_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
JOIN classroom c ON c.id = ta.classroom_id
JOIN subject s ON s.id = ta.subject_id
JOIN student st ON st.id = p_student_id
JOIN enrollment e
ON e.classroom_id = c.id
AND e.student_id = st.id
WHERE ta.id = p_teaching_assignment_id
AND app_valid_assessment_scope(tm.id, s.id, c.id)
AND (
(
c.workspace_id IS NOT NULL
AND c.school_id IS NULL
AND st.workspace_id = c.workspace_id
AND st.school_id IS NULL
)
OR
(
c.school_id IS NOT NULL
AND c.workspace_id IS NULL
AND st.school_id = c.school_id
AND st.workspace_id IS NULL
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_assignment_student_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_assignment_student_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_assessment_group_member_scope(
p_group_id uuid,
p_assessment_id uuid,
p_student_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM assessment_group g
WHERE g.id = p_group_id
AND g.assessment_id = p_assessment_id
AND app_valid_assessment_student_scope(p_assessment_id, p_student_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_assessment_group_member_scope(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_assessment_group_member_scope(uuid, uuid, uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_valid_grade_cutoff_scope(
p_teaching_assignment_id uuid,
p_subject_id uuid
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM teaching_assignment ta
WHERE ta.id = p_teaching_assignment_id
AND ta.subject_id = p_subject_id
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_valid_grade_cutoff_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_valid_grade_cutoff_scope(uuid, uuid) TO app_rls;
--> statement-breakpoint
DO $$
BEGIN
IF EXISTS (
SELECT 1 FROM assessment a
WHERE NOT app_valid_assessment_scope(a.teacher_membership_id, a.subject_id, a.classroom_id)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: assessment contains mixed-scope rows';
END IF;
IF EXISTS (
SELECT 1 FROM score s
WHERE NOT app_valid_assessment_student_scope(s.assessment_id, s.student_id)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: score contains mixed-scope rows';
END IF;
IF EXISTS (
SELECT 1 FROM attendance_session s
WHERE NOT app_valid_attendance_session_scope(
s.teacher_membership_id,
s.subject_id,
s.classroom_id,
s.session_kind
)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: attendance_session contains mixed-scope rows';
END IF;
IF EXISTS (
SELECT 1 FROM attendance_record r
WHERE NOT app_valid_attendance_record_scope(r.session_id, r.student_id)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: attendance_record contains mixed-scope rows';
END IF;
IF EXISTS (
SELECT 1 FROM subject_grade g
WHERE NOT app_valid_assignment_student_scope(g.teaching_assignment_id, g.student_id)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: subject_grade contains mixed-scope rows';
END IF;
IF EXISTS (
SELECT 1 FROM assessment_group_member gm
WHERE NOT app_valid_assessment_group_member_scope(
gm.group_id,
gm.assessment_id,
gm.student_id
)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: assessment_group_member contains mixed-scope rows';
END IF;
IF EXISTS (
SELECT 1 FROM subject_grade_cutoff c
WHERE NOT app_valid_grade_cutoff_scope(c.teaching_assignment_id, c.subject_id)
) THEN
RAISE EXCEPTION 'Part 48.2 preflight: subject_grade_cutoff contains mixed-subject rows';
END IF;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_assessment_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_assessment_scope(NEW.teacher_membership_id, NEW.subject_id, NEW.classroom_id) THEN
RAISE EXCEPTION 'assessment relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS assessment_scope_integrity_ck ON assessment;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER assessment_scope_integrity_ck
AFTER INSERT OR UPDATE ON assessment
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_assessment_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_score_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_assessment_student_scope(NEW.assessment_id, NEW.student_id) THEN
RAISE EXCEPTION 'score relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS score_scope_integrity_ck ON score;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER score_scope_integrity_ck
AFTER INSERT OR UPDATE ON score
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_score_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_attendance_session_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_attendance_session_scope(
NEW.teacher_membership_id,
NEW.subject_id,
NEW.classroom_id,
NEW.session_kind
) THEN
RAISE EXCEPTION 'attendance session relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS attendance_session_scope_integrity_ck ON attendance_session;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER attendance_session_scope_integrity_ck
AFTER INSERT OR UPDATE ON attendance_session
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_attendance_session_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_attendance_record_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_attendance_record_scope(NEW.session_id, NEW.student_id) THEN
RAISE EXCEPTION 'attendance record relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS attendance_record_scope_integrity_ck ON attendance_record;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER attendance_record_scope_integrity_ck
AFTER INSERT OR UPDATE ON attendance_record
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_attendance_record_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_subject_grade_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_assignment_student_scope(NEW.teaching_assignment_id, NEW.student_id) THEN
RAISE EXCEPTION 'subject grade relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS subject_grade_scope_integrity_ck ON subject_grade;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER subject_grade_scope_integrity_ck
AFTER INSERT OR UPDATE ON subject_grade
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_subject_grade_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_assessment_group_member_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_assessment_group_member_scope(NEW.group_id, NEW.assessment_id, NEW.student_id) THEN
RAISE EXCEPTION 'assessment group member relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS assessment_group_member_scope_integrity_ck ON assessment_group_member;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER assessment_group_member_scope_integrity_ck
AFTER INSERT OR UPDATE ON assessment_group_member
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_assessment_group_member_scope();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_grade_cutoff_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NOT app_valid_grade_cutoff_scope(NEW.teaching_assignment_id, NEW.subject_id) THEN
RAISE EXCEPTION 'grade cutoff subject mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
DROP TRIGGER IF EXISTS subject_grade_cutoff_scope_integrity_ck ON subject_grade_cutoff;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER subject_grade_cutoff_scope_integrity_ck
AFTER INSERT OR UPDATE ON subject_grade_cutoff
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_grade_cutoff_scope();
--> statement-breakpoint
DROP POLICY IF EXISTS assessment_teacher ON assessment;
--> statement-breakpoint
CREATE POLICY assessment_teacher ON assessment
USING (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (
SELECT id FROM classroom
WHERE workspace_id IN (SELECT app_owned_workspace_ids())
)
AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)
)
WITH CHECK (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (
SELECT id FROM classroom
WHERE workspace_id IN (SELECT app_owned_workspace_ids())
)
AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS assessment_school_teacher ON assessment;
--> statement-breakpoint
CREATE POLICY assessment_school_teacher ON assessment
USING (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)
)
WITH CHECK (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
AND app_valid_assessment_scope(teacher_membership_id, subject_id, classroom_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS score_teacher ON score;
--> statement-breakpoint
CREATE POLICY score_teacher ON score
USING (
app_valid_assessment_student_scope(assessment_id, student_id)
AND assessment_id IN (
SELECT a.id
FROM assessment a
JOIN classroom c ON c.id = a.classroom_id
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
)
WITH CHECK (
app_valid_assessment_student_scope(assessment_id, student_id)
AND assessment_id IN (
SELECT a.id
FROM assessment a
JOIN classroom c ON c.id = a.classroom_id
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS score_school_teacher ON score;
--> statement-breakpoint
CREATE POLICY score_school_teacher ON score
USING (
app_valid_assessment_student_scope(assessment_id, student_id)
AND assessment_id IN (
SELECT a.id
FROM assessment a
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND a.classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
app_valid_assessment_student_scope(assessment_id, student_id)
AND assessment_id IN (
SELECT a.id
FROM assessment a
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND a.classroom_id IN (SELECT app_school_classroom_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS attendance_session_teacher ON attendance_session;
--> statement-breakpoint
CREATE POLICY attendance_session_teacher ON attendance_session
USING (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (
SELECT id FROM classroom
WHERE workspace_id IN (SELECT app_owned_workspace_ids())
)
AND app_valid_attendance_session_scope(
teacher_membership_id,
subject_id,
classroom_id,
session_kind
)
)
WITH CHECK (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (
SELECT id FROM classroom
WHERE workspace_id IN (SELECT app_owned_workspace_ids())
)
AND app_valid_attendance_session_scope(
teacher_membership_id,
subject_id,
classroom_id,
session_kind
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS attendance_session_school_teacher ON attendance_session;
--> statement-breakpoint
CREATE POLICY attendance_session_school_teacher ON attendance_session
USING (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
AND app_valid_attendance_session_scope(
teacher_membership_id,
subject_id,
classroom_id,
session_kind
)
)
WITH CHECK (
teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
AND app_valid_attendance_session_scope(
teacher_membership_id,
subject_id,
classroom_id,
session_kind
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS attendance_record_teacher ON attendance_record;
--> statement-breakpoint
CREATE POLICY attendance_record_teacher ON attendance_record
USING (
app_valid_attendance_record_scope(session_id, student_id)
AND session_id IN (
SELECT sess.id
FROM attendance_session sess
JOIN classroom c ON c.id = sess.classroom_id
WHERE sess.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
)
WITH CHECK (
app_valid_attendance_record_scope(session_id, student_id)
AND session_id IN (
SELECT sess.id
FROM attendance_session sess
JOIN classroom c ON c.id = sess.classroom_id
WHERE sess.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS attendance_record_school_teacher ON attendance_record;
--> statement-breakpoint
CREATE POLICY attendance_record_school_teacher ON attendance_record
USING (
app_valid_attendance_record_scope(session_id, student_id)
AND session_id IN (
SELECT sess.id
FROM attendance_session sess
WHERE sess.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND sess.classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
app_valid_attendance_record_scope(session_id, student_id)
AND session_id IN (
SELECT sess.id
FROM attendance_session sess
WHERE sess.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND sess.classroom_id IN (SELECT app_school_classroom_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subject_grade_teacher ON subject_grade;
--> statement-breakpoint
CREATE POLICY subject_grade_teacher ON subject_grade
USING (
app_valid_assignment_student_scope(teaching_assignment_id, student_id)
AND teaching_assignment_id IN (
SELECT ta.id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
)
WITH CHECK (
app_valid_assignment_student_scope(teaching_assignment_id, student_id)
AND teaching_assignment_id IN (
SELECT ta.id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subject_grade_school_teacher ON subject_grade;
--> statement-breakpoint
CREATE POLICY subject_grade_school_teacher ON subject_grade
USING (
app_valid_assignment_student_scope(teaching_assignment_id, student_id)
AND teaching_assignment_id IN (
SELECT id FROM teaching_assignment
WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
app_valid_assignment_student_scope(teaching_assignment_id, student_id)
AND teaching_assignment_id IN (
SELECT id FROM teaching_assignment
WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS assessment_group_member_teacher ON assessment_group_member;
--> statement-breakpoint
CREATE POLICY assessment_group_member_teacher ON assessment_group_member
USING (
app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)
AND assessment_id IN (
SELECT a.id
FROM assessment a
JOIN classroom c ON c.id = a.classroom_id
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
)
WITH CHECK (
app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)
AND assessment_id IN (
SELECT a.id
FROM assessment a
JOIN classroom c ON c.id = a.classroom_id
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS assessment_group_member_school_teacher ON assessment_group_member;
--> statement-breakpoint
CREATE POLICY assessment_group_member_school_teacher ON assessment_group_member
USING (
app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)
AND assessment_id IN (
SELECT a.id FROM assessment a
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND a.classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
app_valid_assessment_group_member_scope(group_id, assessment_id, student_id)
AND assessment_id IN (
SELECT a.id FROM assessment a
WHERE a.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND a.classroom_id IN (SELECT app_school_classroom_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subject_grade_cutoff_teacher ON subject_grade_cutoff;
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_teacher ON subject_grade_cutoff
USING (
app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)
AND teaching_assignment_id IN (
SELECT ta.id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
)
WITH CHECK (
app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)
AND teaching_assignment_id IN (
SELECT ta.id
FROM teaching_assignment ta
JOIN classroom c ON c.id = ta.classroom_id
WHERE ta.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND c.workspace_id IN (SELECT app_owned_workspace_ids())
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subject_grade_cutoff_school_teacher ON subject_grade_cutoff;
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_school_teacher ON subject_grade_cutoff
USING (
app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)
AND teaching_assignment_id IN (
SELECT id FROM teaching_assignment
WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
)
)
WITH CHECK (
app_valid_grade_cutoff_scope(teaching_assignment_id, subject_id)
AND teaching_assignment_id IN (
SELECT id FROM teaching_assignment
WHERE teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND classroom_id IN (SELECT app_school_classroom_ids())
)
);

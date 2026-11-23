ALTER TABLE attendance_session ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE attendance_session ALTER COLUMN classroom_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE attendance_session DROP CONSTRAINT attendance_session_kind_subject_ck;
--> statement-breakpoint
ALTER TABLE attendance_session ADD CONSTRAINT attendance_session_kind_subject_ck CHECK (
(
offering_id IS NULL AND classroom_id IS NOT NULL AND (
(session_kind = 'subject' AND subject_id IS NOT NULL)
OR (session_kind = 'homeroom' AND subject_id IS NULL)
)
)
OR (offering_id IS NOT NULL AND classroom_id IS NULL AND session_kind = 'subject' AND combined_group_id IS NULL)
);
--> statement-breakpoint
CREATE UNIQUE INDEX attendance_session_offering_uq
ON attendance_session (offering_id, date, period_no)
NULLS NOT DISTINCT
WHERE offering_id IS NOT NULL;
--> statement-breakpoint
CREATE INDEX attendance_session_offering_idx ON attendance_session (offering_id, date) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE attendance_record ADD COLUMN marked_by_teacher_membership_id uuid REFERENCES teacher_membership(id);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_valid_offering_session_scope(p_teacher_membership_id uuid, p_offering_id uuid, p_subject_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1
FROM offering o
JOIN teacher_membership tm ON tm.id = p_teacher_membership_id AND tm.school_id = o.school_id
WHERE o.id = p_offering_id
AND o.subject_id IS NOT DISTINCT FROM p_subject_id
AND EXISTS (SELECT 1 FROM offering_staff s WHERE s.offering_id = o.id AND s.teacher_membership_id = tm.id)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_valid_offering_record_scope(p_session_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1
FROM attendance_session sess
JOIN offering_member m ON m.offering_id = sess.offering_id AND m.student_id = p_student_id
WHERE sess.id = p_session_id
AND sess.offering_id IS NOT NULL
AND m.status <> 'waitlisted'
AND m.effective_from <= sess.date
AND (m.effective_to IS NULL OR m.effective_to >= sess.date)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_attendance_session_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NEW.offering_id IS NOT NULL THEN
IF NOT app_valid_offering_session_scope(NEW.teacher_membership_id, NEW.offering_id, NEW.subject_id) THEN
RAISE EXCEPTION 'attendance session relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END IF;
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
CREATE OR REPLACE FUNCTION app_assert_attendance_record_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF EXISTS (SELECT 1 FROM attendance_session s WHERE s.id = NEW.session_id AND s.offering_id IS NOT NULL) THEN
IF NOT app_valid_offering_record_scope(NEW.session_id, NEW.student_id) THEN
RAISE EXCEPTION 'attendance record relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END IF;
IF NOT app_valid_attendance_record_scope(NEW.session_id, NEW.student_id) THEN
RAISE EXCEPTION 'attendance record relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_session_access(p_session_id uuid, p_need text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM attendance_session s
WHERE s.id = p_session_id AND s.offering_id IS NOT NULL AND app_is_offering_staff(s.offering_id, p_need)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_session_member(p_session_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM attendance_session s
JOIN offering_member m ON m.offering_id = s.offering_id AND m.student_id = p_student_id AND m.status <> 'waitlisted'
WHERE s.id = p_session_id AND s.offering_id IS NOT NULL
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_school(p_offering_id uuid)
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT school_id FROM offering WHERE id = p_offering_id
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_session_host_ok(p_session_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM attendance_session s
WHERE s.id = p_session_id AND s.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(s.offering_id))
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_valid_offering_session_scope(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_valid_offering_session_scope(uuid, uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_valid_offering_record_scope(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_valid_offering_record_scope(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_session_access(uuid, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_session_access(uuid, text) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_session_member(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_session_member(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_school(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_school(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_session_host_ok(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_session_host_ok(uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE POLICY attendance_session_offering_staff ON attendance_session
TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'))
WITH CHECK (
offering_id IS NOT NULL
AND app_is_offering_staff(offering_id, 'attendance')
AND app_valid_offering_session_scope(teacher_membership_id, offering_id, subject_id)
);
--> statement-breakpoint
CREATE POLICY attendance_record_offering_staff ON attendance_record
TO app_rls
USING (app_offering_session_access(session_id, 'read'))
WITH CHECK (
app_offering_session_access(session_id, 'attendance')
AND app_valid_offering_record_scope(session_id, student_id)
);
--> statement-breakpoint
CREATE POLICY attendance_session_offering_write_guard ON attendance_session
AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_is_offering_staff(offering_id, 'attendance'));
--> statement-breakpoint
CREATE POLICY attendance_session_offering_delete_guard ON attendance_session
AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_is_offering_staff(offering_id, 'attendance'));
--> statement-breakpoint
CREATE POLICY attendance_record_offering_write_guard ON attendance_record
AS RESTRICTIVE FOR UPDATE TO app_rls
USING (NOT app_offering_session_access(session_id, 'read') OR app_offering_session_access(session_id, 'attendance'));
--> statement-breakpoint
CREATE POLICY attendance_record_offering_delete_guard ON attendance_record
AS RESTRICTIVE FOR DELETE TO app_rls
USING (NOT app_offering_session_access(session_id, 'read') OR app_offering_session_access(session_id, 'attendance'));
--> statement-breakpoint
CREATE POLICY attendance_session_offering_portal ON attendance_session FOR SELECT TO app_rls
USING (
offering_id IS NOT NULL
AND EXISTS (
SELECT 1 FROM offering_member m
WHERE m.offering_id = attendance_session.offering_id
AND m.student_id IN (SELECT app_linked_student_ids())
AND m.status <> 'waitlisted'
)
);
--> statement-breakpoint
CREATE POLICY attendance_record_offering_portal ON attendance_record FOR SELECT TO app_rls
USING (
student_id IN (SELECT app_linked_student_ids())
AND app_offering_session_member(session_id, student_id)
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.attendance_session
USING (
(attendance_session.offering_id IS NULL AND app_host_allows_reference('classroom', attendance_session.classroom_id))
OR (attendance_session.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(attendance_session.offering_id)))
)
WITH CHECK (
(attendance_session.offering_id IS NULL AND app_host_allows_reference('classroom', attendance_session.classroom_id))
OR (attendance_session.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(attendance_session.offering_id)))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.attendance_record
USING (
app_host_allows_reference('attendance_session', attendance_record.session_id)
OR app_offering_session_host_ok(attendance_record.session_id)
)
WITH CHECK (
app_host_allows_reference('attendance_session', attendance_record.session_id)
OR app_offering_session_host_ok(attendance_record.session_id)
);

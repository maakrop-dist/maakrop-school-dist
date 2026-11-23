CREATE OR REPLACE FUNCTION public.app_offering_submission_ok(p_ref_type text, p_ref_id uuid, p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT CASE
WHEN p_ref_type NOT IN ('offering_score', 'offering_attendance') THEN true
ELSE EXISTS (
SELECT 1 FROM offering o
WHERE o.id = p_ref_id
AND o.school_id = p_school_id
AND app_is_offering_staff(o.id, CASE WHEN p_ref_type = 'offering_score' THEN 'grade' ELSE 'attendance' END)
)
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_submission_ok(text, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_submission_ok(text, uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE POLICY "submission_offering_ref_guard" ON "submission" AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_offering_submission_ok(ref_type::text, ref_id, school_id));
--> statement-breakpoint
CREATE POLICY "submission_offering_staff_read" ON "submission" FOR SELECT TO app_rls
USING (ref_type::text IN ('offering_score', 'offering_attendance') AND app_is_offering_staff(ref_id, 'read'));

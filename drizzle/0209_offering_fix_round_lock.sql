CREATE OR REPLACE FUNCTION public.app_offering_fix_round_open(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering o
WHERE o.id = p_offering_id
AND EXISTS (SELECT 1 FROM grade_finalization f WHERE f.offering_id = o.id AND f.round = 1)
AND (
EXISTS (
SELECT 1 FROM grading_window w
WHERE w.school_id = o.school_id AND w.academic_term_id = o.academic_term_id AND w.kind = 'fix'
AND (
w.mode = 'open'
OR (w.mode = 'scheduled' AND w.opens_at IS NOT NULL AND w.closes_at IS NOT NULL
AND now() >= w.opens_at AND now() <= w.closes_at)
)
)
OR EXISTS (
SELECT 1 FROM grading_window_exception e
JOIN offering_staff s ON s.offering_id = o.id AND s.teacher_membership_id = e.teacher_membership_id
AND s.removed_at IS NULL AND s.can_grade
WHERE e.school_id = o.school_id AND e.academic_term_id = o.academic_term_id AND e.kind = 'fix'
AND e.revoked_at IS NULL AND now() >= e.opens_at AND now() <= e.closes_at
AND (e.ref_type IS NULL OR (e.ref_type::text = 'offering_score' AND e.ref_id = o.id))
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_fix_round_open(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_fix_round_open(uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_scores_open(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT p_offering_id IS NULL
OR NOT app_offering_scores_submitted(p_offering_id)
OR app_offering_fix_round_open(p_offering_id)
$$;

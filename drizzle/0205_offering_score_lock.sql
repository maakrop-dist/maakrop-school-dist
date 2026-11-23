CREATE OR REPLACE FUNCTION public.app_offering_scores_open(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT p_offering_id IS NULL OR NOT app_offering_scores_submitted(p_offering_id)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_scores_open(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_scores_open(uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE POLICY "assessment_offering_lock_insert" ON "assessment" AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "assessment_offering_lock_update" ON "assessment" AS RESTRICTIVE FOR UPDATE TO app_rls
USING (app_offering_scores_open(offering_id)) WITH CHECK (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "assessment_offering_lock_delete" ON "assessment" AS RESTRICTIVE FOR DELETE TO app_rls
USING (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "score_offering_lock_insert" ON "score" AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_offering_scores_open(app_assessment_offering(assessment_id)));
--> statement-breakpoint
CREATE POLICY "score_offering_lock_update" ON "score" AS RESTRICTIVE FOR UPDATE TO app_rls
USING (app_offering_scores_open(app_assessment_offering(assessment_id))) WITH CHECK (app_offering_scores_open(app_assessment_offering(assessment_id)));
--> statement-breakpoint
CREATE POLICY "score_offering_lock_delete" ON "score" AS RESTRICTIVE FOR DELETE TO app_rls
USING (app_offering_scores_open(app_assessment_offering(assessment_id)));
--> statement-breakpoint
CREATE POLICY "offering_grading_offering_lock_insert" ON "offering_grading" AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "offering_grading_offering_lock_update" ON "offering_grading" AS RESTRICTIVE FOR UPDATE TO app_rls
USING (app_offering_scores_open(offering_id)) WITH CHECK (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "offering_grading_offering_lock_delete" ON "offering_grading" AS RESTRICTIVE FOR DELETE TO app_rls
USING (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "offering_grade_override_offering_lock_insert" ON "offering_grade_override" AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "offering_grade_override_offering_lock_update" ON "offering_grade_override" AS RESTRICTIVE FOR UPDATE TO app_rls
USING (app_offering_scores_open(offering_id)) WITH CHECK (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "offering_grade_override_offering_lock_delete" ON "offering_grade_override" AS RESTRICTIVE FOR DELETE TO app_rls
USING (app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY "offering_grade_result_offering_lock_insert" ON "offering_grade_result" AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_offering_scores_open(offering_id));

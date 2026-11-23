ALTER TABLE assessment ALTER COLUMN subject_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE assessment ADD CONSTRAINT assessment_subject_ck CHECK (subject_id IS NOT NULL OR offering_id IS NOT NULL);
--> statement-breakpoint
ALTER TABLE grading_scheme ALTER COLUMN teaching_assignment_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE grading_scheme ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE grading_scheme ADD CONSTRAINT grading_scheme_context_ck CHECK (num_nonnulls(teaching_assignment_id, offering_id) = 1);
--> statement-breakpoint
CREATE UNIQUE INDEX grading_scheme_offering_uq ON grading_scheme (offering_id) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE score_policy ALTER COLUMN teaching_assignment_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE score_policy ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE score_policy ADD CONSTRAINT score_policy_context_ck CHECK (num_nonnulls(teaching_assignment_id, offering_id) = 1);
--> statement-breakpoint
CREATE UNIQUE INDEX score_policy_offering_uq ON score_policy (offering_id) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE subject_grade_cutoff ALTER COLUMN teaching_assignment_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE subject_grade_cutoff ALTER COLUMN subject_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE subject_grade_cutoff ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE subject_grade_cutoff ADD CONSTRAINT subject_grade_cutoff_context_ck CHECK (
num_nonnulls(teaching_assignment_id, offering_id) = 1 AND (subject_id IS NOT NULL OR offering_id IS NOT NULL)
);
--> statement-breakpoint
CREATE INDEX subject_grade_cutoff_offering_idx ON subject_grade_cutoff (offering_id) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE grade_finalization ALTER COLUMN teaching_assignment_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE grade_finalization ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE grade_finalization ADD CONSTRAINT grade_finalization_context_ck CHECK (num_nonnulls(teaching_assignment_id, offering_id) = 1);
--> statement-breakpoint
CREATE UNIQUE INDEX grade_finalization_offering_round_uq ON grade_finalization (offering_id, round) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE subject_grade ALTER COLUMN teaching_assignment_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE subject_grade ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE subject_grade ADD CONSTRAINT subject_grade_context_ck CHECK (num_nonnulls(teaching_assignment_id, offering_id) = 1);
--> statement-breakpoint
CREATE UNIQUE INDEX subject_grade_offering_student_uq ON subject_grade (offering_id, student_id) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE grade_change_log ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
CREATE INDEX grade_change_log_offering_idx ON grade_change_log (offering_id) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_subject_grade_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NEW.offering_id IS NOT NULL THEN
IF NOT app_offering_member_on(NEW.offering_id, NEW.student_id) THEN
RAISE EXCEPTION 'subject grade relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END IF;
IF NOT app_valid_assignment_student_scope(NEW.teaching_assignment_id, NEW.student_id) THEN
RAISE EXCEPTION 'subject grade relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_grade_cutoff_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NEW.offering_id IS NOT NULL THEN
IF NOT EXISTS (
SELECT 1 FROM offering o WHERE o.id = NEW.offering_id AND o.subject_id IS NOT DISTINCT FROM NEW.subject_id
) THEN
RAISE EXCEPTION 'grade cutoff subject mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END IF;
IF NOT app_valid_grade_cutoff_scope(NEW.teaching_assignment_id, NEW.subject_id) THEN
RAISE EXCEPTION 'grade cutoff subject mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_finalization_offering(p_finalization_id uuid)
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT offering_id FROM grade_finalization WHERE id = p_finalization_id
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_finalization_offering(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_finalization_offering(uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE POLICY grading_scheme_offering_staff_read ON grading_scheme FOR SELECT TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'));
--> statement-breakpoint
CREATE POLICY grading_scheme_offering_staff_write ON grading_scheme FOR ALL TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'))
WITH CHECK (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY score_policy_offering_staff_read ON score_policy FOR SELECT TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'));
--> statement-breakpoint
CREATE POLICY score_policy_offering_staff_write ON score_policy FOR ALL TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'))
WITH CHECK (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_offering_staff_read ON subject_grade_cutoff FOR SELECT TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'));
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_offering_staff_write ON subject_grade_cutoff FOR ALL TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'))
WITH CHECK (
offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade')
AND subject_id IS NOT DISTINCT FROM (SELECT o.subject_id FROM offering o WHERE o.id = subject_grade_cutoff.offering_id)
);
--> statement-breakpoint
CREATE POLICY grade_finalization_offering_staff_read ON grade_finalization FOR SELECT TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'));
--> statement-breakpoint
CREATE POLICY grade_finalization_offering_staff_write ON grade_finalization FOR ALL TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'))
WITH CHECK (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY grade_finalization_result_offering_staff_read ON grade_finalization_result FOR SELECT TO app_rls
USING (
app_finalization_offering(finalization_id) IS NOT NULL
AND app_is_offering_staff(app_finalization_offering(finalization_id), 'read')
);
--> statement-breakpoint
CREATE POLICY grade_finalization_result_offering_staff_write ON grade_finalization_result FOR ALL TO app_rls
USING (
app_finalization_offering(finalization_id) IS NOT NULL
AND app_is_offering_staff(app_finalization_offering(finalization_id), 'grade')
)
WITH CHECK (
app_finalization_offering(finalization_id) IS NOT NULL
AND app_is_offering_staff(app_finalization_offering(finalization_id), 'grade')
AND app_offering_member_on(app_finalization_offering(finalization_id), student_id)
);
--> statement-breakpoint
CREATE POLICY subject_grade_offering_staff_read ON subject_grade FOR SELECT TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'));
--> statement-breakpoint
CREATE POLICY subject_grade_offering_staff_write ON subject_grade FOR ALL TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'))
WITH CHECK (
offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade')
AND app_offering_member_on(offering_id, student_id)
);
--> statement-breakpoint
CREATE POLICY grade_change_log_offering_staff_read ON grade_change_log FOR SELECT TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'));
--> statement-breakpoint
CREATE POLICY grade_change_log_offering_staff_insert ON grade_change_log FOR INSERT TO app_rls
WITH CHECK (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY grading_scheme_offering_lock_insert ON grading_scheme AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY grading_scheme_offering_lock_update ON grading_scheme AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id))
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY grading_scheme_offering_lock_delete ON grading_scheme AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY score_policy_offering_lock_insert ON score_policy AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY score_policy_offering_lock_update ON score_policy AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id))
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY score_policy_offering_lock_delete ON score_policy AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_offering_lock_insert ON subject_grade_cutoff AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_offering_lock_update ON subject_grade_cutoff AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id))
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY subject_grade_cutoff_offering_lock_delete ON subject_grade_cutoff AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY grade_finalization_offering_lock_insert ON grade_finalization AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY grade_finalization_offering_lock_update ON grade_finalization AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id))
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY grade_finalization_offering_lock_delete ON grade_finalization AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY grade_finalization_result_offering_lock_insert ON grade_finalization_result AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (app_finalization_offering(finalization_id) IS NULL OR app_offering_scores_open(app_finalization_offering(finalization_id)));
--> statement-breakpoint
CREATE POLICY grade_finalization_result_offering_lock_update ON grade_finalization_result AS RESTRICTIVE FOR UPDATE TO app_rls
USING (app_finalization_offering(finalization_id) IS NULL OR app_offering_scores_open(app_finalization_offering(finalization_id)))
WITH CHECK (app_finalization_offering(finalization_id) IS NULL OR app_offering_scores_open(app_finalization_offering(finalization_id)));
--> statement-breakpoint
CREATE POLICY grade_finalization_result_offering_lock_delete ON grade_finalization_result AS RESTRICTIVE FOR DELETE TO app_rls
USING (app_finalization_offering(finalization_id) IS NULL OR app_offering_scores_open(app_finalization_offering(finalization_id)));
--> statement-breakpoint
CREATE POLICY subject_grade_offering_lock_insert ON subject_grade AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY subject_grade_offering_lock_update ON subject_grade AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id))
WITH CHECK (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
CREATE POLICY subject_grade_offering_lock_delete ON subject_grade AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_offering_scores_open(offering_id));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grading_scheme
USING (
(grading_scheme.offering_id IS NULL AND app_host_allows_reference('teaching_assignment', grading_scheme.teaching_assignment_id))
OR (grading_scheme.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(grading_scheme.offering_id)))
)
WITH CHECK (
(grading_scheme.offering_id IS NULL AND app_host_allows_reference('teaching_assignment', grading_scheme.teaching_assignment_id))
OR (grading_scheme.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(grading_scheme.offering_id)))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.score_policy
USING (
(score_policy.offering_id IS NULL AND app_host_allows_reference('teaching_assignment', score_policy.teaching_assignment_id))
OR (score_policy.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(score_policy.offering_id)))
)
WITH CHECK (
(score_policy.offering_id IS NULL AND app_host_allows_reference('teaching_assignment', score_policy.teaching_assignment_id))
OR (score_policy.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(score_policy.offering_id)))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.subject_grade_cutoff
USING (
(subject_grade_cutoff.offering_id IS NULL AND app_host_allows_reference('subject', subject_grade_cutoff.subject_id))
OR (subject_grade_cutoff.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(subject_grade_cutoff.offering_id)))
)
WITH CHECK (
(subject_grade_cutoff.offering_id IS NULL AND app_host_allows_reference('subject', subject_grade_cutoff.subject_id))
OR (subject_grade_cutoff.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(subject_grade_cutoff.offering_id)))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_finalization
USING (
(grade_finalization.offering_id IS NULL AND app_host_allows_reference('teaching_assignment', grade_finalization.teaching_assignment_id))
OR (grade_finalization.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(grade_finalization.offering_id)))
)
WITH CHECK (
(grade_finalization.offering_id IS NULL AND app_host_allows_reference('teaching_assignment', grade_finalization.teaching_assignment_id))
OR (grade_finalization.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(grade_finalization.offering_id)))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_finalization_result
USING (
app_host_allows_reference('grade_finalization', grade_finalization_result.finalization_id)
OR (app_finalization_offering(grade_finalization_result.finalization_id) IS NOT NULL
AND app_host_allows_school(app_offering_school(app_finalization_offering(grade_finalization_result.finalization_id))))
)
WITH CHECK (
app_host_allows_reference('grade_finalization', grade_finalization_result.finalization_id)
OR (app_finalization_offering(grade_finalization_result.finalization_id) IS NOT NULL
AND app_host_allows_school(app_offering_school(app_finalization_offering(grade_finalization_result.finalization_id))))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.grade_change_log
USING (
app_host_allows_reference('score', grade_change_log.score_id)
OR (grade_change_log.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(grade_change_log.offering_id)))
)
WITH CHECK (
app_host_allows_reference('score', grade_change_log.score_id)
OR (grade_change_log.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(grade_change_log.offering_id)))
);

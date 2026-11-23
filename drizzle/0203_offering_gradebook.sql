ALTER TABLE assessment ADD COLUMN offering_id uuid REFERENCES offering(id);
--> statement-breakpoint
ALTER TABLE assessment ALTER COLUMN classroom_id DROP NOT NULL;
--> statement-breakpoint
ALTER TABLE assessment ADD COLUMN created_by_teacher_membership_id uuid REFERENCES teacher_membership(id);
--> statement-breakpoint
ALTER TABLE assessment ADD CONSTRAINT assessment_context_ck CHECK (num_nonnulls(classroom_id, offering_id) = 1);
--> statement-breakpoint
CREATE INDEX assessment_offering_idx ON assessment (offering_id) WHERE offering_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE score ADD COLUMN graded_by_teacher_membership_id uuid REFERENCES teacher_membership(id);
--> statement-breakpoint
CREATE TABLE offering_grading (
offering_id uuid PRIMARY KEY,
school_id uuid NOT NULL,
scheme jsonb,
cutoffs jsonb NOT NULL DEFAULT '[]'::jsonb,
exam_eligibility_min_pct numeric(5, 2),
incomplete_rule jsonb,
updated_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_grading_offering_fk FOREIGN KEY (offering_id, school_id) REFERENCES offering (id, school_id) ON DELETE CASCADE,
CONSTRAINT offering_grading_cutoffs_ck CHECK (jsonb_typeof(cutoffs) = 'array')
);
--> statement-breakpoint
CREATE TABLE offering_grade_override (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
student_id uuid NOT NULL REFERENCES student(id),
grade_band_id uuid NOT NULL REFERENCES grade_band(id),
reason text,
actor_account_id uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_grade_override_offering_fk FOREIGN KEY (offering_id, school_id) REFERENCES offering (id, school_id) ON DELETE CASCADE,
CONSTRAINT offering_grade_override_uq UNIQUE (offering_id, student_id)
);
--> statement-breakpoint
CREATE TABLE offering_grade_result (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
round integer NOT NULL,
student_id uuid NOT NULL REFERENCES student(id),
percent numeric(6, 2),
attendance_pct numeric(5, 2),
grade_band_id uuid REFERENCES grade_band(id),
grade_label text NOT NULL,
counts_in_gpa boolean NOT NULL DEFAULT false,
gpa_value numeric(4, 2),
credit_units numeric(4, 2),
auto_flag text,
cut_at timestamptz NOT NULL DEFAULT now(),
actor_account_id uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_grade_result_offering_fk FOREIGN KEY (offering_id, school_id) REFERENCES offering (id, school_id),
CONSTRAINT offering_grade_result_uq UNIQUE (offering_id, round, student_id),
CONSTRAINT offering_grade_result_round_ck CHECK (round IN (1, 2))
);
--> statement-breakpoint
CREATE INDEX offering_grade_result_student_idx ON offering_grade_result (student_id);
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_member_on(p_offering_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_member m
WHERE m.offering_id = p_offering_id AND m.student_id = p_student_id AND m.status <> 'waitlisted'
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_assessment_offering(p_assessment_id uuid)
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT offering_id FROM assessment WHERE id = p_assessment_id
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_scores_submitted(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM submission s
WHERE s.ref_id = p_offering_id AND s.ref_type::text = 'offering_score' AND s.status::text IN ('submitted', 'acknowledged')
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_grades_released(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT app_offering_scores_submitted(p_offering_id) AND EXISTS (
SELECT 1 FROM offering o
JOIN school sc ON sc.id = o.school_id
JOIN academic_term t ON t.id = o.academic_term_id
WHERE o.id = p_offering_id
AND (sc.grade_release_policy = 'per_subject_on_submit' OR t.grades_released_at IS NOT NULL)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_assessment_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NEW.offering_id IS NOT NULL THEN
IF NOT EXISTS (
SELECT 1 FROM offering o
JOIN teacher_membership tm ON tm.id = NEW.teacher_membership_id AND tm.school_id = o.school_id
WHERE o.id = NEW.offering_id AND o.subject_id IS NOT DISTINCT FROM NEW.subject_id
) THEN
RAISE EXCEPTION 'assessment relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END IF;
IF NOT app_valid_assessment_scope(NEW.teacher_membership_id, NEW.subject_id, NEW.classroom_id) THEN
RAISE EXCEPTION 'assessment relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_score_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE v_offering uuid;
BEGIN
v_offering := app_assessment_offering(NEW.assessment_id);
IF v_offering IS NOT NULL THEN
IF NOT app_offering_member_on(v_offering, NEW.student_id) THEN
RAISE EXCEPTION 'score relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END IF;
IF NOT app_valid_assessment_student_scope(NEW.assessment_id, NEW.student_id) THEN
RAISE EXCEPTION 'score relation scope mismatch' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE POLICY assessment_offering_staff ON assessment
TO app_rls
USING (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'read'))
WITH CHECK (offering_id IS NOT NULL AND app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY assessment_offering_write_guard ON assessment
AS RESTRICTIVE FOR UPDATE TO app_rls
USING (offering_id IS NULL OR app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY assessment_offering_delete_guard ON assessment
AS RESTRICTIVE FOR DELETE TO app_rls
USING (offering_id IS NULL OR app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY assessment_offering_portal ON assessment FOR SELECT TO app_rls
USING (
offering_id IS NOT NULL AND is_published
AND EXISTS (
SELECT 1 FROM offering_member m
WHERE m.offering_id = assessment.offering_id AND m.student_id IN (SELECT app_linked_student_ids()) AND m.status <> 'waitlisted'
)
);
--> statement-breakpoint
CREATE POLICY score_offering_staff ON score
TO app_rls
USING (app_assessment_offering(assessment_id) IS NOT NULL AND app_is_offering_staff(app_assessment_offering(assessment_id), 'read'))
WITH CHECK (
app_assessment_offering(assessment_id) IS NOT NULL
AND app_is_offering_staff(app_assessment_offering(assessment_id), 'grade')
AND app_offering_member_on(app_assessment_offering(assessment_id), student_id)
);
--> statement-breakpoint
CREATE POLICY score_offering_write_guard ON score
AS RESTRICTIVE FOR UPDATE TO app_rls
USING (app_assessment_offering(assessment_id) IS NULL OR app_is_offering_staff(app_assessment_offering(assessment_id), 'grade'));
--> statement-breakpoint
CREATE POLICY score_offering_delete_guard ON score
AS RESTRICTIVE FOR DELETE TO app_rls
USING (app_assessment_offering(assessment_id) IS NULL OR app_is_offering_staff(app_assessment_offering(assessment_id), 'grade'));
--> statement-breakpoint
CREATE POLICY score_offering_portal ON score FOR SELECT TO app_rls
USING (
student_id IN (SELECT app_linked_student_ids())
AND EXISTS (SELECT 1 FROM assessment a WHERE a.id = score.assessment_id AND a.offering_id IS NOT NULL AND a.is_published)
);
--> statement-breakpoint
ALTER TABLE offering_grading ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_grading FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_grade_override ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_grade_override FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_grade_result ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_grade_result FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON offering_grading, offering_grade_override, offering_grade_result FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_grading, offering_grade_override TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, DELETE ON offering_grade_result TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_grading, offering_grade_override, offering_grade_result TO neon_service;
--> statement-breakpoint
CREATE POLICY offering_grading_staff ON offering_grading TO app_rls
USING (app_is_offering_staff(offering_id, 'read') OR app_can_manage_offering(offering_id))
WITH CHECK (app_is_offering_staff(offering_id, 'grade'));
--> statement-breakpoint
CREATE POLICY offering_grade_override_staff ON offering_grade_override TO app_rls
USING (app_is_offering_staff(offering_id, 'read'))
WITH CHECK (app_is_offering_staff(offering_id, 'grade') AND actor_account_id = app_current_account() AND app_offering_member_on(offering_id, student_id));
--> statement-breakpoint
CREATE POLICY offering_grade_result_staff ON offering_grade_result TO app_rls
USING (app_is_offering_staff(offering_id, 'read'))
WITH CHECK (app_is_offering_staff(offering_id, 'grade') AND actor_account_id = app_current_account() AND app_offering_member_on(offering_id, student_id));
--> statement-breakpoint
CREATE POLICY offering_grade_result_delete_guard ON offering_grade_result
AS RESTRICTIVE FOR DELETE TO app_rls
USING (NOT app_offering_scores_submitted(offering_id));
--> statement-breakpoint
CREATE POLICY offering_grade_result_registrar ON offering_grade_result FOR SELECT TO app_rls
USING (app_can_manage_offering(offering_id) AND app_offering_scores_submitted(offering_id));
--> statement-breakpoint
CREATE POLICY offering_grade_result_portal ON offering_grade_result FOR SELECT TO app_rls
USING (student_id IN (SELECT app_linked_student_ids()) AND app_offering_grades_released(offering_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_grading
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_grading.school_id))
WITH CHECK (app_host_allows_school(offering_grading.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_grade_override
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_grade_override.school_id))
WITH CHECK (app_host_allows_school(offering_grade_override.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_grade_result
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_grade_result.school_id))
WITH CHECK (app_host_allows_school(offering_grade_result.school_id));
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.assessment
USING (
(assessment.offering_id IS NULL AND app_host_allows_reference('classroom', assessment.classroom_id))
OR (assessment.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(assessment.offering_id)))
)
WITH CHECK (
(assessment.offering_id IS NULL AND app_host_allows_reference('classroom', assessment.classroom_id))
OR (assessment.offering_id IS NOT NULL AND app_host_allows_school(app_offering_school(assessment.offering_id)))
);
--> statement-breakpoint
ALTER POLICY school_host_restriction ON public.score
USING (
app_host_allows_reference('assessment', score.assessment_id)
OR (app_assessment_offering(score.assessment_id) IS NOT NULL
AND app_host_allows_school(app_offering_school(app_assessment_offering(score.assessment_id))))
)
WITH CHECK (
app_host_allows_reference('assessment', score.assessment_id)
OR (app_assessment_offering(score.assessment_id) IS NOT NULL
AND app_host_allows_school(app_offering_school(app_assessment_offering(score.assessment_id))))
);
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_member_on(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_member_on(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_assessment_offering(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_assessment_offering(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_scores_submitted(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_scores_submitted(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_grades_released(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_grades_released(uuid) TO app_rls, neon_service;

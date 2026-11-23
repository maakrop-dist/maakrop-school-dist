CREATE TYPE offering_kind AS ENUM ('elective', 'club');
--> statement-breakpoint
CREATE TYPE offering_cycle_purpose AS ENUM ('new', 'renewal', 'supplementary');
--> statement-breakpoint
CREATE TYPE offering_cycle_status AS ENUM ('draft', 'published', 'closed', 'archived');
--> statement-breakpoint
CREATE TYPE offering_proposer_policy AS ENUM ('teacher', 'student', 'teacher_and_student');
--> statement-breakpoint
CREATE TYPE offering_advisor_confirmation AS ENUM ('required_before_submit', 'not_required', 'assigned_by_school');
--> statement-breakpoint
CREATE TYPE offering_proposal_status AS ENUM (
'draft', 'awaiting_advisor', 'submitted', 'under_review', 'changes_requested', 'rejected', 'approved', 'withdrawn'
);
--> statement-breakpoint
CREATE TYPE offering_proposer_kind AS ENUM ('teacher', 'student', 'school');
--> statement-breakpoint
CREATE TYPE offering_staff_role AS ENUM ('lead_teacher', 'co_teacher', 'assistant', 'advisor', 'co_advisor', 'teacher');
--> statement-breakpoint
CREATE TYPE offering_invite_status AS ENUM ('not_required', 'pending', 'accepted', 'declined', 'revoked');
--> statement-breakpoint
CREATE TYPE offering_proposal_action AS ENUM (
'created', 'submitted', 'recalled', 'advisor_invited', 'advisor_accepted', 'advisor_declined', 'review_started',
'changes_requested', 'resubmitted', 'approved', 'rejected', 'withdrawn', 'reopened', 'comment'
);
--> statement-breakpoint
CREATE TYPE offering_note_visibility AS ENUM ('proposer', 'reviewers');
--> statement-breakpoint
CREATE TYPE offering_status AS ENUM ('preparing', 'published', 'active', 'completed', 'cancelled', 'archived');
--> statement-breakpoint
CREATE TYPE offering_evaluation_mode AS ENUM ('graded', 'pass_fail');
--> statement-breakpoint
CREATE TYPE offering_lineage_kind AS ENUM ('renewal', 'continuation');
--> statement-breakpoint
CREATE TYPE offering_eligibility_kind AS ENUM (
'education_level', 'grade', 'grade_range', 'classroom', 'cohort', 'student_include', 'student_exclude'
);
--> statement-breakpoint
CREATE TYPE school_capability AS ENUM ('offering.review', 'offering.manage');
--> statement-breakpoint
CREATE TABLE school_capability_grant (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
teacher_membership_id uuid REFERENCES teacher_membership(id),
registrar_membership_id uuid REFERENCES registrar_membership(id),
capability school_capability NOT NULL,
offering_kind offering_kind,
learning_area text,
note text,
granted_by uuid NOT NULL REFERENCES account(id),
granted_at timestamptz NOT NULL DEFAULT now(),
revoked_at timestamptz,
revoked_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT school_capability_grant_holder_ck CHECK (num_nonnulls(teacher_membership_id, registrar_membership_id) = 1)
);
--> statement-breakpoint
CREATE INDEX school_capability_grant_school_idx ON school_capability_grant (school_id, capability);
--> statement-breakpoint
CREATE INDEX school_capability_grant_teacher_idx ON school_capability_grant (teacher_membership_id);
--> statement-breakpoint
CREATE UNIQUE INDEX school_capability_grant_active_uq
ON school_capability_grant (school_id, teacher_membership_id, registrar_membership_id, capability, offering_kind)
NULLS NOT DISTINCT
WHERE revoked_at IS NULL;
--> statement-breakpoint
CREATE TABLE offering_cycle (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
kind offering_kind NOT NULL,
purpose offering_cycle_purpose NOT NULL DEFAULT 'new',
name text NOT NULL,
description text,
proposal_opens_at timestamptz NOT NULL,
proposal_closes_at timestamptz NOT NULL,
review_closes_at timestamptz,
announce_at timestamptz,
status offering_cycle_status NOT NULL DEFAULT 'draft',
proposer_policy offering_proposer_policy NOT NULL DEFAULT 'teacher',
advisor_confirmation offering_advisor_confirmation NOT NULL DEFAULT 'required_before_submit',
approval_policy jsonb NOT NULL DEFAULT '{"mode":"single_reviewer"}'::jsonb,
renewal_auto_approve boolean NOT NULL DEFAULT false,
requirements_text text,
extra_fields jsonb NOT NULL DEFAULT '[]'::jsonb,
created_by uuid NOT NULL REFERENCES account(id),
updated_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_cycle_scope_uq UNIQUE (id, school_id, academic_term_id),
CONSTRAINT offering_cycle_window_ck CHECK (proposal_closes_at > proposal_opens_at),
CONSTRAINT offering_cycle_review_ck CHECK (review_closes_at IS NULL OR review_closes_at >= proposal_closes_at),
CONSTRAINT offering_cycle_extra_fields_ck CHECK (jsonb_typeof(extra_fields) = 'array' AND jsonb_array_length(extra_fields) <= 20)
);
--> statement-breakpoint
CREATE INDEX offering_cycle_term_idx ON offering_cycle (school_id, academic_term_id, kind, status);
--> statement-breakpoint
CREATE TABLE offering_proposal (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL,
academic_term_id uuid NOT NULL,
cycle_id uuid NOT NULL,
kind offering_kind NOT NULL,
status offering_proposal_status NOT NULL DEFAULT 'draft',
proposer_kind offering_proposer_kind NOT NULL,
proposer_account_id uuid NOT NULL REFERENCES account(id),
proposer_teacher_membership_id uuid REFERENCES teacher_membership(id),
proposer_student_id uuid REFERENCES student(id),
title text NOT NULL,
code text,
description text,
objectives text,
activity_plan text,
assessment_plan text,
periods_per_week integer,
capacity_min integer,
capacity_max integer,
credit_units numeric(4, 2),
evaluation_mode offering_evaluation_mode,
preferred_room_id uuid REFERENCES room(id),
preferred_room_type room_type,
resource_needs text,
equipment_notes text,
schedule_preference jsonb,
eligibility_draft jsonb NOT NULL DEFAULT '[]'::jsonb,
extra_answers jsonb NOT NULL DEFAULT '{}'::jsonb,
revision_no integer NOT NULL DEFAULT 0,
last_submitted_at timestamptz,
resubmit_due_at timestamptz,
decided_at timestamptz,
decided_by_account_id uuid REFERENCES account(id),
decision_capability text,
renewed_from_offering_id uuid,
lineage_kind offering_lineage_kind,
approved_offering_id uuid,
lock_version integer NOT NULL DEFAULT 0,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_proposal_cycle_scope_fk FOREIGN KEY (cycle_id, school_id, academic_term_id)
REFERENCES offering_cycle (id, school_id, academic_term_id),
CONSTRAINT offering_proposal_school_uq UNIQUE (id, school_id),
CONSTRAINT offering_proposal_proposer_ck CHECK (
(proposer_kind = 'teacher' AND proposer_teacher_membership_id IS NOT NULL AND proposer_student_id IS NULL)
OR (proposer_kind = 'student' AND proposer_student_id IS NOT NULL AND proposer_teacher_membership_id IS NULL)
OR (proposer_kind = 'school' AND proposer_student_id IS NULL AND proposer_teacher_membership_id IS NULL)
),
CONSTRAINT offering_proposal_numbers_ck CHECK (
(periods_per_week IS NULL OR periods_per_week BETWEEN 0 AND 40)
AND (capacity_min IS NULL OR capacity_min >= 0)
AND (capacity_max IS NULL OR capacity_max >= 1)
AND (capacity_min IS NULL OR capacity_max IS NULL OR capacity_min <= capacity_max)
AND (credit_units IS NULL OR credit_units >= 0)
),
CONSTRAINT offering_proposal_approved_ck CHECK ((status = 'approved') = (approved_offering_id IS NOT NULL)),
CONSTRAINT offering_proposal_lineage_ck CHECK ((renewed_from_offering_id IS NULL) = (lineage_kind IS NULL)),
CONSTRAINT offering_proposal_revision_ck CHECK (revision_no >= 0 AND (status IN ('draft', 'withdrawn') OR revision_no >= 1))
);
--> statement-breakpoint
CREATE INDEX offering_proposal_cycle_idx ON offering_proposal (school_id, cycle_id, status);
--> statement-breakpoint
CREATE INDEX offering_proposal_proposer_idx ON offering_proposal (proposer_account_id, status);
--> statement-breakpoint
CREATE INDEX offering_proposal_student_idx ON offering_proposal (proposer_student_id);
--> statement-breakpoint
CREATE TABLE offering (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
kind offering_kind NOT NULL,
status offering_status NOT NULL DEFAULT 'preparing',
proposal_id uuid NOT NULL,
source_revision_no integer NOT NULL,
title text NOT NULL,
code text,
description text,
objectives text,
activity_plan text,
assessment_plan text,
subject_id uuid REFERENCES subject(id),
periods_per_week integer NOT NULL,
capacity_min integer,
capacity_max integer,
enrolled_count integer NOT NULL DEFAULT 0,
waitlist_count integer NOT NULL DEFAULT 0,
waitlist_enabled boolean NOT NULL DEFAULT false,
waitlist_max integer,
counts_toward_quota boolean NOT NULL DEFAULT true,
evaluation_mode offering_evaluation_mode NOT NULL,
grade_scale_id uuid REFERENCES grade_scale(id),
attendance_min_pct numeric(5, 2),
room_id uuid REFERENCES room(id),
location_text text,
bell_template_id uuid REFERENCES bell_template(id),
renewed_from_offering_id uuid,
lineage_kind offering_lineage_kind,
roster_locked_at timestamptz,
activated_at timestamptz,
completed_at timestamptz,
cancelled_at timestamptz,
cancel_reason text,
created_by uuid NOT NULL REFERENCES account(id),
updated_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_scope_uq UNIQUE (id, school_id, academic_term_id),
CONSTRAINT offering_school_uq UNIQUE (id, school_id),
CONSTRAINT offering_proposal_fk FOREIGN KEY (proposal_id, school_id) REFERENCES offering_proposal (id, school_id),
CONSTRAINT offering_renewed_from_fk FOREIGN KEY (renewed_from_offering_id) REFERENCES offering (id),
CONSTRAINT offering_ppw_ck CHECK (periods_per_week BETWEEN 0 AND 40),
CONSTRAINT offering_capacity_ck CHECK (
(capacity_min IS NULL OR capacity_min >= 0)
AND (capacity_max IS NULL OR capacity_max >= 1)
AND (capacity_min IS NULL OR capacity_max IS NULL OR capacity_min <= capacity_max)
),
CONSTRAINT offering_enrolled_ck CHECK (
enrolled_count >= 0 AND waitlist_count >= 0 AND (capacity_max IS NULL OR enrolled_count <= capacity_max)
),
CONSTRAINT offering_waitlist_ck CHECK (waitlist_max IS NULL OR waitlist_max >= 1),
CONSTRAINT offering_attendance_pct_ck CHECK (attendance_min_pct IS NULL OR attendance_min_pct BETWEEN 0 AND 100),
CONSTRAINT offering_elective_subject_ck CHECK (
kind <> 'elective' OR status IN ('preparing', 'cancelled') OR subject_id IS NOT NULL
),
CONSTRAINT offering_lineage_ck CHECK (
(renewed_from_offering_id IS NULL) = (lineage_kind IS NULL)
AND (renewed_from_offering_id IS NULL OR renewed_from_offering_id <> id)
)
);
--> statement-breakpoint
CREATE INDEX offering_term_idx ON offering (school_id, academic_term_id, kind, status);
--> statement-breakpoint
CREATE INDEX offering_proposal_idx ON offering (proposal_id);
--> statement-breakpoint
ALTER TABLE offering_proposal
ADD CONSTRAINT offering_proposal_renewed_from_fk FOREIGN KEY (renewed_from_offering_id) REFERENCES offering (id);
--> statement-breakpoint
ALTER TABLE offering_proposal
ADD CONSTRAINT offering_proposal_approved_offering_fk FOREIGN KEY (approved_offering_id) REFERENCES offering (id);
--> statement-breakpoint
CREATE TABLE offering_proposal_staff (
id uuid PRIMARY KEY DEFAULT uuidv7(),
proposal_id uuid NOT NULL,
school_id uuid NOT NULL,
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
role offering_staff_role NOT NULL,
is_primary boolean NOT NULL DEFAULT false,
invite_status offering_invite_status NOT NULL DEFAULT 'pending',
invited_at timestamptz,
responded_at timestamptz,
response_note text,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_proposal_staff_proposal_fk FOREIGN KEY (proposal_id, school_id)
REFERENCES offering_proposal (id, school_id) ON DELETE CASCADE,
CONSTRAINT offering_proposal_staff_uq UNIQUE (proposal_id, teacher_membership_id)
);
--> statement-breakpoint
CREATE UNIQUE INDEX offering_proposal_staff_primary_uq ON offering_proposal_staff (proposal_id) WHERE is_primary;
--> statement-breakpoint
CREATE INDEX offering_proposal_staff_teacher_idx ON offering_proposal_staff (teacher_membership_id, invite_status);
--> statement-breakpoint
CREATE TABLE offering_proposal_revision (
id uuid PRIMARY KEY DEFAULT uuidv7(),
proposal_id uuid NOT NULL,
school_id uuid NOT NULL,
revision_no integer NOT NULL,
snapshot jsonb NOT NULL,
submitted_by_account_id uuid NOT NULL REFERENCES account(id),
submitted_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_proposal_revision_proposal_fk FOREIGN KEY (proposal_id, school_id)
REFERENCES offering_proposal (id, school_id),
CONSTRAINT offering_proposal_revision_uq UNIQUE (proposal_id, revision_no),
CONSTRAINT offering_proposal_revision_no_ck CHECK (revision_no >= 1)
);
--> statement-breakpoint
CREATE TABLE offering_proposal_event (
id uuid PRIMARY KEY DEFAULT uuidv7(),
proposal_id uuid NOT NULL,
school_id uuid NOT NULL,
revision_no integer NOT NULL,
action offering_proposal_action NOT NULL,
from_status offering_proposal_status,
to_status offering_proposal_status,
actor_account_id uuid NOT NULL REFERENCES account(id),
actor_capability text NOT NULL,
note text,
visibility offering_note_visibility NOT NULL DEFAULT 'proposer',
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_proposal_event_proposal_fk FOREIGN KEY (proposal_id, school_id)
REFERENCES offering_proposal (id, school_id)
);
--> statement-breakpoint
CREATE INDEX offering_proposal_event_proposal_idx ON offering_proposal_event (proposal_id, created_at);
--> statement-breakpoint
CREATE TABLE offering_staff (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
role offering_staff_role NOT NULL,
is_primary boolean NOT NULL DEFAULT false,
can_take_attendance boolean NOT NULL DEFAULT true,
can_grade boolean NOT NULL DEFAULT true,
counts_for_schedule boolean NOT NULL DEFAULT true,
assigned_by uuid REFERENCES account(id),
assigned_at timestamptz NOT NULL DEFAULT now(),
removed_at timestamptz,
removed_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_staff_offering_fk FOREIGN KEY (offering_id, school_id) REFERENCES offering (id, school_id)
);
--> statement-breakpoint
CREATE UNIQUE INDEX offering_staff_active_uq ON offering_staff (offering_id, teacher_membership_id) WHERE removed_at IS NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX offering_staff_primary_uq ON offering_staff (offering_id) WHERE is_primary AND removed_at IS NULL;
--> statement-breakpoint
CREATE INDEX offering_staff_teacher_idx ON offering_staff (teacher_membership_id);
--> statement-breakpoint
CREATE TABLE offering_eligibility_rule (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
kind offering_eligibility_kind NOT NULL,
education_level education_level,
grade_from integer,
grade_to integer,
classroom_id uuid REFERENCES classroom(id),
cohort_id uuid REFERENCES cohort_classroom(id),
student_id uuid REFERENCES student(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_eligibility_offering_fk FOREIGN KEY (offering_id, school_id)
REFERENCES offering (id, school_id) ON DELETE CASCADE,
CONSTRAINT offering_eligibility_shape_ck CHECK (
CASE kind
WHEN 'education_level' THEN education_level IS NOT NULL AND num_nonnulls(grade_from, grade_to, classroom_id, cohort_id, student_id) = 0
WHEN 'grade' THEN education_level IS NOT NULL AND grade_from IS NOT NULL AND grade_to = grade_from AND num_nonnulls(classroom_id, cohort_id, student_id) = 0
WHEN 'grade_range' THEN education_level IS NOT NULL AND grade_from IS NOT NULL AND grade_to >= grade_from AND num_nonnulls(classroom_id, cohort_id, student_id) = 0
WHEN 'classroom' THEN classroom_id IS NOT NULL AND num_nonnulls(education_level, grade_from, grade_to, cohort_id, student_id) = 0
WHEN 'cohort' THEN cohort_id IS NOT NULL AND num_nonnulls(education_level, grade_from, grade_to, classroom_id, student_id) = 0
ELSE student_id IS NOT NULL AND num_nonnulls(education_level, grade_from, grade_to, classroom_id, cohort_id) = 0
END
)
);
--> statement-breakpoint
CREATE INDEX offering_eligibility_offering_idx ON offering_eligibility_rule (offering_id, kind);
--> statement-breakpoint
CREATE UNIQUE INDEX offering_eligibility_rule_uq
ON offering_eligibility_rule (offering_id, kind, education_level, grade_from, grade_to, classroom_id, cohort_id, student_id)
NULLS NOT DISTINCT;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_has_school_capability(p_school_id uuid, p_capability text, p_kind text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT p_school_id IS NOT NULL AND app_host_allows_school(p_school_id) AND (
EXISTS (
SELECT 1 FROM registrar_membership rm
WHERE rm.school_id = p_school_id AND rm.account_id = app_current_account() AND rm.status = 'active'
)
OR EXISTS (
SELECT 1
FROM school_capability_grant g
JOIN teacher_membership tm ON tm.id = g.teacher_membership_id
WHERE g.school_id = p_school_id
AND tm.school_id = p_school_id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
AND g.revoked_at IS NULL
AND g.capability::text = p_capability
AND (g.offering_kind IS NULL OR g.offering_kind::text = p_kind)
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_student_self_ids()
RETURNS SETOF uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT sa.student_id
FROM student_account sa
JOIN student st ON st.id = sa.student_id
WHERE sa.account_id = app_current_account()
AND st.school_id IS NOT NULL
AND app_host_allows_school(st.school_id)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_is_school_student_self(p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM student st WHERE st.id IN (SELECT app_student_self_ids()) AND st.school_id = p_school_id
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_is_school_linked_student(p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM student st WHERE st.id IN (SELECT app_linked_student_ids()) AND st.school_id = p_school_id
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_teacher_membership_in_school(p_membership_id uuid, p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM teacher_membership tm
WHERE tm.id = p_membership_id AND tm.school_id = p_school_id AND tm.status = 'active'
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_cycle_accepting(p_cycle_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_cycle c
WHERE c.id = p_cycle_id
AND c.status = 'published'
AND now() >= c.proposal_opens_at
AND now() < c.proposal_closes_at
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_cycle_allows_proposer(p_cycle_id uuid, p_kind text, p_proposer_kind text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT app_offering_cycle_accepting(p_cycle_id) AND EXISTS (
SELECT 1 FROM offering_cycle c
WHERE c.id = p_cycle_id
AND c.kind::text = p_kind
AND (
(p_proposer_kind = 'teacher' AND c.proposer_policy IN ('teacher', 'teacher_and_student'))
OR (p_proposer_kind = 'student' AND c.kind = 'club' AND c.proposer_policy IN ('student', 'teacher_and_student'))
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_is_offering_proposal_staff(p_proposal_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_proposal_staff s
WHERE s.proposal_id = p_proposal_id
AND s.invite_status <> 'revoked'
AND s.teacher_membership_id IN (SELECT app_teacher_membership_ids())
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_read_offering_proposal(p_proposal_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_proposal p
WHERE p.id = p_proposal_id
AND app_host_allows_school(p.school_id)
AND (
p.proposer_account_id = app_current_account()
OR app_is_offering_proposal_staff(p.id)
OR p.proposer_student_id IN (SELECT app_linked_student_ids())
OR (
p.status NOT IN ('draft', 'awaiting_advisor')
AND (
app_has_school_capability(p.school_id, 'offering.review', p.kind::text)
OR app_has_school_capability(p.school_id, 'offering.manage', p.kind::text)
)
)
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_edit_offering_proposal(p_proposal_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_proposal p
WHERE p.id = p_proposal_id
AND app_host_allows_school(p.school_id)
AND (
p.proposer_account_id = app_current_account()
OR app_is_offering_proposal_staff(p.id)
OR app_has_school_capability(p.school_id, 'offering.review', p.kind::text)
OR app_has_school_capability(p.school_id, 'offering.manage', p.kind::text)
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_review_offering_proposal(p_proposal_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_proposal p
WHERE p.id = p_proposal_id
AND (
app_has_school_capability(p.school_id, 'offering.review', p.kind::text)
OR app_has_school_capability(p.school_id, 'offering.manage', p.kind::text)
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_is_offering_staff(p_offering_id uuid, p_need text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering_staff s
WHERE s.offering_id = p_offering_id
AND s.removed_at IS NULL
AND s.teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND (
p_need = 'read'
OR (p_need = 'attendance' AND s.can_take_attendance)
OR (p_need = 'grade' AND s.can_grade)
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_read_offering(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering o
WHERE o.id = p_offering_id
AND app_host_allows_school(o.school_id)
AND (
app_has_school_capability(o.school_id, 'offering.manage', o.kind::text)
OR app_has_school_capability(o.school_id, 'offering.review', o.kind::text)
OR app_is_offering_staff(o.id, 'read')
OR (
o.status IN ('published', 'active', 'completed')
AND (
o.school_id IN (SELECT app_teacher_school_ids())
OR app_is_school_linked_student(o.school_id)
)
)
)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_can_manage_offering(p_offering_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1 FROM offering o
WHERE o.id = p_offering_id AND app_has_school_capability(o.school_id, 'offering.manage', o.kind::text)
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_append_only()
RETURNS trigger LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
RAISE EXCEPTION 'offering history is append-only (%)', TG_TABLE_NAME USING ERRCODE = 'check_violation';
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_proposal_revision_append_only
BEFORE UPDATE OR DELETE ON offering_proposal_revision
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_append_only();
--> statement-breakpoint
CREATE TRIGGER offering_proposal_event_append_only
BEFORE UPDATE OR DELETE ON offering_proposal_event
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_append_only();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_proposal_write()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
v_app boolean := session_user = 'app_rls';
v_proposer boolean;
v_staff boolean;
v_reviewer boolean;
v_manager boolean;
v_cycle offering_cycle%ROWTYPE;
v_pending boolean;
v_editable_changed boolean;
v_pair text;
BEGIN
SELECT * INTO v_cycle FROM offering_cycle WHERE id = NEW.cycle_id;
IF v_cycle.id IS NULL OR v_cycle.kind <> NEW.kind THEN
RAISE EXCEPTION 'offering_proposal_cycle_mismatch' USING ERRCODE = 'check_violation';
END IF;
v_proposer := NEW.proposer_account_id = app_current_account();
v_reviewer := app_has_school_capability(NEW.school_id, 'offering.review', NEW.kind::text);
v_manager := app_has_school_capability(NEW.school_id, 'offering.manage', NEW.kind::text);
IF TG_OP = 'INSERT' THEN
IF NEW.status <> 'draft' OR NEW.revision_no <> 0 OR NEW.approved_offering_id IS NOT NULL
OR NEW.decided_at IS NOT NULL OR NEW.decided_by_account_id IS NOT NULL THEN
RAISE EXCEPTION 'offering_proposal_insert_must_be_draft' USING ERRCODE = 'check_violation';
END IF;
IF v_app AND NOT v_proposer THEN
RAISE EXCEPTION 'offering_proposal_proposer_must_be_actor' USING ERRCODE = 'insufficient_privilege';
END IF;
IF v_app AND NEW.proposer_kind = 'school' AND NOT v_manager THEN
RAISE EXCEPTION 'offering_proposal_school_requires_manager' USING ERRCODE = 'insufficient_privilege';
END IF;
NEW.lock_version := 0;
RETURN NEW;
END IF;
IF NEW.school_id IS DISTINCT FROM OLD.school_id OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id
OR NEW.cycle_id IS DISTINCT FROM OLD.cycle_id OR NEW.kind IS DISTINCT FROM OLD.kind
OR NEW.proposer_kind IS DISTINCT FROM OLD.proposer_kind
OR NEW.proposer_account_id IS DISTINCT FROM OLD.proposer_account_id
OR NEW.proposer_teacher_membership_id IS DISTINCT FROM OLD.proposer_teacher_membership_id
OR NEW.proposer_student_id IS DISTINCT FROM OLD.proposer_student_id
OR NEW.renewed_from_offering_id IS DISTINCT FROM OLD.renewed_from_offering_id
OR NEW.lineage_kind IS DISTINCT FROM OLD.lineage_kind
OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
RAISE EXCEPTION 'offering_proposal_identity_immutable' USING ERRCODE = 'check_violation';
END IF;
v_staff := app_is_offering_proposal_staff(NEW.id);
v_pending := EXISTS (
SELECT 1 FROM offering_proposal_staff s WHERE s.proposal_id = NEW.id AND s.invite_status = 'pending'
);
v_editable_changed :=
(to_jsonb(NEW) - ARRAY['status', 'revision_no', 'last_submitted_at', 'resubmit_due_at', 'decided_at',
'decided_by_account_id', 'decision_capability', 'approved_offering_id', 'lock_version', 'updated_at'])
IS DISTINCT FROM
(to_jsonb(OLD) - ARRAY['status', 'revision_no', 'last_submitted_at', 'resubmit_due_at', 'decided_at',
'decided_by_account_id', 'decision_capability', 'approved_offering_id', 'lock_version', 'updated_at']);
IF v_editable_changed THEN
IF OLD.status NOT IN ('draft', 'changes_requested') THEN
RAISE EXCEPTION 'offering_proposal_not_editable' USING ERRCODE = 'check_violation';
END IF;
IF v_app AND NOT (v_proposer OR (NEW.proposer_kind = 'school' AND v_manager)) THEN
RAISE EXCEPTION 'offering_proposal_edit_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
END IF;
IF NEW.status IS DISTINCT FROM OLD.status THEN
v_pair := OLD.status::text || '>' || NEW.status::text;
CASE
WHEN v_pair IN ('draft>awaiting_advisor', 'draft>submitted', 'changes_requested>submitted',
'changes_requested>awaiting_advisor') THEN
IF v_app AND NOT (v_proposer OR (NEW.proposer_kind = 'school' AND v_manager)) THEN
RAISE EXCEPTION 'offering_proposal_submit_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
IF OLD.status = 'draft' AND NEW.proposer_kind <> 'school' AND NOT app_offering_cycle_accepting(NEW.cycle_id) THEN
RAISE EXCEPTION 'offering_cycle_not_accepting' USING ERRCODE = 'check_violation';
END IF;
IF OLD.status = 'changes_requested' AND NOT app_offering_cycle_accepting(NEW.cycle_id)
AND now() >= COALESCE(OLD.resubmit_due_at, v_cycle.review_closes_at, v_cycle.proposal_closes_at) THEN
RAISE EXCEPTION 'offering_resubmit_closed' USING ERRCODE = 'check_violation';
END IF;
IF NEW.status = 'submitted' AND v_pending AND v_cycle.advisor_confirmation = 'required_before_submit' THEN
RAISE EXCEPTION 'offering_staff_confirmation_pending' USING ERRCODE = 'check_violation';
END IF;
IF NEW.status = 'awaiting_advisor' AND NOT v_pending THEN
RAISE EXCEPTION 'offering_no_pending_invites' USING ERRCODE = 'check_violation';
END IF;
NEW.revision_no := OLD.revision_no + 1;
NEW.last_submitted_at := now();
WHEN v_pair = 'awaiting_advisor>submitted' THEN
IF v_app AND NOT (v_proposer OR v_staff OR v_manager) THEN
RAISE EXCEPTION 'offering_proposal_submit_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
IF v_pending THEN
RAISE EXCEPTION 'offering_staff_confirmation_pending' USING ERRCODE = 'check_violation';
END IF;
WHEN v_pair = 'awaiting_advisor>draft' THEN
IF v_app AND NOT (v_proposer OR v_staff) THEN
RAISE EXCEPTION 'offering_proposal_recall_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
WHEN v_pair = 'submitted>draft' THEN
IF v_app AND NOT v_proposer THEN
RAISE EXCEPTION 'offering_proposal_recall_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
WHEN v_pair = 'submitted>under_review' THEN
IF v_app AND NOT v_reviewer THEN
RAISE EXCEPTION 'offering_proposal_review_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
WHEN v_pair IN ('submitted>changes_requested', 'submitted>rejected', 'submitted>approved',
'under_review>changes_requested', 'under_review>rejected', 'under_review>approved') THEN
IF v_app AND NOT v_reviewer THEN
RAISE EXCEPTION 'offering_proposal_review_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
NEW.decided_at := now();
NEW.decided_by_account_id := COALESCE(app_current_account(), NEW.decided_by_account_id);
IF v_app THEN
NEW.decision_capability := CASE
WHEN app_can_manage_school(NEW.school_id) THEN 'registrar'
ELSE 'grant:offering.review'
END;
END IF;
IF NEW.status = 'approved' AND NOT EXISTS (
SELECT 1 FROM offering o
WHERE o.id = NEW.approved_offering_id AND o.proposal_id = NEW.id AND o.school_id = NEW.school_id
AND o.kind = NEW.kind AND o.lineage_kind IS NOT DISTINCT FROM NEW.lineage_kind
) THEN
RAISE EXCEPTION 'offering_approval_requires_offering' USING ERRCODE = 'check_violation';
END IF;
WHEN v_pair IN ('draft>withdrawn', 'awaiting_advisor>withdrawn', 'submitted>withdrawn',
'under_review>withdrawn', 'changes_requested>withdrawn') THEN
IF v_app AND NOT (v_proposer OR v_manager) THEN
RAISE EXCEPTION 'offering_proposal_withdraw_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
WHEN v_pair = 'rejected>changes_requested' THEN
IF v_app AND NOT v_manager THEN
RAISE EXCEPTION 'offering_proposal_reopen_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
ELSE
RAISE EXCEPTION 'offering_proposal_invalid_transition %', v_pair USING ERRCODE = 'check_violation';
END CASE;
ELSE
IF NEW.revision_no IS DISTINCT FROM OLD.revision_no
OR NEW.decided_at IS DISTINCT FROM OLD.decided_at
OR NEW.decided_by_account_id IS DISTINCT FROM OLD.decided_by_account_id
OR NEW.decision_capability IS DISTINCT FROM OLD.decision_capability
OR NEW.approved_offering_id IS DISTINCT FROM OLD.approved_offering_id
OR NEW.last_submitted_at IS DISTINCT FROM OLD.last_submitted_at THEN
RAISE EXCEPTION 'offering_proposal_decision_immutable' USING ERRCODE = 'check_violation';
END IF;
END IF;
IF NEW.resubmit_due_at IS DISTINCT FROM OLD.resubmit_due_at AND v_app AND NOT v_reviewer THEN
RAISE EXCEPTION 'offering_proposal_review_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
NEW.lock_version := OLD.lock_version + 1;
NEW.updated_at := now();
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_proposal_write_guard
BEFORE INSERT OR UPDATE ON offering_proposal
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_proposal_write();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_assert_offering_proposal_revision()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF NEW.revision_no > 0 AND NOT EXISTS (
SELECT 1 FROM offering_proposal_revision r WHERE r.proposal_id = NEW.id AND r.revision_no = NEW.revision_no
) THEN
RAISE EXCEPTION 'offering_proposal_revision_snapshot_missing' USING ERRCODE = 'check_violation';
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER offering_proposal_revision_integrity_ck
AFTER INSERT OR UPDATE ON offering_proposal
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_offering_proposal_revision();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_proposal_staff_write()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
v_app boolean := session_user = 'app_rls';
v_row offering_proposal_staff%ROWTYPE;
v_proposal offering_proposal%ROWTYPE;
v_owner boolean;
v_invitee boolean;
BEGIN
IF TG_OP = 'DELETE' THEN v_row := OLD; ELSE v_row := NEW; END IF;
SELECT * INTO v_proposal FROM offering_proposal WHERE id = v_row.proposal_id;
IF v_proposal.id IS NULL THEN
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF; -- cascade from parent
RAISE EXCEPTION 'offering_proposal_missing' USING ERRCODE = 'foreign_key_violation';
END IF;
v_owner := v_proposal.proposer_account_id = app_current_account()
OR app_has_school_capability(v_proposal.school_id, 'offering.manage', v_proposal.kind::text);
v_invitee := v_row.teacher_membership_id IN (SELECT app_teacher_membership_ids());
IF TG_OP <> 'DELETE' AND NOT app_teacher_membership_in_school(NEW.teacher_membership_id, NEW.school_id) THEN
RAISE EXCEPTION 'offering_staff_not_school_teacher' USING ERRCODE = 'check_violation';
END IF;
IF TG_OP = 'UPDATE'
AND NEW.invite_status IS DISTINCT FROM OLD.invite_status
AND OLD.invite_status = 'pending' AND NEW.invite_status IN ('accepted', 'declined')
AND (to_jsonb(NEW) - ARRAY['invite_status', 'responded_at', 'response_note', 'updated_at'])
= (to_jsonb(OLD) - ARRAY['invite_status', 'responded_at', 'response_note', 'updated_at']) THEN
IF v_app AND NOT v_invitee THEN
RAISE EXCEPTION 'offering_invite_answer_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
NEW.responded_at := now();
RETURN NEW;
END IF;
IF v_proposal.status NOT IN ('draft', 'changes_requested', 'awaiting_advisor') THEN
RAISE EXCEPTION 'offering_proposal_not_editable' USING ERRCODE = 'check_violation';
END IF;
IF v_app AND NOT v_owner THEN
RAISE EXCEPTION 'offering_staff_edit_forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
IF TG_OP <> 'DELETE' AND NEW.invite_status = 'not_required' AND v_app AND NOT v_invitee THEN
RAISE EXCEPTION 'offering_invite_cannot_be_waived' USING ERRCODE = 'check_violation';
END IF;
IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_proposal_staff_write_guard
BEFORE INSERT OR UPDATE OR DELETE ON offering_proposal_staff
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_proposal_staff_write();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_write()
RETURNS trigger LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE
v_pair text;
BEGIN
IF TG_OP = 'INSERT' THEN
IF NEW.status <> 'preparing' OR NEW.enrolled_count <> 0 OR NEW.waitlist_count <> 0 THEN
RAISE EXCEPTION 'offering_insert_must_be_preparing' USING ERRCODE = 'check_violation';
END IF;
RETURN NEW;
END IF;
IF NEW.school_id IS DISTINCT FROM OLD.school_id OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id
OR NEW.kind IS DISTINCT FROM OLD.kind OR NEW.proposal_id IS DISTINCT FROM OLD.proposal_id
OR NEW.renewed_from_offering_id IS DISTINCT FROM OLD.renewed_from_offering_id
OR NEW.lineage_kind IS DISTINCT FROM OLD.lineage_kind THEN
RAISE EXCEPTION 'offering_identity_immutable' USING ERRCODE = 'check_violation';
END IF;
IF NEW.status IS DISTINCT FROM OLD.status THEN
v_pair := OLD.status::text || '>' || NEW.status::text;
IF v_pair NOT IN ('preparing>published', 'preparing>cancelled', 'published>preparing', 'published>active',
'published>cancelled', 'active>completed', 'completed>archived', 'cancelled>archived') THEN
RAISE EXCEPTION 'offering_invalid_transition %', v_pair USING ERRCODE = 'check_violation';
END IF;
IF NEW.status = 'active' THEN NEW.activated_at := COALESCE(NEW.activated_at, now()); END IF;
IF NEW.status = 'completed' THEN NEW.completed_at := COALESCE(NEW.completed_at, now()); END IF;
IF NEW.status = 'cancelled' THEN NEW.cancelled_at := COALESCE(NEW.cancelled_at, now()); END IF;
END IF;
NEW.updated_at := now();
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_write_guard
BEFORE INSERT OR UPDATE ON offering
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_write();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_assert_offering_origin()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM offering_proposal p
WHERE p.id = NEW.proposal_id
AND p.school_id = NEW.school_id
AND p.kind = NEW.kind
AND p.status = 'approved'
AND (
p.approved_offering_id = NEW.id
OR (NEW.lineage_kind = 'continuation' AND p.approved_offering_id IS NOT NULL)
)
) THEN
RAISE EXCEPTION 'offering_requires_approved_proposal' USING ERRCODE = 'check_violation';
END IF;
IF NEW.lineage_kind = 'continuation' AND NOT EXISTS (
SELECT 1 FROM offering prev
JOIN academic_term prev_term ON prev_term.id = prev.academic_term_id
JOIN academic_term this_term ON this_term.id = NEW.academic_term_id
WHERE prev.id = NEW.renewed_from_offering_id
AND prev.school_id = NEW.school_id
AND prev.kind = NEW.kind
AND prev.proposal_id = NEW.proposal_id
AND prev_term.year = this_term.year
AND prev.academic_term_id <> NEW.academic_term_id
) THEN
RAISE EXCEPTION 'offering_continuation_scope_invalid' USING ERRCODE = 'check_violation';
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE CONSTRAINT TRIGGER offering_origin_integrity_ck
AFTER INSERT ON offering
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION app_assert_offering_origin();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_child_scope()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF TG_TABLE_NAME = 'offering_staff' THEN
IF NOT EXISTS (
SELECT 1 FROM teacher_membership tm WHERE tm.id = NEW.teacher_membership_id AND tm.school_id = NEW.school_id
) THEN
RAISE EXCEPTION 'offering_staff_not_school_teacher' USING ERRCODE = 'check_violation';
END IF;
ELSIF TG_TABLE_NAME = 'offering_eligibility_rule' THEN
IF NEW.classroom_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM classroom c JOIN offering o ON o.id = NEW.offering_id
WHERE c.id = NEW.classroom_id AND c.school_id = NEW.school_id AND c.academic_term_id = o.academic_term_id
) THEN
RAISE EXCEPTION 'offering_eligibility_classroom_scope' USING ERRCODE = 'check_violation';
END IF;
IF NEW.cohort_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM cohort_classroom c WHERE c.id = NEW.cohort_id AND c.school_id = NEW.school_id
) THEN
RAISE EXCEPTION 'offering_eligibility_cohort_scope' USING ERRCODE = 'check_violation';
END IF;
IF NEW.student_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM student s WHERE s.id = NEW.student_id AND s.school_id = NEW.school_id
) THEN
RAISE EXCEPTION 'offering_eligibility_student_scope' USING ERRCODE = 'check_violation';
END IF;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_staff_scope_guard
BEFORE INSERT OR UPDATE ON offering_staff
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_child_scope();
--> statement-breakpoint
CREATE TRIGGER offering_eligibility_scope_guard
BEFORE INSERT OR UPDATE ON offering_eligibility_rule
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_child_scope();
--> statement-breakpoint
ALTER TABLE school_capability_grant ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE school_capability_grant FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_cycle ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_cycle FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal_staff ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal_staff FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal_revision ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal_revision FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_proposal_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_staff ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_staff FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_eligibility_rule ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_eligibility_rule FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON school_capability_grant, offering_cycle, offering_proposal, offering_proposal_staff,
offering_proposal_revision, offering_proposal_event, offering, offering_staff, offering_eligibility_rule
FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON school_capability_grant TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_cycle TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON offering_proposal TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_proposal_staff TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT ON offering_proposal_revision TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT ON offering_proposal_event TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON offering TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE ON offering_staff TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_eligibility_rule TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON school_capability_grant, offering_cycle, offering_proposal,
offering_proposal_staff, offering_proposal_revision, offering_proposal_event, offering, offering_staff,
offering_eligibility_rule TO neon_service;
--> statement-breakpoint
CREATE POLICY school_capability_grant_read ON school_capability_grant
FOR SELECT TO app_rls
USING (app_can_manage_school(school_id) OR teacher_membership_id IN (SELECT app_teacher_membership_ids()));
--> statement-breakpoint
CREATE POLICY school_capability_grant_insert ON school_capability_grant
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_school(school_id)
AND granted_by = app_current_account()
AND revoked_at IS NULL
AND (teacher_membership_id IS NULL OR app_teacher_membership_in_school(teacher_membership_id, school_id))
);
--> statement-breakpoint
CREATE POLICY school_capability_grant_update ON school_capability_grant
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY offering_cycle_read ON offering_cycle
FOR SELECT TO app_rls
USING (
app_has_school_capability(school_id, 'offering.manage', kind::text)
OR app_has_school_capability(school_id, 'offering.review', kind::text)
OR (
status IN ('published', 'closed')
AND (
school_id IN (SELECT app_teacher_school_ids())
OR (proposer_policy <> 'teacher' AND app_is_school_student_self(school_id))
)
)
);
--> statement-breakpoint
CREATE POLICY offering_cycle_insert ON offering_cycle
FOR INSERT TO app_rls
WITH CHECK (
app_has_school_capability(school_id, 'offering.manage', kind::text)
AND created_by = app_current_account()
AND academic_term_id IN (SELECT id FROM academic_term WHERE school_id = offering_cycle.school_id)
);
--> statement-breakpoint
CREATE POLICY offering_cycle_update ON offering_cycle
FOR UPDATE TO app_rls
USING (app_has_school_capability(school_id, 'offering.manage', kind::text))
WITH CHECK (app_has_school_capability(school_id, 'offering.manage', kind::text));
--> statement-breakpoint
CREATE POLICY offering_cycle_delete ON offering_cycle
FOR DELETE TO app_rls
USING (status = 'draft' AND app_has_school_capability(school_id, 'offering.manage', kind::text));
--> statement-breakpoint
CREATE POLICY offering_proposal_read ON offering_proposal
FOR SELECT TO app_rls
USING (
app_host_allows_school(school_id)
AND (
proposer_account_id = app_current_account()
OR app_is_offering_proposal_staff(id)
OR proposer_student_id IN (SELECT app_linked_student_ids())
OR (
status NOT IN ('draft', 'awaiting_advisor')
AND (
app_has_school_capability(school_id, 'offering.review', kind::text)
OR app_has_school_capability(school_id, 'offering.manage', kind::text)
)
)
)
);
--> statement-breakpoint
CREATE POLICY offering_proposal_insert ON offering_proposal
FOR INSERT TO app_rls
WITH CHECK (
proposer_account_id = app_current_account()
AND status = 'draft'
AND (
(
proposer_kind = 'teacher'
AND proposer_teacher_membership_id IN (SELECT app_teacher_membership_ids())
AND app_teacher_membership_in_school(proposer_teacher_membership_id, school_id)
AND app_offering_cycle_allows_proposer(cycle_id, kind::text, 'teacher')
)
OR (
proposer_kind = 'student'
AND proposer_student_id IN (SELECT app_student_self_ids())
AND app_is_school_student_self(school_id)
AND app_offering_cycle_allows_proposer(cycle_id, kind::text, 'student')
)
OR (
proposer_kind = 'school'
AND app_has_school_capability(school_id, 'offering.manage', kind::text)
)
)
);
--> statement-breakpoint
CREATE POLICY offering_proposal_update ON offering_proposal
FOR UPDATE TO app_rls
USING (app_can_edit_offering_proposal(id))
WITH CHECK (app_can_edit_offering_proposal(id));
--> statement-breakpoint
CREATE POLICY offering_proposal_staff_read ON offering_proposal_staff
FOR SELECT TO app_rls
USING (app_can_read_offering_proposal(proposal_id) OR teacher_membership_id IN (SELECT app_teacher_membership_ids()));
--> statement-breakpoint
CREATE POLICY offering_proposal_staff_insert ON offering_proposal_staff
FOR INSERT TO app_rls
WITH CHECK (app_can_edit_offering_proposal(proposal_id));
--> statement-breakpoint
CREATE POLICY offering_proposal_staff_update ON offering_proposal_staff
FOR UPDATE TO app_rls
USING (app_can_edit_offering_proposal(proposal_id) OR teacher_membership_id IN (SELECT app_teacher_membership_ids()))
WITH CHECK (app_can_edit_offering_proposal(proposal_id) OR teacher_membership_id IN (SELECT app_teacher_membership_ids()));
--> statement-breakpoint
CREATE POLICY offering_proposal_staff_delete ON offering_proposal_staff
FOR DELETE TO app_rls
USING (app_can_edit_offering_proposal(proposal_id));
--> statement-breakpoint
CREATE POLICY offering_proposal_revision_read ON offering_proposal_revision
FOR SELECT TO app_rls
USING (app_can_read_offering_proposal(proposal_id));
--> statement-breakpoint
CREATE POLICY offering_proposal_revision_insert ON offering_proposal_revision
FOR INSERT TO app_rls
WITH CHECK (
submitted_by_account_id = app_current_account()
AND app_can_edit_offering_proposal(proposal_id)
AND EXISTS (
SELECT 1 FROM offering_proposal p
WHERE p.id = offering_proposal_revision.proposal_id
AND p.school_id = offering_proposal_revision.school_id
AND p.revision_no = offering_proposal_revision.revision_no
)
);
--> statement-breakpoint
CREATE POLICY offering_proposal_event_read ON offering_proposal_event
FOR SELECT TO app_rls
USING (
app_can_read_offering_proposal(proposal_id)
AND (visibility = 'proposer' OR app_can_review_offering_proposal(proposal_id))
);
--> statement-breakpoint
CREATE POLICY offering_proposal_event_insert ON offering_proposal_event
FOR INSERT TO app_rls
WITH CHECK (
actor_account_id = app_current_account()
AND app_can_edit_offering_proposal(proposal_id)
AND (visibility = 'proposer' OR app_can_review_offering_proposal(proposal_id))
);
--> statement-breakpoint
CREATE POLICY offering_read ON offering
FOR SELECT TO app_rls
USING (
app_host_allows_school(school_id)
AND (
app_has_school_capability(school_id, 'offering.manage', kind::text)
OR app_has_school_capability(school_id, 'offering.review', kind::text)
OR app_is_offering_staff(id, 'read')
OR (
status IN ('published', 'active', 'completed')
AND (school_id IN (SELECT app_teacher_school_ids()) OR app_is_school_linked_student(school_id))
)
)
);
--> statement-breakpoint
CREATE POLICY offering_insert ON offering
FOR INSERT TO app_rls
WITH CHECK (
app_has_school_capability(school_id, 'offering.manage', kind::text)
OR app_has_school_capability(school_id, 'offering.review', kind::text)
);
--> statement-breakpoint
CREATE POLICY offering_update ON offering
FOR UPDATE TO app_rls
USING (app_has_school_capability(school_id, 'offering.manage', kind::text))
WITH CHECK (app_has_school_capability(school_id, 'offering.manage', kind::text));
--> statement-breakpoint
CREATE POLICY offering_staff_read ON offering_staff
FOR SELECT TO app_rls
USING (app_can_read_offering(offering_id));
--> statement-breakpoint
CREATE POLICY offering_staff_insert ON offering_staff
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_offering(offering_id)
OR EXISTS (
SELECT 1 FROM offering o
WHERE o.id = offering_staff.offering_id
AND o.status = 'preparing'
AND app_has_school_capability(o.school_id, 'offering.review', o.kind::text)
)
);
--> statement-breakpoint
CREATE POLICY offering_staff_update ON offering_staff
FOR UPDATE TO app_rls
USING (app_can_manage_offering(offering_id))
WITH CHECK (app_can_manage_offering(offering_id));
--> statement-breakpoint
CREATE POLICY offering_eligibility_rule_read ON offering_eligibility_rule
FOR SELECT TO app_rls
USING (
app_can_read_offering(offering_id)
AND (
student_id IS NULL
OR student_id IN (SELECT app_linked_student_ids())
OR app_can_manage_offering(offering_id)
OR app_is_offering_staff(offering_id, 'read')
OR EXISTS (
SELECT 1 FROM offering o
WHERE o.id = offering_eligibility_rule.offering_id
AND app_has_school_capability(o.school_id, 'offering.review', o.kind::text)
)
)
);
--> statement-breakpoint
CREATE POLICY offering_eligibility_rule_insert ON offering_eligibility_rule
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_offering(offering_id)
OR EXISTS (
SELECT 1 FROM offering o
WHERE o.id = offering_eligibility_rule.offering_id
AND o.status = 'preparing'
AND app_has_school_capability(o.school_id, 'offering.review', o.kind::text)
)
);
--> statement-breakpoint
CREATE POLICY offering_eligibility_rule_update ON offering_eligibility_rule
FOR UPDATE TO app_rls
USING (app_can_manage_offering(offering_id))
WITH CHECK (app_can_manage_offering(offering_id));
--> statement-breakpoint
CREATE POLICY offering_eligibility_rule_delete ON offering_eligibility_rule
FOR DELETE TO app_rls
USING (app_can_manage_offering(offering_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.school_capability_grant
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_capability_grant.school_id))
WITH CHECK (app_host_allows_school(school_capability_grant.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_cycle
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_cycle.school_id))
WITH CHECK (app_host_allows_school(offering_cycle.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_proposal
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_proposal.school_id))
WITH CHECK (app_host_allows_school(offering_proposal.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_proposal_staff
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_proposal_staff.school_id))
WITH CHECK (app_host_allows_school(offering_proposal_staff.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_proposal_revision
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_proposal_revision.school_id))
WITH CHECK (app_host_allows_school(offering_proposal_revision.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_proposal_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_proposal_event.school_id))
WITH CHECK (app_host_allows_school(offering_proposal_event.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering.school_id))
WITH CHECK (app_host_allows_school(offering.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_staff
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_staff.school_id))
WITH CHECK (app_host_allows_school(offering_staff.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_eligibility_rule
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_eligibility_rule.school_id))
WITH CHECK (app_host_allows_school(offering_eligibility_rule.school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_has_school_capability(uuid, text, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_has_school_capability(uuid, text, text) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_student_self_ids() FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_student_self_ids() TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_is_school_student_self(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_is_school_student_self(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_is_school_linked_student(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_is_school_linked_student(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_teacher_membership_in_school(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_teacher_membership_in_school(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_cycle_accepting(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_cycle_accepting(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_cycle_allows_proposer(uuid, text, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_cycle_allows_proposer(uuid, text, text) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_is_offering_proposal_staff(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_is_offering_proposal_staff(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_read_offering_proposal(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_read_offering_proposal(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_edit_offering_proposal(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_edit_offering_proposal(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_review_offering_proposal(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_review_offering_proposal(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_is_offering_staff(uuid, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_is_offering_staff(uuid, text) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_read_offering(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_read_offering(uuid) TO app_rls, neon_service;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_can_manage_offering(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_can_manage_offering(uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_school_teacher_directory(p_school_id uuid)
RETURNS TABLE (teacher_membership_id uuid, display_name text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT tm.id, COALESCE(NULLIF(trim(a.display_name), ''), trim(concat_ws(' ', a.first_name, a.last_name)))
FROM teacher_membership tm
JOIN account a ON a.id = tm.account_id
WHERE tm.school_id = p_school_id
AND tm.status = 'active'
AND app_host_allows_school(p_school_id)
AND (
p_school_id IN (SELECT app_teacher_school_ids())
OR app_can_manage_school(p_school_id)
OR app_is_school_linked_student(p_school_id)
)
ORDER BY 2
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_school_teacher_directory(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_school_teacher_directory(uuid) TO app_rls, neon_service;

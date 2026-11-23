CREATE TYPE offering_window_status AS ENUM ('draft', 'published', 'closed');
--> statement-breakpoint
CREATE TYPE offering_registration_mode AS ENUM ('first_come');
--> statement-breakpoint
CREATE TYPE offering_count_scope AS ENUM ('term', 'academic_year');
--> statement-breakpoint
CREATE TYPE offering_member_status AS ENUM ('active', 'waitlisted', 'withdrawn', 'removed');
--> statement-breakpoint
CREATE TYPE offering_member_source AS ENUM ('self', 'registrar', 'waitlist_promotion', 'continuation', 'import');
--> statement-breakpoint
CREATE TABLE offering_registration_window (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
kind offering_kind NOT NULL,
name text NOT NULL,
status offering_window_status NOT NULL DEFAULT 'draft',
mode offering_registration_mode NOT NULL DEFAULT 'first_come',
opens_at timestamptz NOT NULL,
closes_at timestamptz NOT NULL,
withdraw_closes_at timestamptz,
allow_switch boolean NOT NULL DEFAULT true,
scope_education_level education_level,
scope_grade_from integer,
scope_grade_to integer,
created_by uuid NOT NULL REFERENCES account(id),
updated_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_window_time_ck CHECK (closes_at > opens_at AND (withdraw_closes_at IS NULL OR withdraw_closes_at >= opens_at)),
CONSTRAINT offering_window_grade_ck CHECK (
(scope_grade_from IS NULL OR scope_education_level IS NOT NULL)
AND (scope_grade_to IS NULL OR (scope_grade_from IS NOT NULL AND scope_grade_to >= scope_grade_from))
)
);
--> statement-breakpoint
CREATE INDEX offering_window_term_idx ON offering_registration_window (school_id, academic_term_id, kind, status);
--> statement-breakpoint
CREATE TABLE offering_registration_policy (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
kind offering_kind NOT NULL,
education_level education_level,
grade_from integer,
grade_to integer,
max_periods_per_week integer,
max_offerings integer,
min_offerings integer,
count_scope offering_count_scope NOT NULL DEFAULT 'term',
allow_schedule_overlap boolean NOT NULL DEFAULT false,
note text,
updated_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_policy_limits_ck CHECK (
(max_periods_per_week IS NULL OR max_periods_per_week BETWEEN 0 AND 60)
AND (max_offerings IS NULL OR max_offerings BETWEEN 0 AND 30)
AND (min_offerings IS NULL OR min_offerings BETWEEN 0 AND 30)
AND (min_offerings IS NULL OR max_offerings IS NULL OR min_offerings <= max_offerings)
),
CONSTRAINT offering_policy_grade_ck CHECK (
(grade_from IS NULL OR education_level IS NOT NULL)
AND (grade_to IS NULL OR (grade_from IS NOT NULL AND grade_to >= grade_from))
)
);
--> statement-breakpoint
CREATE UNIQUE INDEX offering_policy_scope_uq
ON offering_registration_policy (academic_term_id, kind, education_level, grade_from, grade_to)
NULLS NOT DISTINCT;
--> statement-breakpoint
CREATE TABLE offering_member (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
academic_term_id uuid NOT NULL,
student_id uuid NOT NULL REFERENCES student(id),
status offering_member_status NOT NULL,
source offering_member_source NOT NULL,
waitlist_position integer,
joined_at timestamptz NOT NULL DEFAULT now(),
effective_from date NOT NULL,
effective_to date,
ended_at timestamptz,
end_reason text,
actor_account_id uuid NOT NULL REFERENCES account(id),
override_reason text,
override_flags text[] NOT NULL DEFAULT '{}',
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_member_offering_fk FOREIGN KEY (offering_id, school_id, academic_term_id)
REFERENCES offering (id, school_id, academic_term_id),
CONSTRAINT offering_member_waitlist_ck CHECK ((status = 'waitlisted') = (waitlist_position IS NOT NULL)),
CONSTRAINT offering_member_end_ck CHECK ((status IN ('withdrawn', 'removed')) = (ended_at IS NOT NULL)),
CONSTRAINT offering_member_override_ck CHECK (cardinality(override_flags) = 0 OR override_reason IS NOT NULL)
);
--> statement-breakpoint
CREATE UNIQUE INDEX offering_member_active_uq ON offering_member (offering_id, student_id) WHERE status IN ('active', 'waitlisted');
--> statement-breakpoint
CREATE INDEX offering_member_student_idx ON offering_member (school_id, academic_term_id, student_id, status);
--> statement-breakpoint
CREATE INDEX offering_member_offering_idx ON offering_member (offering_id, status, waitlist_position);
--> statement-breakpoint
CREATE TABLE offering_member_event (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
student_id uuid NOT NULL REFERENCES student(id),
member_id uuid REFERENCES offering_member(id),
action text NOT NULL,
actor_account_id uuid,
reason text,
checks jsonb,
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_member_event_action_ck CHECK (
action IN ('register', 'waitlist', 'promote', 'withdraw', 'switch_out', 'switch_in', 'remove', 'override_add', 'continuation', 'release')
)
);
--> statement-breakpoint
CREATE INDEX offering_member_event_offering_idx ON offering_member_event (offering_id, created_at);
--> statement-breakpoint
CREATE INDEX offering_member_event_student_idx ON offering_member_event (student_id, created_at);
--> statement-breakpoint
CREATE TRIGGER offering_member_event_append_only
BEFORE UPDATE OR DELETE ON offering_member_event
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_append_only();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_school_today()
RETURNS date LANGUAGE sql STABLE AS $$ SELECT (now() AT TIME ZONE 'Asia/Bangkok')::date $$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_student_home(p_student_id uuid, p_term_id uuid)
RETURNS TABLE (classroom_id uuid, education_level education_level, grade_number integer, cohort_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT c.id, c.education_level, c.grade_number, c.cohort_id
FROM enrollment e JOIN classroom c ON c.id = e.classroom_id
WHERE e.student_id = p_student_id AND e.status = 'active' AND c.academic_term_id = p_term_id
ORDER BY e.created_at DESC
LIMIT 1
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_student_eligible(p_offering_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
v_term uuid;
v_school uuid;
h record;
BEGIN
SELECT academic_term_id, school_id INTO v_term, v_school FROM offering WHERE id = p_offering_id;
IF v_term IS NULL THEN RETURN false; END IF;
IF NOT EXISTS (SELECT 1 FROM student s WHERE s.id = p_student_id AND s.school_id = v_school) THEN RETURN false; END IF;
SELECT * INTO h FROM app_offering_student_home(p_student_id, v_term);
IF h.classroom_id IS NULL THEN RETURN false; END IF;
IF EXISTS (
SELECT 1 FROM offering_eligibility_rule r
WHERE r.offering_id = p_offering_id AND r.kind = 'student_exclude' AND r.student_id = p_student_id
) THEN RETURN false; END IF;
IF NOT EXISTS (SELECT 1 FROM offering_eligibility_rule r WHERE r.offering_id = p_offering_id AND r.kind <> 'student_exclude') THEN
RETURN true;
END IF;
RETURN EXISTS (
SELECT 1 FROM offering_eligibility_rule r
WHERE r.offering_id = p_offering_id AND r.kind <> 'student_exclude'
AND CASE r.kind
WHEN 'education_level' THEN r.education_level = h.education_level
WHEN 'grade' THEN r.education_level = h.education_level AND h.grade_number = r.grade_from
WHEN 'grade_range' THEN r.education_level = h.education_level AND h.grade_number BETWEEN r.grade_from AND r.grade_to
WHEN 'classroom' THEN r.classroom_id = h.classroom_id
WHEN 'cohort' THEN r.cohort_id = h.cohort_id
WHEN 'student_include' THEN r.student_id = p_student_id
ELSE false
END
);
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_window_open(p_offering_id uuid, p_student_id uuid, p_purpose text)
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT w.id
FROM offering o
JOIN offering_registration_window w
ON w.school_id = o.school_id AND w.academic_term_id = o.academic_term_id AND w.kind = o.kind
LEFT JOIN LATERAL (SELECT * FROM app_offering_student_home(p_student_id, o.academic_term_id)) h ON true
WHERE o.id = p_offering_id
AND w.status = 'published'
AND now() >= w.opens_at
AND now() < CASE WHEN p_purpose = 'withdraw' THEN COALESCE(w.withdraw_closes_at, w.closes_at) ELSE w.closes_at END
AND (w.scope_education_level IS NULL OR w.scope_education_level = h.education_level)
AND (w.scope_grade_from IS NULL OR h.grade_number BETWEEN w.scope_grade_from AND COALESCE(w.scope_grade_to, w.scope_grade_from))
ORDER BY w.closes_at DESC
LIMIT 1
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_policy_for(p_term_id uuid, p_kind text, p_student_id uuid)
RETURNS TABLE (max_periods_per_week integer, max_offerings integer, count_scope offering_count_scope, allow_schedule_overlap boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT p.max_periods_per_week, p.max_offerings, p.count_scope, p.allow_schedule_overlap
FROM offering_registration_policy p
LEFT JOIN LATERAL (SELECT * FROM app_offering_student_home(p_student_id, p_term_id)) h ON true
WHERE p.academic_term_id = p_term_id AND p.kind::text = p_kind
AND (p.education_level IS NULL OR p.education_level = h.education_level)
AND (p.grade_from IS NULL OR h.grade_number BETWEEN p.grade_from AND COALESCE(p.grade_to, p.grade_from))
ORDER BY (p.grade_from IS NOT NULL)::int * 2 + (p.education_level IS NOT NULL)::int DESC,
COALESCE(p.grade_to, p.grade_from, 99) - COALESCE(p.grade_from, 0) ASC
LIMIT 1
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_student_load(p_term_id uuid, p_kind text, p_student_id uuid, p_scope offering_count_scope)
RETURNS TABLE (periods integer, offerings integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT COALESCE(sum(o.periods_per_week) FILTER (WHERE o.counts_toward_quota), 0)::int,
count(*) FILTER (WHERE o.counts_toward_quota)::int
FROM offering_member m
JOIN offering o ON o.id = m.offering_id
JOIN academic_term t ON t.id = o.academic_term_id
JOIN academic_term target ON target.id = p_term_id
WHERE m.student_id = p_student_id AND m.status = 'active' AND o.kind::text = p_kind
AND (CASE WHEN p_scope = 'academic_year' THEN t.year = target.year AND t.school_id = target.school_id ELSE o.academic_term_id = p_term_id END)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_meeting_overlap(p_offering_id uuid, p_student_id uuid, p_ignore_offering uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT EXISTS (
SELECT 1
FROM offering_meeting mine
JOIN offering_member m ON m.student_id = p_student_id AND m.status = 'active'
AND m.offering_id <> p_offering_id AND m.offering_id IS DISTINCT FROM p_ignore_offering
JOIN offering_meeting other ON other.offering_id = m.offering_id AND other.effective_to IS NULL
WHERE mine.offering_id = p_offering_id AND mine.effective_to IS NULL
AND other.day_of_week = mine.day_of_week AND other.period_no = mine.period_no
AND other.bell_template_id IS NOT DISTINCT FROM mine.bell_template_id
)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_lock_student(p_school_id uuid, p_term_id uuid, p_kind text, p_student_id uuid, p_try boolean)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
v_year integer;
v_key bigint;
BEGIN
SELECT year INTO v_year FROM academic_term WHERE id = p_term_id;
v_key := hashtextextended('offering-reg:' || p_school_id || ':' || v_year || ':' || p_kind || ':' || p_student_id, 0);
IF p_try THEN RETURN pg_try_advisory_xact_lock(v_key); END IF;
PERFORM pg_advisory_xact_lock(v_key);
RETURN true;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_event(
p_offering offering, p_student_id uuid, p_member_id uuid, p_action text, p_reason text, p_checks jsonb
) RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = public, pg_temp AS $$
INSERT INTO offering_member_event (offering_id, school_id, student_id, member_id, action, actor_account_id, reason, checks)
VALUES (p_offering.id, p_offering.school_id, p_student_id, p_member_id, p_action, app_current_account(), p_reason, p_checks)
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_register(
p_offering_id uuid,
p_student_id uuid,
p_override_reason text,
p_override_flags text[],
p_checks jsonb,
p_source offering_member_source DEFAULT NULL
) RETURNS TABLE (member_id uuid, status offering_member_status)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
o offering%ROWTYPE;
v_self boolean;
v_manager boolean;
v_flags text[] := COALESCE(p_override_flags, '{}');
v_policy record;
v_has_policy boolean;
v_load record;
v_status offering_member_status;
v_position integer;
v_id uuid;
BEGIN
SELECT * INTO o FROM offering WHERE id = p_offering_id;
IF o.id IS NULL THEN RAISE EXCEPTION 'offering_not_open' USING ERRCODE = 'check_violation'; END IF;
IF NOT app_host_allows_school(o.school_id) THEN RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege'; END IF;
v_self := p_student_id IN (SELECT app_student_self_ids());
v_manager := app_has_school_capability(o.school_id, 'offering.manage', o.kind::text);
IF NOT (v_self OR v_manager) THEN RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege'; END IF;
IF NOT v_manager AND (cardinality(v_flags) > 0 OR p_override_reason IS NOT NULL OR p_source IS NOT NULL) THEN
RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
IF cardinality(v_flags) > 0 AND NULLIF(trim(p_override_reason), '') IS NULL THEN
RAISE EXCEPTION 'offering_override_reason_required' USING ERRCODE = 'check_violation';
END IF;
IF NOT v_flags <@ ARRAY['capacity', 'quota', 'eligibility', 'window', 'conflict', 'status']::text[] THEN
RAISE EXCEPTION 'invalid' USING ERRCODE = 'check_violation';
END IF;
PERFORM app_offering_lock_student(o.school_id, o.academic_term_id, o.kind::text, p_student_id, false);
SELECT * INTO o FROM offering WHERE id = p_offering_id FOR UPDATE;
IF NOT (o.status = 'published' OR (v_manager AND o.status IN ('preparing', 'active') AND 'status' = ANY (v_flags))) THEN
RAISE EXCEPTION 'offering_not_open' USING ERRCODE = 'check_violation';
END IF;
IF EXISTS (SELECT 1 FROM offering_member m WHERE m.offering_id = o.id AND m.student_id = p_student_id AND m.status IN ('active', 'waitlisted')) THEN
RAISE EXCEPTION 'offering_already_registered' USING ERRCODE = 'unique_violation';
END IF;
IF NOT ('window' = ANY (v_flags)) AND app_offering_window_open(o.id, p_student_id, 'register') IS NULL THEN
RAISE EXCEPTION 'offering_window_closed' USING ERRCODE = 'check_violation';
END IF;
IF NOT ('eligibility' = ANY (v_flags)) AND NOT app_offering_student_eligible(o.id, p_student_id) THEN
RAISE EXCEPTION 'offering_not_eligible' USING ERRCODE = 'check_violation';
END IF;
SELECT * INTO v_policy FROM app_offering_policy_for(o.academic_term_id, o.kind::text, p_student_id);
v_has_policy := FOUND;
IF NOT ('conflict' = ANY (v_flags)) AND NOT COALESCE(v_policy.allow_schedule_overlap, false)
AND app_offering_meeting_overlap(o.id, p_student_id, NULL) THEN
RAISE EXCEPTION 'offering_schedule_conflict' USING ERRCODE = 'check_violation';
END IF;
v_status := 'active';
IF o.capacity_max IS NOT NULL AND o.enrolled_count >= o.capacity_max AND NOT ('capacity' = ANY (v_flags)) THEN
IF NOT o.waitlist_enabled THEN RAISE EXCEPTION 'offering_full' USING ERRCODE = 'check_violation'; END IF;
IF o.waitlist_max IS NOT NULL AND o.waitlist_count >= o.waitlist_max THEN
RAISE EXCEPTION 'offering_waitlist_full' USING ERRCODE = 'check_violation';
END IF;
v_status := 'waitlisted';
END IF;
IF v_status = 'active' AND o.counts_toward_quota AND NOT ('quota' = ANY (v_flags)) AND v_has_policy THEN
SELECT * INTO v_load FROM app_offering_student_load(o.academic_term_id, o.kind::text, p_student_id, COALESCE(v_policy.count_scope, 'term'));
IF (v_policy.max_periods_per_week IS NOT NULL AND v_load.periods + o.periods_per_week > v_policy.max_periods_per_week)
OR (v_policy.max_offerings IS NOT NULL AND v_load.offerings + 1 > v_policy.max_offerings) THEN
RAISE EXCEPTION 'offering_quota_exceeded' USING ERRCODE = 'check_violation';
END IF;
END IF;
IF v_status = 'waitlisted' THEN
SELECT COALESCE(max(m.waitlist_position), 0) + 1 INTO v_position
FROM offering_member m WHERE m.offering_id = o.id AND m.status = 'waitlisted';
END IF;
IF v_status = 'active' AND o.capacity_max IS NOT NULL AND o.enrolled_count >= o.capacity_max THEN
UPDATE offering SET capacity_max = o.enrolled_count + 1, updated_at = now() WHERE id = o.id;
END IF;
INSERT INTO offering_member (offering_id, school_id, academic_term_id, student_id, status, source, waitlist_position,
effective_from, actor_account_id, override_reason, override_flags)
VALUES (o.id, o.school_id, o.academic_term_id, p_student_id, v_status,
COALESCE(p_source, CASE WHEN v_self AND NOT v_manager THEN 'self' ELSE 'registrar' END::offering_member_source),
v_position, app_school_today(), app_current_account(), NULLIF(trim(p_override_reason), ''), v_flags)
RETURNING id INTO v_id;
UPDATE offering
SET enrolled_count = enrolled_count + CASE WHEN v_status = 'active' THEN 1 ELSE 0 END,
waitlist_count = waitlist_count + CASE WHEN v_status = 'waitlisted' THEN 1 ELSE 0 END
WHERE id = o.id;
PERFORM app_offering_event(o, p_student_id, v_id,
CASE WHEN cardinality(v_flags) > 0 THEN 'override_add' WHEN v_status = 'waitlisted' THEN 'waitlist' ELSE 'register' END,
NULLIF(trim(p_override_reason), ''), p_checks);
RETURN QUERY SELECT v_id, v_status;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_withdraw(p_member_id uuid, p_reason text, p_remove boolean)
RETURNS offering_member_status LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
m offering_member%ROWTYPE;
o offering%ROWTYPE;
v_self boolean;
v_manager boolean;
v_end offering_member_status;
BEGIN
SELECT * INTO m FROM offering_member WHERE id = p_member_id;
IF m.id IS NULL THEN RAISE EXCEPTION 'offering_member_not_found' USING ERRCODE = 'check_violation'; END IF;
SELECT * INTO o FROM offering WHERE id = m.offering_id;
IF NOT app_host_allows_school(o.school_id) THEN RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege'; END IF;
v_self := m.student_id IN (SELECT app_student_self_ids());
v_manager := app_has_school_capability(o.school_id, 'offering.manage', o.kind::text);
IF p_remove AND NOT v_manager THEN RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege'; END IF;
IF NOT (v_self OR v_manager) THEN RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege'; END IF;
IF v_manager AND NOT v_self AND NULLIF(trim(p_reason), '') IS NULL THEN
RAISE EXCEPTION 'offering_override_reason_required' USING ERRCODE = 'check_violation';
END IF;
PERFORM app_offering_lock_student(o.school_id, o.academic_term_id, o.kind::text, m.student_id, false);
SELECT * INTO o FROM offering WHERE id = m.offering_id FOR UPDATE;
SELECT * INTO m FROM offering_member WHERE id = p_member_id FOR UPDATE;
IF m.status NOT IN ('active', 'waitlisted') THEN RAISE EXCEPTION 'offering_member_not_found' USING ERRCODE = 'check_violation'; END IF;
IF NOT v_manager THEN
IF o.status <> 'published' OR app_offering_window_open(o.id, m.student_id, 'withdraw') IS NULL THEN
RAISE EXCEPTION 'offering_withdraw_closed' USING ERRCODE = 'check_violation';
END IF;
END IF;
v_end := CASE WHEN p_remove THEN 'removed' ELSE 'withdrawn' END;
UPDATE offering_member
SET status = v_end, waitlist_position = NULL, ended_at = now(), effective_to = app_school_today(),
end_reason = COALESCE(NULLIF(trim(p_reason), ''), CASE WHEN p_remove THEN 'removed' ELSE 'withdrawn' END), updated_at = now()
WHERE id = m.id;
UPDATE offering
SET enrolled_count = enrolled_count - CASE WHEN m.status = 'active' THEN 1 ELSE 0 END,
waitlist_count = waitlist_count - CASE WHEN m.status = 'waitlisted' THEN 1 ELSE 0 END
WHERE id = o.id;
PERFORM app_offering_event(o, m.student_id, m.id, CASE WHEN p_remove THEN 'remove' ELSE 'withdraw' END, NULLIF(trim(p_reason), ''), NULL);
RETURN m.status;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_promote_next(p_offering_id uuid, p_manual boolean)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
o offering%ROWTYPE;
c offering_member%ROWTYPE;
v_policy record;
v_has_policy boolean;
v_load record;
BEGIN
SELECT * INTO o FROM offering WHERE id = p_offering_id;
IF o.id IS NULL OR NOT app_host_allows_school(o.school_id) THEN RETURN NULL; END IF;
IF p_manual AND NOT app_has_school_capability(o.school_id, 'offering.manage', o.kind::text) THEN
RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
IF NOT p_manual AND NOT app_is_school_member(o.school_id) THEN RETURN NULL; END IF;
IF o.status NOT IN ('published', 'active') THEN RETURN NULL; END IF;
FOR c IN
SELECT * FROM offering_member WHERE offering_id = p_offering_id AND status = 'waitlisted' ORDER BY waitlist_position, joined_at
LOOP
CONTINUE WHEN NOT app_offering_lock_student(o.school_id, o.academic_term_id, o.kind::text, c.student_id, true);
SELECT * INTO o FROM offering WHERE id = p_offering_id FOR UPDATE;
EXIT WHEN o.capacity_max IS NOT NULL AND o.enrolled_count >= o.capacity_max;
CONTINUE WHEN NOT p_manual AND app_offering_window_open(o.id, c.student_id, 'register') IS NULL;
CONTINUE WHEN NOT app_offering_student_eligible(o.id, c.student_id);
SELECT * INTO v_policy FROM app_offering_policy_for(o.academic_term_id, o.kind::text, c.student_id);
v_has_policy := FOUND;
IF NOT COALESCE(v_policy.allow_schedule_overlap, false) AND app_offering_meeting_overlap(o.id, c.student_id, NULL) THEN
CONTINUE;
END IF;
IF o.counts_toward_quota AND v_has_policy THEN
SELECT * INTO v_load FROM app_offering_student_load(o.academic_term_id, o.kind::text, c.student_id, COALESCE(v_policy.count_scope, 'term'));
CONTINUE WHEN (v_policy.max_periods_per_week IS NOT NULL AND v_load.periods + o.periods_per_week > v_policy.max_periods_per_week)
OR (v_policy.max_offerings IS NOT NULL AND v_load.offerings + 1 > v_policy.max_offerings);
END IF;
UPDATE offering_member SET status = 'active', waitlist_position = NULL, source = 'waitlist_promotion',
effective_from = app_school_today(), updated_at = now()
WHERE id = c.id AND status = 'waitlisted';
UPDATE offering SET enrolled_count = enrolled_count + 1, waitlist_count = waitlist_count - 1 WHERE id = o.id;
PERFORM app_offering_event(o, c.student_id, c.id, 'promote', NULL, NULL);
RETURN c.id;
END LOOP;
RETURN NULL;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_switch(p_from_member_id uuid, p_to_offering_id uuid, p_checks jsonb)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
m offering_member%ROWTYPE;
o offering%ROWTYPE;
v_new uuid;
BEGIN
SELECT * INTO m FROM offering_member WHERE id = p_from_member_id;
IF m.id IS NULL OR m.offering_id = p_to_offering_id THEN RAISE EXCEPTION 'invalid' USING ERRCODE = 'check_violation'; END IF;
SELECT * INTO o FROM offering WHERE id = m.offering_id;
IF NOT EXISTS (SELECT 1 FROM offering t WHERE t.id = p_to_offering_id AND t.school_id = o.school_id AND t.kind = o.kind) THEN
RAISE EXCEPTION 'invalid' USING ERRCODE = 'check_violation';
END IF;
IF m.student_id NOT IN (SELECT app_student_self_ids()) THEN RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege'; END IF;
IF app_offering_window_open(o.id, m.student_id, 'register') IS NULL
OR NOT EXISTS (
SELECT 1 FROM offering_registration_window w
WHERE w.id = app_offering_window_open(o.id, m.student_id, 'register') AND w.allow_switch
) THEN
RAISE EXCEPTION 'offering_window_closed' USING ERRCODE = 'check_violation';
END IF;
PERFORM app_offering_lock_student(o.school_id, o.academic_term_id, o.kind::text, m.student_id, false);
PERFORM 1 FROM offering WHERE id IN (m.offering_id, p_to_offering_id) ORDER BY id FOR UPDATE;
PERFORM app_offering_withdraw(p_from_member_id, 'switch', false);
SELECT r.member_id INTO v_new FROM app_offering_register(p_to_offering_id, m.student_id, NULL, NULL, p_checks) r;
INSERT INTO offering_member_event (offering_id, school_id, student_id, member_id, action, actor_account_id, reason)
VALUES (m.offering_id, o.school_id, m.student_id, m.id, 'switch_out', app_current_account(), NULL),
(p_to_offering_id, o.school_id, m.student_id, v_new, 'switch_in', app_current_account(), NULL);
RETURN v_new;
END
$$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_release_all(p_offering_id uuid, p_reason text)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
o offering%ROWTYPE;
v_count integer;
BEGIN
SELECT * INTO o FROM offering WHERE id = p_offering_id FOR UPDATE;
IF o.id IS NULL OR NOT app_has_school_capability(o.school_id, 'offering.manage', o.kind::text) THEN
RAISE EXCEPTION 'forbidden' USING ERRCODE = 'insufficient_privilege';
END IF;
INSERT INTO offering_member_event (offering_id, school_id, student_id, member_id, action, actor_account_id, reason)
SELECT o.id, o.school_id, m.student_id, m.id, 'release', app_current_account(), p_reason
FROM offering_member m WHERE m.offering_id = o.id AND m.status IN ('active', 'waitlisted');
UPDATE offering_member SET status = 'removed', waitlist_position = NULL, ended_at = now(),
effective_to = app_school_today(), end_reason = 'offering_cancelled', updated_at = now()
WHERE offering_id = o.id AND status IN ('active', 'waitlisted');
GET DIAGNOSTICS v_count = ROW_COUNT;
UPDATE offering SET enrolled_count = 0, waitlist_count = 0 WHERE id = o.id;
RETURN v_count;
END
$$;
--> statement-breakpoint
ALTER TABLE offering_registration_window ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_registration_window FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_registration_policy ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_registration_policy FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_member ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_member FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_member_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_member_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON offering_registration_window, offering_registration_policy, offering_member, offering_member_event FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_registration_window, offering_registration_policy TO app_rls;
--> statement-breakpoint
GRANT SELECT ON offering_member, offering_member_event TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_registration_window, offering_registration_policy, offering_member,
offering_member_event TO neon_service;
--> statement-breakpoint
CREATE POLICY offering_window_read ON offering_registration_window
FOR SELECT TO app_rls
USING (
app_has_school_capability(school_id, 'offering.manage', kind::text)
OR (status <> 'draft' AND app_is_school_member(school_id))
);
--> statement-breakpoint
CREATE POLICY offering_window_write ON offering_registration_window
FOR ALL TO app_rls
USING (app_has_school_capability(school_id, 'offering.manage', kind::text))
WITH CHECK (app_has_school_capability(school_id, 'offering.manage', kind::text));
--> statement-breakpoint
CREATE POLICY offering_policy_read ON offering_registration_policy
FOR SELECT TO app_rls USING (app_is_school_member(school_id));
--> statement-breakpoint
CREATE POLICY offering_policy_write ON offering_registration_policy
FOR ALL TO app_rls
USING (app_has_school_capability(school_id, 'offering.manage', kind::text))
WITH CHECK (app_has_school_capability(school_id, 'offering.manage', kind::text));
--> statement-breakpoint
CREATE POLICY offering_member_read ON offering_member
FOR SELECT TO app_rls
USING (
app_can_manage_offering(offering_id)
OR app_is_offering_staff(offering_id, 'read')
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
CREATE POLICY offering_member_event_read ON offering_member_event
FOR SELECT TO app_rls
USING (
app_can_manage_offering(offering_id)
OR app_is_offering_staff(offering_id, 'read')
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_registration_window
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_registration_window.school_id))
WITH CHECK (app_host_allows_school(offering_registration_window.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_registration_policy
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_registration_policy.school_id))
WITH CHECK (app_host_allows_school(offering_registration_policy.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_member
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_member.school_id))
WITH CHECK (app_host_allows_school(offering_member.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_member_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_member_event.school_id))
WITH CHECK (app_host_allows_school(offering_member_event.school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_student_home(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_student_eligible(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_window_open(uuid, uuid, text) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_policy_for(uuid, text, uuid) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_student_load(uuid, text, uuid, offering_count_scope) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_meeting_overlap(uuid, uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_lock_student(uuid, uuid, text, uuid, boolean) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_event(offering, uuid, uuid, text, text, jsonb) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_register(uuid, uuid, text, text[], jsonb, offering_member_source) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_withdraw(uuid, text, boolean) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_promote_next(uuid, boolean) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_switch(uuid, uuid, jsonb) FROM PUBLIC;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_release_all(uuid, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_register(uuid, uuid, text, text[], jsonb, offering_member_source) TO app_rls, neon_service;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_withdraw(uuid, text, boolean) TO app_rls, neon_service;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_promote_next(uuid, boolean) TO app_rls, neon_service;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_switch(uuid, uuid, jsonb) TO app_rls, neon_service;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_release_all(uuid, text) TO app_rls, neon_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_preview(p_offering_id uuid, p_student_id uuid)
RETURNS TABLE (
eligible boolean, window_id uuid, withdraw_open boolean, max_periods_per_week integer, max_offerings integer,
load_periods integer, load_offerings integer, allow_schedule_overlap boolean, db_overlap boolean
) LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
o offering%ROWTYPE;
v_policy record;
v_load record;
BEGIN
SELECT * INTO o FROM offering WHERE id = p_offering_id;
IF o.id IS NULL OR NOT app_host_allows_school(o.school_id) THEN RETURN; END IF;
IF NOT (p_student_id IN (SELECT app_linked_student_ids()) OR app_has_school_capability(o.school_id, 'offering.manage', o.kind::text)) THEN
RETURN;
END IF;
SELECT * INTO v_policy FROM app_offering_policy_for(o.academic_term_id, o.kind::text, p_student_id);
SELECT * INTO v_load FROM app_offering_student_load(o.academic_term_id, o.kind::text, p_student_id, COALESCE(v_policy.count_scope, 'term'));
RETURN QUERY SELECT
app_offering_student_eligible(o.id, p_student_id),
app_offering_window_open(o.id, p_student_id, 'register'),
app_offering_window_open(o.id, p_student_id, 'withdraw') IS NOT NULL,
v_policy.max_periods_per_week, v_policy.max_offerings, v_load.periods, v_load.offerings,
COALESCE(v_policy.allow_schedule_overlap, false),
app_offering_meeting_overlap(o.id, p_student_id, NULL);
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_preview(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_preview(uuid, uuid) TO app_rls, neon_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_offering_roster(p_offering_id uuid, p_on_date date)
RETURNS TABLE (
member_id uuid, student_id uuid, status offering_member_status, waitlist_position integer, source offering_member_source,
joined_at timestamptz, effective_from date, effective_to date, prefix text, first_name text, last_name text,
student_number text, classroom_id uuid, education_level education_level, grade_number integer, room_number integer,
classroom_name text, enrollment_number integer
) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT m.id, m.student_id, m.status, m.waitlist_position, m.source, m.joined_at, m.effective_from, m.effective_to,
s.prefix, s.first_name, s.last_name, s.student_number, h.id, h.education_level, h.grade_number, h.room_number, h.name, h.number
FROM offering_member m
JOIN offering o ON o.id = m.offering_id
JOIN student s ON s.id = m.student_id
LEFT JOIN LATERAL (
SELECT c.id, c.education_level, c.grade_number, c.room_number, c.name, e.number
FROM enrollment e JOIN classroom c ON c.id = e.classroom_id
WHERE e.student_id = m.student_id AND c.academic_term_id = o.academic_term_id
AND (e.status = 'active' OR (p_on_date IS NOT NULL AND e.start_date <= p_on_date AND (e.end_date IS NULL OR e.end_date >= p_on_date)))
ORDER BY (e.status = 'active') DESC, e.created_at DESC
LIMIT 1
) h ON true
WHERE m.offering_id = p_offering_id
AND app_host_allows_school(o.school_id)
AND (app_can_manage_offering(o.id) OR app_is_offering_staff(o.id, 'read'))
AND (
p_on_date IS NULL
OR (m.status IN ('active', 'withdrawn', 'removed') AND m.effective_from <= p_on_date AND (m.effective_to IS NULL OR m.effective_to >= p_on_date)
AND m.status <> 'waitlisted')
)
ORDER BY h.education_level, h.grade_number, h.room_number, h.number NULLS LAST, s.first_name
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_roster(uuid, date) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_offering_roster(uuid, date) TO app_rls, neon_service;

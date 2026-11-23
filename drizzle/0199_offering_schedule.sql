CREATE TABLE offering_block (
id uuid PRIMARY KEY DEFAULT uuidv7(),
school_id uuid NOT NULL REFERENCES school(id),
academic_term_id uuid NOT NULL REFERENCES academic_term(id),
kind offering_kind,
label text NOT NULL,
day_of_week integer NOT NULL,
period_nos integer[] NOT NULL,
bell_template_id uuid REFERENCES bell_template(id),
scope_education_level education_level,
scope_grade_from integer,
scope_grade_to integer,
created_by uuid NOT NULL REFERENCES account(id),
updated_by uuid REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_block_scope_uq UNIQUE (id, school_id, academic_term_id),
CONSTRAINT offering_block_day_ck CHECK (day_of_week BETWEEN 1 AND 5),
CONSTRAINT offering_block_periods_ck CHECK (
cardinality(period_nos) BETWEEN 1 AND 8 AND array_ndims(period_nos) = 1
AND array_position(period_nos, NULL) IS NULL AND 0 < ALL(period_nos)
),
CONSTRAINT offering_block_grade_ck CHECK (
(scope_grade_from IS NULL OR scope_education_level IS NOT NULL)
AND (scope_grade_to IS NULL OR (scope_grade_from IS NOT NULL AND scope_grade_to >= scope_grade_from))
)
);
--> statement-breakpoint
CREATE INDEX offering_block_term_idx ON offering_block (school_id, academic_term_id);
--> statement-breakpoint
CREATE TABLE offering_block_classroom (
id uuid PRIMARY KEY DEFAULT uuidv7(),
block_id uuid NOT NULL REFERENCES offering_block(id) ON DELETE CASCADE,
school_id uuid NOT NULL,
classroom_id uuid NOT NULL REFERENCES classroom(id) ON DELETE CASCADE,
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_block_classroom_uq UNIQUE (block_id, classroom_id)
);
--> statement-breakpoint
CREATE INDEX offering_block_classroom_classroom_idx ON offering_block_classroom (classroom_id);
--> statement-breakpoint
ALTER TABLE template_lock ADD COLUMN offering_block_id uuid REFERENCES offering_block(id) ON DELETE CASCADE;
--> statement-breakpoint
CREATE INDEX template_lock_offering_block_idx ON template_lock (offering_block_id) WHERE offering_block_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE offering ADD COLUMN block_id uuid REFERENCES offering_block(id) ON DELETE SET NULL;
--> statement-breakpoint
CREATE TABLE offering_meeting (
id uuid PRIMARY KEY DEFAULT uuidv7(),
offering_id uuid NOT NULL,
school_id uuid NOT NULL,
academic_term_id uuid NOT NULL,
block_id uuid REFERENCES offering_block(id) ON DELETE SET NULL,
day_of_week integer NOT NULL,
period_no integer NOT NULL,
bell_template_id uuid REFERENCES bell_template(id),
room_id uuid REFERENCES room(id),
effective_from date,
effective_to date,
created_by uuid NOT NULL REFERENCES account(id),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT offering_meeting_offering_fk FOREIGN KEY (offering_id, school_id, academic_term_id)
REFERENCES offering (id, school_id, academic_term_id) ON DELETE CASCADE,
CONSTRAINT offering_meeting_day_ck CHECK (day_of_week BETWEEN 1 AND 5),
CONSTRAINT offering_meeting_period_ck CHECK (period_no >= 1),
CONSTRAINT offering_meeting_range_ck CHECK (effective_to IS NULL OR effective_from IS NULL OR effective_to >= effective_from)
);
--> statement-breakpoint
CREATE UNIQUE INDEX offering_meeting_cell_uq ON offering_meeting (offering_id, day_of_week, period_no) WHERE effective_to IS NULL;
--> statement-breakpoint
CREATE INDEX offering_meeting_term_idx ON offering_meeting (school_id, academic_term_id, day_of_week);
--> statement-breakpoint
CREATE INDEX offering_meeting_room_idx ON offering_meeting (room_id, day_of_week) WHERE room_id IS NOT NULL;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_meeting()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF NEW.block_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM offering_block b
WHERE b.id = NEW.block_id AND b.school_id = NEW.school_id AND b.academic_term_id = NEW.academic_term_id
AND b.day_of_week = NEW.day_of_week AND NEW.period_no = ANY (b.period_nos)
) THEN
RAISE EXCEPTION 'offering_meeting_outside_block' USING ERRCODE = 'check_violation';
END IF;
IF NEW.room_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM room r WHERE r.id = NEW.room_id AND r.school_id = NEW.school_id) THEN
RAISE EXCEPTION 'offering_meeting_room_scope' USING ERRCODE = 'check_violation';
END IF;
IF NEW.bell_template_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM bell_template bt WHERE bt.id = NEW.bell_template_id AND bt.school_id = NEW.school_id
) THEN
RAISE EXCEPTION 'offering_meeting_bell_scope' USING ERRCODE = 'check_violation';
END IF;
NEW.updated_at := now();
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_meeting_guard
BEFORE INSERT OR UPDATE ON offering_meeting
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_meeting();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_block_classroom()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM offering_block b JOIN classroom c ON c.id = NEW.classroom_id
WHERE b.id = NEW.block_id AND b.school_id = NEW.school_id AND c.school_id = NEW.school_id
AND c.academic_term_id = b.academic_term_id
) THEN
RAISE EXCEPTION 'offering_block_classroom_scope' USING ERRCODE = 'check_violation';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_block_classroom_guard
BEFORE INSERT OR UPDATE ON offering_block_classroom
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_block_classroom();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_guard_offering_block_ref()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF NEW.block_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM offering_block b
WHERE b.id = NEW.block_id AND b.school_id = NEW.school_id AND b.academic_term_id = NEW.academic_term_id
AND (b.kind IS NULL OR b.kind = NEW.kind)
) THEN
RAISE EXCEPTION 'offering_block_scope' USING ERRCODE = 'check_violation';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
CREATE TRIGGER offering_block_ref_guard
BEFORE INSERT OR UPDATE OF block_id ON offering
FOR EACH ROW EXECUTE FUNCTION app_guard_offering_block_ref();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_is_school_member(p_school_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
SELECT p_school_id IS NOT NULL AND app_host_allows_school(p_school_id) AND (
app_can_manage_school(p_school_id)
OR p_school_id IN (SELECT app_teacher_school_ids())
OR app_is_school_linked_student(p_school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_is_school_member(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.app_is_school_member(uuid) TO app_rls, neon_service;
--> statement-breakpoint
ALTER TABLE offering_block ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_block FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_block_classroom ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_block_classroom FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_meeting ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE offering_meeting FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON offering_block, offering_block_classroom, offering_meeting FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_block, offering_block_classroom, offering_meeting TO app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON offering_block, offering_block_classroom, offering_meeting TO neon_service;
--> statement-breakpoint
CREATE POLICY offering_block_read ON offering_block
FOR SELECT TO app_rls USING (app_is_school_member(school_id));
--> statement-breakpoint
CREATE POLICY offering_block_write ON offering_block
FOR ALL TO app_rls USING (app_can_manage_school(school_id)) WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY offering_block_classroom_read ON offering_block_classroom
FOR SELECT TO app_rls USING (app_is_school_member(school_id));
--> statement-breakpoint
CREATE POLICY offering_block_classroom_write ON offering_block_classroom
FOR ALL TO app_rls USING (app_can_manage_school(school_id)) WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
CREATE POLICY offering_meeting_read ON offering_meeting
FOR SELECT TO app_rls USING (app_is_school_member(school_id));
--> statement-breakpoint
CREATE POLICY offering_meeting_write ON offering_meeting
FOR ALL TO app_rls USING (app_can_manage_offering(offering_id)) WITH CHECK (app_can_manage_offering(offering_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_block
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_block.school_id))
WITH CHECK (app_host_allows_school(offering_block.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_block_classroom
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_block_classroom.school_id))
WITH CHECK (app_host_allows_school(offering_block_classroom.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.offering_meeting
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(offering_meeting.school_id))
WITH CHECK (app_host_allows_school(offering_meeting.school_id));

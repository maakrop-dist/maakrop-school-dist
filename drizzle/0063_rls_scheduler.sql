CREATE OR REPLACE FUNCTION app_can_read_timetable_draft(p_draft_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM timetable_draft d
WHERE d.id = p_draft_id
AND app_can_read_school_catalog(d.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_timetable_draft(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_timetable_draft(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_timetable_draft(p_draft_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM timetable_draft d
WHERE d.id = p_draft_id
AND app_can_manage_school(d.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_timetable_draft(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_timetable_draft(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_bell_template(p_bell_template_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM bell_template bt
WHERE bt.id = p_bell_template_id
AND app_can_read_school_catalog(bt.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_bell_template(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_bell_template(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_manage_bell_template(p_bell_template_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM bell_template bt
WHERE bt.id = p_bell_template_id
AND app_can_manage_school(bt.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_bell_template(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_bell_template(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE building ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE building FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS building_app_read ON building;
--> statement-breakpoint
CREATE POLICY building_app_read ON building
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS building_app_insert ON building;
--> statement-breakpoint
CREATE POLICY building_app_insert ON building
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS building_app_update ON building;
--> statement-breakpoint
CREATE POLICY building_app_update ON building
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS building_app_delete ON building;
--> statement-breakpoint
CREATE POLICY building_app_delete ON building
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE room ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE room FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS room_app_read ON room;
--> statement-breakpoint
CREATE POLICY room_app_read ON room
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS room_app_insert ON room;
--> statement-breakpoint
CREATE POLICY room_app_insert ON room
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS room_app_update ON room;
--> statement-breakpoint
CREATE POLICY room_app_update ON room
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS room_app_delete ON room;
--> statement-breakpoint
CREATE POLICY room_app_delete ON room
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE bell_template ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE bell_template FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS bell_template_app_read ON bell_template;
--> statement-breakpoint
CREATE POLICY bell_template_app_read ON bell_template
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS bell_template_app_insert ON bell_template;
--> statement-breakpoint
CREATE POLICY bell_template_app_insert ON bell_template
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS bell_template_app_update ON bell_template;
--> statement-breakpoint
CREATE POLICY bell_template_app_update ON bell_template
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS bell_template_app_delete ON bell_template;
--> statement-breakpoint
CREATE POLICY bell_template_app_delete ON bell_template
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE bell_period ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE bell_period FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS bell_period_app_read ON bell_period;
--> statement-breakpoint
CREATE POLICY bell_period_app_read ON bell_period
FOR SELECT TO app_rls
USING (app_can_read_bell_template(bell_template_id));
--> statement-breakpoint
DROP POLICY IF EXISTS bell_period_app_insert ON bell_period;
--> statement-breakpoint
CREATE POLICY bell_period_app_insert ON bell_period
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_bell_template(bell_template_id));
--> statement-breakpoint
DROP POLICY IF EXISTS bell_period_app_update ON bell_period;
--> statement-breakpoint
CREATE POLICY bell_period_app_update ON bell_period
FOR UPDATE TO app_rls
USING (app_can_manage_bell_template(bell_template_id))
WITH CHECK (app_can_manage_bell_template(bell_template_id));
--> statement-breakpoint
DROP POLICY IF EXISTS bell_period_app_delete ON bell_period;
--> statement-breakpoint
CREATE POLICY bell_period_app_delete ON bell_period
FOR DELETE TO app_rls
USING (app_can_manage_bell_template(bell_template_id));
--> statement-breakpoint
ALTER TABLE scheduling_requirement ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE scheduling_requirement FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS scheduling_requirement_app_read ON scheduling_requirement;
--> statement-breakpoint
CREATE POLICY scheduling_requirement_app_read ON scheduling_requirement
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS scheduling_requirement_app_insert ON scheduling_requirement;
--> statement-breakpoint
CREATE POLICY scheduling_requirement_app_insert ON scheduling_requirement
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_school(school_id)
OR app_can_manage_assignment_record(teaching_assignment_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS scheduling_requirement_app_update ON scheduling_requirement;
--> statement-breakpoint
CREATE POLICY scheduling_requirement_app_update ON scheduling_requirement
FOR UPDATE TO app_rls
USING (
app_can_manage_school(school_id)
OR app_can_manage_assignment_record(teaching_assignment_id)
)
WITH CHECK (
app_can_manage_school(school_id)
OR app_can_manage_assignment_record(teaching_assignment_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS scheduling_requirement_app_delete ON scheduling_requirement;
--> statement-breakpoint
CREATE POLICY scheduling_requirement_app_delete ON scheduling_requirement
FOR DELETE TO app_rls
USING (
app_can_manage_school(school_id)
OR app_can_manage_assignment_record(teaching_assignment_id)
);
--> statement-breakpoint
ALTER TABLE timetable_draft ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE timetable_draft FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_draft_app_read ON timetable_draft;
--> statement-breakpoint
CREATE POLICY timetable_draft_app_read ON timetable_draft
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_draft_app_insert ON timetable_draft;
--> statement-breakpoint
CREATE POLICY timetable_draft_app_insert ON timetable_draft
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_draft_app_update ON timetable_draft;
--> statement-breakpoint
CREATE POLICY timetable_draft_app_update ON timetable_draft
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS timetable_draft_app_delete ON timetable_draft;
--> statement-breakpoint
CREATE POLICY timetable_draft_app_delete ON timetable_draft
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE draft_slot ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE draft_slot FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS draft_slot_app_read ON draft_slot;
--> statement-breakpoint
CREATE POLICY draft_slot_app_read ON draft_slot
FOR SELECT TO app_rls
USING (app_can_read_timetable_draft(draft_id));
--> statement-breakpoint
DROP POLICY IF EXISTS draft_slot_app_insert ON draft_slot;
--> statement-breakpoint
CREATE POLICY draft_slot_app_insert ON draft_slot
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_timetable_draft(draft_id));
--> statement-breakpoint
DROP POLICY IF EXISTS draft_slot_app_update ON draft_slot;
--> statement-breakpoint
CREATE POLICY draft_slot_app_update ON draft_slot
FOR UPDATE TO app_rls
USING (app_can_manage_timetable_draft(draft_id))
WITH CHECK (app_can_manage_timetable_draft(draft_id));
--> statement-breakpoint
DROP POLICY IF EXISTS draft_slot_app_delete ON draft_slot;
--> statement-breakpoint
CREATE POLICY draft_slot_app_delete ON draft_slot
FOR DELETE TO app_rls
USING (app_can_manage_timetable_draft(draft_id));
--> statement-breakpoint
ALTER TABLE schedule_claim ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE schedule_claim FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_claim_app_read ON schedule_claim;
--> statement-breakpoint
CREATE POLICY schedule_claim_app_read ON schedule_claim
FOR SELECT TO app_rls
USING (app_can_read_timetable_draft(draft_id));
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_claim_app_insert ON schedule_claim;
--> statement-breakpoint
CREATE POLICY schedule_claim_app_insert ON schedule_claim
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_timetable_draft(draft_id));
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_claim_app_update ON schedule_claim;
--> statement-breakpoint
CREATE POLICY schedule_claim_app_update ON schedule_claim
FOR UPDATE TO app_rls
USING (app_can_manage_timetable_draft(draft_id))
WITH CHECK (app_can_manage_timetable_draft(draft_id));
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_claim_app_delete ON schedule_claim;
--> statement-breakpoint
CREATE POLICY schedule_claim_app_delete ON schedule_claim
FOR DELETE TO app_rls
USING (app_can_manage_timetable_draft(draft_id));
--> statement-breakpoint
ALTER TABLE schedule_job ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE schedule_job FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_job_app_read ON schedule_job;
--> statement-breakpoint
CREATE POLICY schedule_job_app_read ON schedule_job
FOR SELECT TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_job_app_insert ON schedule_job;
--> statement-breakpoint
CREATE POLICY schedule_job_app_insert ON schedule_job
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_job_app_update ON schedule_job;
--> statement-breakpoint
CREATE POLICY schedule_job_app_update ON schedule_job
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS schedule_job_app_delete ON schedule_job;
--> statement-breakpoint
CREATE POLICY schedule_job_app_delete ON schedule_job
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE teacher_availability ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teacher_availability FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_availability_app_read ON teacher_availability;
--> statement-breakpoint
CREATE POLICY teacher_availability_app_read ON teacher_availability
FOR SELECT TO app_rls
USING (app_can_read_school_catalog(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_availability_app_insert ON teacher_availability;
--> statement-breakpoint
CREATE POLICY teacher_availability_app_insert ON teacher_availability
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_availability_app_update ON teacher_availability;
--> statement-breakpoint
CREATE POLICY teacher_availability_app_update ON teacher_availability
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_availability_app_delete ON teacher_availability;
--> statement-breakpoint
CREATE POLICY teacher_availability_app_delete ON teacher_availability
FOR DELETE TO app_rls
USING (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE timetable_slot_history FORCE ROW LEVEL SECURITY;

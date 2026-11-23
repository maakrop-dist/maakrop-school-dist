ALTER TABLE school
ADD COLUMN default_instructional_weeks integer DEFAULT 20 NOT NULL;
--> statement-breakpoint
ALTER TABLE school
ADD CONSTRAINT school_default_instructional_weeks_ck
CHECK (default_instructional_weeks BETWEEN 1 AND 60);
--> statement-breakpoint
COMMENT ON COLUMN school.default_instructional_weeks IS
'Visible School default used when setting a term instructional-week count; not an implicit confirmed term value';
--> statement-breakpoint
ALTER TABLE academic_term
ADD COLUMN instructional_weeks integer;
--> statement-breakpoint
ALTER TABLE academic_term
ADD CONSTRAINT academic_term_instructional_weeks_ck
CHECK (instructional_weeks IS NULL OR instructional_weeks BETWEEN 1 AND 60);
--> statement-breakpoint
COMMENT ON COLUMN academic_term.instructional_weeks IS
'Registrar-confirmed instructional weeks for this term; NULL means not confirmed';
--> statement-breakpoint
ALTER TABLE scheduling_requirement
ADD COLUMN calculation_source text DEFAULT 'legacy' NOT NULL;
--> statement-breakpoint
ALTER TABLE scheduling_requirement
ADD COLUMN calculation_policy_version text;
--> statement-breakpoint
ALTER TABLE scheduling_requirement
ADD COLUMN calculation_inputs jsonb;
--> statement-breakpoint
ALTER TABLE scheduling_requirement
ADD CONSTRAINT scheduling_requirement_calculation_source_ck
CHECK (calculation_source IN ('credit_policy', 'manual', 'legacy'));
--> statement-breakpoint
COMMENT ON COLUMN scheduling_requirement.calculation_source IS
'Origin of periods_per_week. Separate from source, which identifies teacher vs registrar authorship.';
--> statement-breakpoint
ALTER TABLE teaching_assignment_request
ADD COLUMN calculation_source text DEFAULT 'legacy' NOT NULL;
--> statement-breakpoint
ALTER TABLE teaching_assignment_request
ADD COLUMN calculation_policy_version text;
--> statement-breakpoint
ALTER TABLE teaching_assignment_request
ADD COLUMN calculation_inputs jsonb;
--> statement-breakpoint
ALTER TABLE teaching_assignment_request
ADD CONSTRAINT teaching_assignment_request_calculation_source_ck
CHECK (calculation_source IN ('credit_policy', 'manual', 'legacy'));
--> statement-breakpoint
COMMENT ON COLUMN teaching_assignment_request.calculation_source IS
'Origin of requested periods_per_week; preserved when an approved request becomes a scheduling requirement.';
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_guard_academic_term_instructional_weeks()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF NEW.school_id IS NOT NULL
AND NEW.instructional_weeks IS DISTINCT FROM OLD.instructional_weeks THEN
PERFORM app_lock_scheduling_term(NEW.school_id, NEW.id);
NEW.scheduling_revision := OLD.scheduling_revision + 1;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_guard_academic_term_instructional_weeks() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER academic_term_instructional_weeks_guard
BEFORE UPDATE OF instructional_weeks ON academic_term
FOR EACH ROW EXECUTE FUNCTION app_guard_academic_term_instructional_weeks();

CREATE OR REPLACE FUNCTION public.app_offering_waitlist_compact()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
IF OLD.status = 'waitlisted' AND OLD.waitlist_position IS NOT NULL
AND (NEW.status IS DISTINCT FROM 'waitlisted' OR NEW.waitlist_position IS NULL) THEN
UPDATE offering_member
SET waitlist_position = waitlist_position - 1
WHERE offering_id = OLD.offering_id
AND status = 'waitlisted'
AND waitlist_position > OLD.waitlist_position;
END IF;
RETURN NULL;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.app_offering_waitlist_compact() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER offering_member_waitlist_compact
AFTER UPDATE OF status, waitlist_position ON offering_member
FOR EACH ROW EXECUTE FUNCTION app_offering_waitlist_compact();

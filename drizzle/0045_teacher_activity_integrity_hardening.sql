CREATE OR REPLACE FUNCTION app_assert_activity_event_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP = 'UPDATE' THEN
IF NEW.workspace_id IS DISTINCT FROM OLD.workspace_id
OR NEW.school_id IS DISTINCT FROM OLD.school_id
OR NEW.academic_term_id IS DISTINCT FROM OLD.academic_term_id
OR NEW.creator_teacher_membership_id IS DISTINCT FROM OLD.creator_teacher_membership_id THEN
RAISE EXCEPTION 'activity event identity is immutable' USING ERRCODE = '23514';
END IF;
IF NOT (
NEW.status = OLD.status
OR (OLD.status = 'draft' AND NEW.status IN ('published', 'cancelled'))
OR (OLD.status = 'published' AND NEW.status IN ('closed', 'cancelled'))
) THEN
RAISE EXCEPTION 'invalid activity event status transition' USING ERRCODE = '23514';
END IF;
IF OLD.status <> 'draft' AND (
NEW.name IS DISTINCT FROM OLD.name
OR NEW.description IS DISTINCT FROM OLD.description
OR NEW.location IS DISTINCT FROM OLD.location
OR NEW.all_day IS DISTINCT FROM OLD.all_day
OR NEW.starts_at IS DISTINCT FROM OLD.starts_at
OR NEW.ends_at IS DISTINCT FROM OLD.ends_at
) THEN
RAISE EXCEPTION 'published activity details are immutable' USING ERRCODE = '23514';
END IF;
IF NEW.participant_version < OLD.participant_version
OR (OLD.status = 'draft' AND NEW.status = 'published'
AND NEW.participant_version <> OLD.participant_version + 1)
OR (NEW.status = OLD.status AND NEW.participant_version <> OLD.participant_version) THEN
RAISE EXCEPTION 'invalid activity participant version' USING ERRCODE = '23514';
END IF;
IF OLD.published_at IS NOT NULL AND NEW.published_at IS DISTINCT FROM OLD.published_at THEN
RAISE EXCEPTION 'activity published timestamp is immutable' USING ERRCODE = '23514';
END IF;
IF OLD.closed_at IS NOT NULL AND NEW.closed_at IS DISTINCT FROM OLD.closed_at THEN
RAISE EXCEPTION 'activity closed timestamp is immutable' USING ERRCODE = '23514';
END IF;
IF OLD.cancelled_at IS NOT NULL AND NEW.cancelled_at IS DISTINCT FROM OLD.cancelled_at THEN
RAISE EXCEPTION 'activity cancelled timestamp is immutable' USING ERRCODE = '23514';
END IF;
END IF;
IF NOT app_valid_activity_event_scope(
NEW.workspace_id,
NEW.school_id,
NEW.academic_term_id,
NEW.creator_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity event scope mismatch' USING ERRCODE = '23514';
END IF;
IF NEW.status = 'published' AND NEW.published_at IS NULL THEN
RAISE EXCEPTION 'published activity requires published_at' USING ERRCODE = '23514';
END IF;
IF NEW.status = 'closed' AND NEW.closed_at IS NULL THEN
RAISE EXCEPTION 'closed activity requires closed_at' USING ERRCODE = '23514';
END IF;
IF NEW.status = 'cancelled' AND NEW.cancelled_at IS NULL THEN
RAISE EXCEPTION 'cancelled activity requires cancelled_at' USING ERRCODE = '23514';
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_activity_event_scope() FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_assert_activity_participant_scope()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
IF TG_OP = 'INSERT' THEN
IF NOT app_valid_activity_participant_scope(
NEW.event_id,
NEW.student_id,
NEW.classroom_id,
NEW.marked_by_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity participant scope mismatch' USING ERRCODE = '23514';
END IF;
ELSE
IF NEW.event_id IS DISTINCT FROM OLD.event_id
OR NEW.student_id IS DISTINCT FROM OLD.student_id
OR NEW.classroom_id IS DISTINCT FROM OLD.classroom_id
OR NEW.source_rules IS DISTINCT FROM OLD.source_rules THEN
RAISE EXCEPTION 'activity participant snapshot identity is immutable' USING ERRCODE = '23514';
END IF;
IF NOT app_valid_activity_participant_marking(
NEW.event_id,
NEW.marked_by_teacher_membership_id
) THEN
RAISE EXCEPTION 'activity participant marker mismatch' USING ERRCODE = '23514';
END IF;
END IF;
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_assert_activity_participant_scope() FROM PUBLIC;

ALTER TABLE teaching_plan_email_policy ADD COLUMN submission_due boolean NOT NULL DEFAULT false;
ALTER TABLE teaching_plan_email_policy ADD COLUMN review_due boolean NOT NULL DEFAULT false;
ALTER TABLE teaching_plan_reminder ADD CONSTRAINT teaching_plan_reminder_identity_uq UNIQUE(id,school_id);
ALTER TABLE teaching_plan_review_reminder ADD CONSTRAINT teaching_plan_review_reminder_identity_uq UNIQUE(id,school_id);
ALTER TABLE teaching_plan_obligation ADD CONSTRAINT teaching_plan_obligation_identity_uq UNIQUE(id,school_id);
--> statement-breakpoint
CREATE TABLE teaching_plan_reminder_email_outbox (
id uuid PRIMARY KEY CONSTRAINT teaching_plan_reminder_email_notice_fk REFERENCES notification(id) ON DELETE CASCADE,school_id uuid NOT NULL,
recipient_account_id uuid NOT NULL CONSTRAINT teaching_plan_reminder_email_recipient_fk REFERENCES account(id),submission_reminder_id uuid,review_reminder_id uuid,obligation_id uuid,
phase_offset integer NOT NULL CHECK(phase_offset IN(-3,0,1)),kind text NOT NULL CHECK(kind IN('submission_due','review_due')),
title text NOT NULL,due_date date NOT NULL,
status text NOT NULL DEFAULT 'pending' CHECK(status IN('pending','accepted','cancelled','needs_attention')),
created_at timestamptz NOT NULL DEFAULT now(),attempted_at timestamptz,accepted_at timestamptz,
lease_until timestamptz,lease_token uuid,attempts integer NOT NULL DEFAULT 0 CHECK(attempts>=0),payload jsonb,provider_id text,run_id text,
CONSTRAINT teaching_plan_reminder_email_submission_fk FOREIGN KEY(submission_reminder_id,school_id) REFERENCES teaching_plan_reminder(id,school_id),
CONSTRAINT teaching_plan_reminder_email_review_fk FOREIGN KEY(review_reminder_id,school_id) REFERENCES teaching_plan_review_reminder(id,school_id),
CONSTRAINT teaching_plan_reminder_email_obligation_fk FOREIGN KEY(obligation_id,school_id) REFERENCES teaching_plan_obligation(id,school_id),
CONSTRAINT teaching_plan_reminder_email_source_ck CHECK((kind='submission_due' AND submission_reminder_id IS NOT NULL AND obligation_id IS NOT NULL AND review_reminder_id IS NULL) OR (kind='review_due' AND review_reminder_id IS NOT NULL AND submission_reminder_id IS NULL AND obligation_id IS NULL))
);
CREATE INDEX teaching_plan_reminder_email_school_idx ON teaching_plan_reminder_email_outbox(school_id,created_at,id);
CREATE INDEX teaching_plan_reminder_email_submission_idx ON teaching_plan_reminder_email_outbox(submission_reminder_id,phase_offset);
CREATE INDEX teaching_plan_reminder_email_review_idx ON teaching_plan_reminder_email_outbox(review_reminder_id,phase_offset);
--> statement-breakpoint
CREATE FUNCTION app_plan_reminder_email_enqueue() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
DECLARE sid uuid;oid uuid;schedule_id uuid;phase integer;due date;label text;
BEGIN
IF current_user<>'maakrop_service' OR NEW.audience<>'teacher' OR NEW.event_type NOT IN('teaching_plan_due','teaching_plan_review_due') THEN RETURN NEW; END IF;
sid:=(NEW.payload->>'planSchoolId')::uuid;
IF NEW.event_type='teaching_plan_due' THEN
IF NOT EXISTS(SELECT 1 FROM teaching_plan_email_policy WHERE school_id=sid AND submission_due) THEN RETURN NEW; END IF;
oid:=(NEW.payload->>'planObligationId')::uuid;
SELECT s.id,x.val::integer,c.due_date,c.title INTO schedule_id,phase,due,label
FROM teaching_plan_reminder s JOIN teaching_plan_cycle c ON c.id=s.cycle_id AND c.school_id=s.school_id
JOIN teaching_plan_obligation o ON o.cycle_id=c.id AND o.school_id=c.school_id
JOIN teacher_membership m ON m.id=o.teacher_membership_id AND m.account_id=NEW.recipient_account_id
CROSS JOIN LATERAL jsonb_array_elements_text(s.offsets) x(val)
WHERE s.school_id=sid AND s.cancelled_at IS NULL AND o.id=oid AND o.plan_id IS NULL AND o.exempted_at IS NULL AND c.closed_at IS NULL
AND NEW.dedupe_key='teaching-plan:due:'||c.id||':'||x.val||':'||NEW.recipient_account_id;
IF schedule_id IS NOT NULL THEN
INSERT INTO teaching_plan_reminder_email_outbox(id,school_id,recipient_account_id,submission_reminder_id,obligation_id,phase_offset,kind,title,due_date)
VALUES(NEW.id,sid,NEW.recipient_account_id,schedule_id,oid,phase,'submission_due',label,due) ON CONFLICT DO NOTHING;
END IF;
ELSE
IF NOT EXISTS(SELECT 1 FROM teaching_plan_email_policy WHERE school_id=sid AND review_due) THEN RETURN NEW; END IF;
SELECT s.id,x.val::integer,d.due_date,v.snapshot->>'title' INTO schedule_id,phase,due,label
FROM teaching_plan_review_reminder s JOIN teaching_plan_review_deadline d ON d.id=s.deadline_id AND d.school_id=s.school_id
JOIN teaching_plan_review_task t ON t.id=d.task_id AND t.reviewer_account_id=NEW.recipient_account_id
JOIN teaching_plan_version v ON v.id=t.version_id AND v.school_id=s.school_id
CROSS JOIN LATERAL jsonb_array_elements_text(s.offsets) x(val)
WHERE s.school_id=sid AND s.cancelled_at IS NULL
AND t.id=(NEW.payload->>'planReviewTaskId')::uuid AND v.id=(NEW.payload->>'planVersionId')::uuid
AND NEW.dedupe_key='teaching-plan:review-due:'||d.id||':'||x.val||':'||NEW.recipient_account_id;
IF schedule_id IS NOT NULL THEN
INSERT INTO teaching_plan_reminder_email_outbox(id,school_id,recipient_account_id,review_reminder_id,phase_offset,kind,title,due_date)
VALUES(NEW.id,sid,NEW.recipient_account_id,schedule_id,phase,'review_due',label,due) ON CONFLICT DO NOTHING;
END IF;
END IF;
RETURN NEW;
END $$;
CREATE TRIGGER teaching_plan_reminder_email_enqueue AFTER INSERT ON notification FOR EACH ROW EXECUTE FUNCTION app_plan_reminder_email_enqueue();
--> statement-breakpoint
CREATE FUNCTION app_plan_reminder_email_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
IF current_user<>'maakrop_service' THEN RAISE EXCEPTION 'reminder_email_forbidden'; END IF;
IF (to_jsonb(NEW)-ARRAY['status','attempted_at','accepted_at','lease_until','lease_token','attempts','payload','provider_id','run_id'])<>(to_jsonb(OLD)-ARRAY['status','attempted_at','accepted_at','lease_until','lease_token','attempts','payload','provider_id','run_id'])
OR (NEW.payload IS NOT NULL AND NEW.payload IS DISTINCT FROM OLD.payload AND (OLD.payload IS NOT NULL OR OLD.status<>'pending'))
OR (OLD.attempted_at IS NOT NULL AND NEW.attempted_at IS DISTINCT FROM OLD.attempted_at)
OR (OLD.status<>'pending' AND (to_jsonb(NEW)-'payload') IS DISTINCT FROM (to_jsonb(OLD)-'payload'))
THEN RAISE EXCEPTION 'reminder_email_immutable'; END IF;
RETURN NEW;
END $$;
CREATE TRIGGER teaching_plan_reminder_email_guard BEFORE UPDATE ON teaching_plan_reminder_email_outbox FOR EACH ROW EXECUTE FUNCTION app_plan_reminder_email_guard();
--> statement-breakpoint
ALTER TABLE teaching_plan_reminder_email_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_reminder_email_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON teaching_plan_reminder_email_outbox FROM PUBLIC,app_rls,maakrop_service;
GRANT SELECT,INSERT,UPDATE ON teaching_plan_reminder_email_outbox TO maakrop_service;
GRANT SELECT(id,school_id,recipient_account_id,submission_reminder_id,review_reminder_id,obligation_id,phase_offset,kind,title,due_date,status,created_at,attempted_at,accepted_at,run_id) ON teaching_plan_reminder_email_outbox TO app_rls;
CREATE POLICY teaching_plan_reminder_email_read ON teaching_plan_reminder_email_outbox FOR SELECT TO app_rls USING(app_plan_staff(school_id) AND school_id IN(SELECT app_registrar_school_ids()));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.teaching_plan_reminder_email_outbox
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_reminder_email_enqueue(),app_plan_reminder_email_guard() FROM PUBLIC;

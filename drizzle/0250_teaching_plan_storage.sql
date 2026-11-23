CREATE TABLE teaching_plan_storage (
school_id uuid PRIMARY KEY CONSTRAINT teaching_plan_storage_school_id_school_id_fk REFERENCES school(id), quota_bytes bigint NOT NULL DEFAULT 5368709120 CHECK(quota_bytes BETWEEN 1048576 AND 5368709120),
draft_retention_days integer NOT NULL DEFAULT 0 CHECK(draft_retention_days=0 OR draft_retention_days BETWEEN 7 AND 365),
revision integer NOT NULL DEFAULT 0 CHECK(revision>=0), updated_by uuid CONSTRAINT teaching_plan_storage_updated_by_account_id_fk REFERENCES account(id),updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE teaching_plan_object (
id uuid PRIMARY KEY DEFAULT uuidv7(),school_id uuid NOT NULL CONSTRAINT teaching_plan_object_school_id_school_id_fk REFERENCES school(id),
file_id uuid NOT NULL,storage_key text NOT NULL CONSTRAINT teaching_plan_object_storage_key_unique UNIQUE,size_bytes bigint NOT NULL CHECK(size_bytes BETWEEN 1 AND 20971520),
state text NOT NULL CHECK(state IN ('reserved','live','cleanup','deleted')),not_before timestamptz NOT NULL,
lease_token uuid,lease_until timestamptz,attempts integer NOT NULL DEFAULT 0 CHECK(attempts>=0),
created_at timestamptz NOT NULL DEFAULT now(),deleted_at timestamptz,
CHECK((state='deleted')=(deleted_at IS NOT NULL))
);
CREATE INDEX teaching_plan_object_school_idx ON teaching_plan_object(school_id,state);
CREATE INDEX teaching_plan_object_cleanup_idx ON teaching_plan_object(not_before,id) WHERE state IN ('reserved','cleanup');
CREATE INDEX teaching_plan_object_file_idx ON teaching_plan_object(file_id);
CREATE INDEX teaching_plan_version_school_recent_idx ON teaching_plan_version(school_id,submitted_at,id);
CREATE INDEX teaching_plan_review_final_version_idx ON teaching_plan_review(version_id,finalized_at DESC,id DESC) WHERE finalized_at IS NOT NULL;
--> statement-breakpoint
INSERT INTO teaching_plan_storage(school_id) SELECT DISTINCT school_id FROM teaching_plan_file ON CONFLICT DO NOTHING;
INSERT INTO teaching_plan_object(school_id,file_id,storage_key,size_bytes,state,not_before)
SELECT school_id,id,storage_key,size_bytes,CASE WHEN status='ready' THEN 'live' ELSE 'reserved' END,greatest(expires_at+interval '1 hour',now()+interval '1 hour') FROM teaching_plan_file;
--> statement-breakpoint
CREATE FUNCTION app_plan_charge_object(s uuid,f uuid,k text,b bigint,phase text,safe_after timestamptz) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE cap bigint; used bigint;
BEGIN
INSERT INTO teaching_plan_storage(school_id) VALUES(s) ON CONFLICT DO NOTHING;
SELECT quota_bytes INTO cap FROM teaching_plan_storage WHERE school_id=s FOR UPDATE;
IF EXISTS(SELECT 1 FROM teaching_plan_object WHERE storage_key=k AND school_id=s AND file_id=f AND size_bytes=b AND state<>'deleted') THEN RETURN; END IF;
IF k LIKE 'teaching-plans/%' THEN
UPDATE teaching_plan_object SET storage_key=k,state=phase,not_before=safe_after WHERE school_id=s AND file_id=f AND storage_key='teaching-plan-reservations/'||s||'/'||f AND state='reserved';
IF FOUND THEN RETURN; END IF;
END IF;
SELECT coalesce(sum(size_bytes),0) INTO used FROM teaching_plan_object WHERE school_id=s AND state<>'deleted';
IF used+b>cap THEN RAISE EXCEPTION 'plan_storage_quota'; END IF;
INSERT INTO teaching_plan_object(school_id,file_id,storage_key,size_bytes,state,not_before) VALUES(s,f,k,b,phase,safe_after);
END $$;
--> statement-breakpoint
CREATE FUNCTION app_plan_file_storage_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
IF TG_OP='DELETE' THEN
IF OLD.version_id IS NOT NULL THEN RAISE EXCEPTION 'plan_file_immutable'; END IF;
RETURN OLD;
END IF;
IF TG_OP='INSERT' THEN
IF NEW.expires_at>now()+interval '1 hour' THEN RAISE EXCEPTION 'plan_storage_expiry'; END IF;
PERFORM app_plan_charge_object(NEW.school_id,NEW.id,NEW.storage_key,NEW.size_bytes,'reserved',NEW.expires_at+interval '1 hour');
PERFORM app_plan_charge_object(NEW.school_id,NEW.id,'teaching-plan-reservations/'||NEW.school_id||'/'||NEW.id,NEW.size_bytes,'reserved',NEW.expires_at+interval '1 hour');
ELSIF NEW.storage_key IS DISTINCT FROM OLD.storage_key THEN
IF EXISTS(SELECT 1 FROM teaching_plan_object WHERE storage_key=NEW.storage_key AND (state<>'reserved' OR not_before<=now() OR lease_token IS NOT NULL)) THEN RAISE EXCEPTION 'plan_storage_expired'; END IF;
PERFORM app_plan_charge_object(NEW.school_id,NEW.id,NEW.storage_key,NEW.size_bytes,'live',now()+interval '1 hour');
UPDATE teaching_plan_object SET state='live' WHERE file_id=NEW.id AND storage_key=NEW.storage_key AND state='reserved';
UPDATE teaching_plan_object SET state='cleanup' WHERE file_id=NEW.id AND storage_key=OLD.storage_key AND state IN ('reserved','live');
END IF;
RETURN NEW;
END $$;
CREATE FUNCTION app_plan_file_retire_objects() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
UPDATE teaching_plan_object SET state='cleanup' WHERE file_id=OLD.id AND school_id=OLD.school_id AND state IN ('reserved','live');
RETURN OLD;
END $$;
CREATE TRIGGER teaching_plan_file_storage AFTER INSERT OR UPDATE ON teaching_plan_file FOR EACH ROW EXECUTE FUNCTION app_plan_file_storage_guard();
CREATE TRIGGER teaching_plan_file_storage_delete BEFORE DELETE ON teaching_plan_file FOR EACH ROW EXECUTE FUNCTION app_plan_file_storage_guard();
CREATE TRIGGER teaching_plan_file_retire AFTER DELETE ON teaching_plan_file FOR EACH ROW EXECUTE FUNCTION app_plan_file_retire_objects();
--> statement-breakpoint
CREATE FUNCTION app_plan_reserve_frozen(p_file uuid,p_digest text,p_nonce uuid) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE f teaching_plan_file%ROWTYPE; k text; parent uuid;
BEGIN
SELECT plan_id INTO parent FROM teaching_plan_file WHERE id=p_file;
PERFORM 1 FROM teaching_plan WHERE id=parent FOR UPDATE;
SELECT * INTO f FROM teaching_plan_file WHERE id=p_file;
IF f.id IS NULL OR NOT app_plan_editable(f.plan_id) OR NOT app_host_allows_school(f.school_id) OR f.uploaded_by<>app_current_account() OR f.version_id IS NOT NULL OR f.status<>'pending' OR f.expires_at<now() OR p_nonce IS NULL OR p_nonce::text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' OR p_digest !~ '^[0-9a-f]{64}$' THEN RAISE EXCEPTION 'plan_storage_forbidden'; END IF;
k:='teaching-plans/'||f.school_id||'/'||f.id||'/'||p_digest||'/'||p_nonce||'/original';
PERFORM app_plan_charge_object(f.school_id,f.id,k,f.size_bytes,'reserved',now()+interval '1 hour');
RETURN k;
END $$;
--> statement-breakpoint
CREATE FUNCTION app_plan_storage_usage(s uuid) RETURNS TABLE(quota_bytes bigint,charged_bytes bigint,live_bytes bigint,cleanup_bytes bigint,draft_retention_days integer,revision integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT coalesce(p.quota_bytes,5368709120),coalesce(sum(o.size_bytes) FILTER(WHERE o.state<>'deleted'),0)::bigint,
coalesce(sum(o.size_bytes) FILTER(WHERE o.state='live'),0)::bigint,coalesce(sum(o.size_bytes) FILTER(WHERE o.state='cleanup'),0)::bigint,
coalesce(p.draft_retention_days,0),coalesce(p.revision,0)
FROM school sc LEFT JOIN teaching_plan_storage p ON p.school_id=sc.id LEFT JOIN teaching_plan_object o ON o.school_id=sc.id
WHERE sc.id=s AND app_plan_staff(s) AND app_host_allows_school(s) GROUP BY p.quota_bytes,p.draft_retention_days,p.revision
$$;
CREATE FUNCTION app_plan_set_storage(s uuid,cap bigint,days integer,expected integer) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
IF NOT app_plan_rubric_manager(s) THEN RAISE EXCEPTION 'plan_storage_forbidden'; END IF;
INSERT INTO teaching_plan_storage(school_id) VALUES(s) ON CONFLICT DO NOTHING;
UPDATE teaching_plan_storage SET quota_bytes=cap,draft_retention_days=days,revision=revision+1,updated_by=app_current_account(),updated_at=now() WHERE school_id=s AND revision=expected;
IF NOT FOUND THEN RAISE EXCEPTION 'plan_storage_stale'; END IF;
END $$;
--> statement-breakpoint
CREATE FUNCTION app_plan_expire_draft_files(p_limit integer) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE candidate record; removed integer:=0;
BEGIN
FOR candidate IN SELECT p.id FROM teaching_plan p WHERE EXISTS(SELECT 1 FROM teaching_plan_file f LEFT JOIN teaching_plan_storage config ON config.school_id=f.school_id WHERE f.plan_id=p.id AND f.version_id IS NULL AND ((f.status='pending' AND f.expires_at<now()-interval '1 hour') OR (f.status='ready' AND coalesce(config.draft_retention_days,0)>0 AND greatest(p.updated_at,f.created_at)<now()-make_interval(days=>config.draft_retention_days)))) ORDER BY p.id LIMIT least(greatest(p_limit,0),50) FOR UPDATE OF p SKIP LOCKED LOOP
WITH gone AS(DELETE FROM teaching_plan_file f USING teaching_plan p WHERE p.id=candidate.id AND f.plan_id=p.id AND f.version_id IS NULL AND ((f.status='pending' AND f.expires_at<now()-interval '1 hour') OR (f.status='ready' AND EXISTS(SELECT 1 FROM teaching_plan_storage cfg WHERE cfg.school_id=f.school_id AND cfg.draft_retention_days>0 AND greatest(p.updated_at,f.created_at)<now()-make_interval(days=>cfg.draft_retention_days)))) RETURNING 1) SELECT removed+count(*)::int INTO removed FROM gone;
END LOOP;
RETURN removed;
END $$;
CREATE FUNCTION app_plan_claim_objects(p_token uuid,p_limit integer) RETURNS TABLE(id uuid,school_id uuid,file_id uuid,storage_key text,size_bytes bigint)
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
IF p_token IS NULL THEN RAISE EXCEPTION 'plan_storage_claim'; END IF;
RETURN QUERY WITH work AS(SELECT o.id FROM teaching_plan_object o WHERE o.state IN ('reserved','cleanup') AND o.not_before<=now() AND (o.lease_until IS NULL OR o.lease_until<now()) AND NOT EXISTS(SELECT 1 FROM teaching_plan_file f WHERE f.storage_key=o.storage_key) ORDER BY o.not_before,o.id LIMIT least(greatest(p_limit,0),20) FOR UPDATE OF o SKIP LOCKED)
UPDATE teaching_plan_object o SET lease_token=p_token,lease_until=now()+interval '15 minutes',attempts=attempts+1 FROM work WHERE o.id=work.id RETURNING o.id,o.school_id,o.file_id,o.storage_key,o.size_bytes;
END $$;
CREATE FUNCTION app_plan_ack_object(p_id uuid,p_token uuid,p_deleted boolean) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
UPDATE teaching_plan_object o SET state=CASE WHEN p_deleted THEN 'deleted' ELSE 'cleanup' END,deleted_at=CASE WHEN p_deleted THEN now() ELSE NULL END,lease_token=NULL,lease_until=NULL,not_before=CASE WHEN p_deleted THEN not_before ELSE now()+make_interval(secs=>least(86400,60*power(2,least(attempts,10))::int)) END
WHERE o.id=p_id AND o.lease_token=p_token AND o.lease_until>now() AND o.state IN ('reserved','cleanup') AND NOT EXISTS(SELECT 1 FROM teaching_plan_file f WHERE f.storage_key=o.storage_key);
RETURN FOUND;
END $$;
--> statement-breakpoint
ALTER TABLE teaching_plan_storage ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_storage FORCE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_object ENABLE ROW LEVEL SECURITY;
ALTER TABLE teaching_plan_object FORCE ROW LEVEL SECURITY;
CREATE POLICY storage_school_read ON teaching_plan_storage FOR SELECT TO app_rls USING(app_plan_rubric_manager(school_id));
CREATE POLICY school_host_restriction ON teaching_plan_storage AS RESTRICTIVE FOR ALL TO app_rls USING(app_host_allows_school(school_id)) WITH CHECK(app_host_allows_school(school_id));
CREATE POLICY school_host_restriction ON teaching_plan_object AS RESTRICTIVE FOR ALL TO app_rls USING(app_host_allows_school(school_id)) WITH CHECK(app_host_allows_school(school_id));
REVOKE ALL ON teaching_plan_storage,teaching_plan_object FROM PUBLIC,app_rls,maakrop_service;
REVOKE ALL ON FUNCTION app_plan_charge_object(uuid,uuid,text,bigint,text,timestamptz),app_plan_file_storage_guard(),app_plan_file_retire_objects(),app_plan_reserve_frozen(uuid,text,uuid),app_plan_storage_usage(uuid),app_plan_set_storage(uuid,bigint,integer,integer),app_plan_expire_draft_files(integer),app_plan_claim_objects(uuid,integer),app_plan_ack_object(uuid,uuid,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_reserve_frozen(uuid,text,uuid),app_plan_storage_usage(uuid),app_plan_set_storage(uuid,bigint,integer,integer) TO app_rls,maakrop_service;
GRANT EXECUTE ON FUNCTION app_plan_expire_draft_files(integer),app_plan_claim_objects(uuid,integer),app_plan_ack_object(uuid,uuid,boolean) TO maakrop_service;

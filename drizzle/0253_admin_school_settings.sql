CREATE FUNCTION public.app_admin_plan_storage_usage(s uuid)
RETURNS TABLE(quota_bytes bigint,charged_bytes bigint,live_bytes bigint,cleanup_bytes bigint,draft_retention_days integer,revision integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT coalesce(p.quota_bytes,5368709120),coalesce(sum(o.size_bytes) FILTER(WHERE o.state<>'deleted'),0)::bigint,
coalesce(sum(o.size_bytes) FILTER(WHERE o.state='live'),0)::bigint,coalesce(sum(o.size_bytes) FILTER(WHERE o.state='cleanup'),0)::bigint,
coalesce(p.draft_retention_days,0),coalesce(p.revision,0)
FROM school sc LEFT JOIN teaching_plan_storage p ON p.school_id=sc.id LEFT JOIN teaching_plan_object o ON o.school_id=sc.id
WHERE sc.id=s GROUP BY p.quota_bytes,p.draft_retention_days,p.revision
$$;
--> statement-breakpoint
CREATE FUNCTION public.app_admin_plan_set_storage(s uuid,cap bigint,days integer,expected integer,actor uuid) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE next_revision integer;
BEGIN
IF actor IS NULL OR NOT EXISTS(SELECT 1 FROM platform_admin WHERE account_id=actor) OR NOT EXISTS(SELECT 1 FROM school WHERE id=s) THEN RAISE EXCEPTION 'plan_storage_forbidden'; END IF;
INSERT INTO teaching_plan_storage(school_id) VALUES(s) ON CONFLICT DO NOTHING;
UPDATE teaching_plan_storage SET quota_bytes=cap,draft_retention_days=days,revision=revision+1,updated_by=actor,updated_at=now()
WHERE school_id=s AND revision=expected RETURNING revision INTO next_revision;
IF NOT FOUND THEN RAISE EXCEPTION 'plan_storage_stale'; END IF;
RETURN next_revision;
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_admin_plan_storage_usage(uuid),app_admin_plan_set_storage(uuid,bigint,integer,integer,uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_admin_plan_storage_usage(uuid),app_admin_plan_set_storage(uuid,bigint,integer,integer,uuid) TO maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_email_policy_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
IF current_user='maakrop_service' THEN
IF NOT EXISTS(SELECT 1 FROM platform_admin WHERE account_id=NEW.updated_by) THEN RAISE EXCEPTION 'plan_email_policy_forbidden'; END IF;
ELSIF NOT(app_plan_staff(NEW.school_id) AND app_host_allows_school(NEW.school_id) AND NEW.school_id IN(SELECT app_registrar_school_ids())) OR NEW.updated_by<>app_current_account() THEN RAISE EXCEPTION 'plan_email_policy_forbidden'; END IF;
IF TG_OP='UPDATE' AND (NEW.id<>OLD.id OR NEW.school_id<>OLD.school_id) THEN RAISE EXCEPTION 'plan_email_policy_immutable'; END IF;
NEW.updated_at:=now(); RETURN NEW;
END $$;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION public.app_plan_policy_guard()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'plan_policy_immutable'; END IF;
IF current_user='maakrop_service' THEN
IF NOT EXISTS(SELECT 1 FROM platform_admin WHERE account_id=NEW.created_by) OR NOT app_plan_policy_valid(NEW.definition) THEN RAISE EXCEPTION 'plan_policy_invalid'; END IF;
ELSIF NOT app_plan_rubric_manager(NEW.school_id) OR NEW.created_by IS DISTINCT FROM app_current_account() OR NOT app_plan_policy_valid(NEW.definition) THEN RAISE EXCEPTION 'plan_policy_invalid'; END IF;
PERFORM 1 FROM school WHERE id=NEW.school_id FOR UPDATE;
IF NEW.revision IS DISTINCT FROM coalesce((SELECT max(revision)+1 FROM teaching_plan_policy WHERE school_id=NEW.school_id),1) THEN RAISE EXCEPTION 'plan_policy_stale'; END IF;
NEW.created_at=now(); RETURN NEW;
END $function$;
--> statement-breakpoint
GRANT SELECT,INSERT ON teaching_plan_policy TO maakrop_service;
GRANT EXECUTE ON FUNCTION app_plan_policy_valid(jsonb) TO maakrop_service;

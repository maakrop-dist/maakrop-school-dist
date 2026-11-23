CREATE OR REPLACE FUNCTION teacher_work_scope_guard() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE work_row teacher_work%ROWTYPE;
BEGIN
IF TG_TABLE_NAME = 'teacher_work' THEN
IF NEW.academic_term_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM academic_term t WHERE t.id = NEW.academic_term_id
AND t.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND t.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work term scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.folder_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM teacher_portfolio_folder f WHERE f.id = NEW.folder_id AND f.owner_account_id = NEW.owner_account_id
AND f.folder_kind = 'user' AND f.trashed_at IS NULL
AND f.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND f.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work folder scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.cover_asset_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM teacher_asset a WHERE a.id = NEW.cover_asset_id AND a.owner_account_id = NEW.owner_account_id AND a.status = 'ready'
AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work cover scope mismatch' USING ERRCODE = '23514'; END IF;
ELSE
SELECT * INTO work_row FROM teacher_work WHERE id = NEW.work_id;
IF work_row.id IS NULL OR work_row.owner_account_id <> NEW.owner_account_id
OR work_row.workspace_id IS DISTINCT FROM NEW.workspace_id OR work_row.school_id IS DISTINCT FROM NEW.school_id THEN
RAISE EXCEPTION 'teacher work child scope mismatch' USING ERRCODE = '23514';
END IF;
IF TG_TABLE_NAME = 'teacher_work_resource' THEN
IF NEW.kind = 'asset' AND NOT EXISTS (
SELECT 1 FROM teacher_asset a WHERE a.id = NEW.asset_id AND a.owner_account_id = NEW.owner_account_id AND a.status = 'ready'
AND a.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND a.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work asset scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.kind = 'teaching_log' AND NOT EXISTS (
SELECT 1 FROM teaching_log l WHERE l.id = NEW.teaching_log_id AND l.created_by = NEW.owner_account_id
AND l.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND l.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work teaching log scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.kind = 'activity' AND NOT EXISTS (
SELECT 1 FROM activity_event e JOIN teacher_membership m ON m.id = e.creator_teacher_membership_id
WHERE e.id = NEW.activity_event_id AND m.account_id = NEW.owner_account_id
AND e.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND e.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work activity scope mismatch' USING ERRCODE = '23514'; END IF;
IF NEW.kind = 'external_link' AND NEW.external_url !~ '^https?://' THEN
RAISE EXCEPTION 'teacher work external URL must be http(s)' USING ERRCODE = '23514';
END IF;
ELSIF TG_TABLE_NAME = 'teacher_work_subject' THEN
IF NOT EXISTS (
SELECT 1 FROM subject s WHERE s.id = NEW.subject_id
AND s.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND s.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work subject scope mismatch' USING ERRCODE = '23514'; END IF;
ELSIF TG_TABLE_NAME = 'teacher_work_classroom' THEN
IF NOT EXISTS (
SELECT 1 FROM classroom c WHERE c.id = NEW.classroom_id
AND c.workspace_id IS NOT DISTINCT FROM NEW.workspace_id AND c.school_id IS NOT DISTINCT FROM NEW.school_id
) THEN RAISE EXCEPTION 'teacher work classroom scope mismatch' USING ERRCODE = '23514'; END IF;
END IF;
END IF;
RETURN NEW;
END;
$$;

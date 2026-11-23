CREATE OR REPLACE FUNCTION exam_omr_link_validate() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM exam e JOIN exam_revision r ON r.exam_id = e.id
JOIN omr_sheet s ON s.id = NEW.omr_sheet_id
WHERE e.id = NEW.exam_id AND r.id = NEW.revision_id
AND e.workspace_id = NEW.workspace_id
AND e.school_id IS NOT DISTINCT FROM NEW.school_id
AND e.teacher_membership_id = NEW.teacher_membership_id
AND s.workspace_id = NEW.workspace_id
AND (
s.assessment_id IS NULL
OR EXISTS (
SELECT 1 FROM exam_delivery d
WHERE d.assessment_id = s.assessment_id
AND d.exam_id = NEW.exam_id
AND d.revision_id = NEW.revision_id
AND d.teacher_membership_id = NEW.teacher_membership_id
AND d.mode = 'offline'
)
)
AND s.exam_revision_id = NEW.revision_id
AND s.set_code IN ('A','B','C','D','E','F','G','H')
AND jsonb_typeof(NEW.mapping) = 'array'
AND jsonb_array_length(NEW.mapping) > 0
) THEN RAISE EXCEPTION 'exam OMR link scope or mapping mismatch'; END IF;
RETURN NEW;
END $$;

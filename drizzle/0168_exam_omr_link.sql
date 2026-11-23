ALTER TABLE "omr_sheet" ADD COLUMN "exam_revision_id" uuid REFERENCES "exam_revision"("id");
--> statement-breakpoint
CREATE FUNCTION exam_omr_sheet_owner(p_revision_id uuid, p_workspace_id uuid)
RETURNS boolean LANGUAGE sql STABLE AS $$
SELECT EXISTS (
SELECT 1 FROM exam_revision r
JOIN teacher_membership tm ON tm.id = r.teacher_membership_id
WHERE r.id = p_revision_id AND r.workspace_id = p_workspace_id
AND tm.account_id = app_current_account() AND tm.status = 'active'
AND tm.workspace_id = r.workspace_id
AND tm.school_id IS NOT DISTINCT FROM r.school_id
);
$$;
--> statement-breakpoint
CREATE POLICY omr_sheet_exam_owner_read ON omr_sheet FOR SELECT TO app_rls
USING (exam_revision_id IS NOT NULL AND exam_omr_sheet_owner(exam_revision_id, workspace_id));
--> statement-breakpoint
CREATE POLICY omr_sheet_exam_owner_insert ON omr_sheet FOR INSERT TO app_rls
WITH CHECK (exam_revision_id IS NOT NULL AND exam_omr_sheet_owner(exam_revision_id, workspace_id));
--> statement-breakpoint
CREATE POLICY omr_sheet_exam_owner_update ON omr_sheet FOR UPDATE TO app_rls
USING (exam_revision_id IS NOT NULL AND exam_omr_sheet_owner(exam_revision_id, workspace_id))
WITH CHECK (exam_revision_id IS NOT NULL AND exam_omr_sheet_owner(exam_revision_id, workspace_id));
--> statement-breakpoint
CREATE POLICY omr_sheet_exam_owner_delete ON omr_sheet FOR DELETE TO app_rls
USING (exam_revision_id IS NOT NULL AND exam_omr_sheet_owner(exam_revision_id, workspace_id));
--> statement-breakpoint
CREATE POLICY omr_sheet_exam_isolation ON omr_sheet AS RESTRICTIVE FOR ALL TO app_rls
USING (exam_revision_id IS NULL OR exam_omr_sheet_owner(exam_revision_id, workspace_id))
WITH CHECK (exam_revision_id IS NULL OR exam_omr_sheet_owner(exam_revision_id, workspace_id));
--> statement-breakpoint
CREATE TABLE "exam_omr_link" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid NOT NULL REFERENCES "workspace"("id"),
"school_id" uuid REFERENCES "school"("id"),
"teacher_membership_id" uuid NOT NULL REFERENCES "teacher_membership"("id"),
"exam_id" uuid NOT NULL REFERENCES "exam"("id"),
"revision_id" uuid NOT NULL REFERENCES "exam_revision"("id"),
"omr_sheet_id" uuid NOT NULL REFERENCES "omr_sheet"("id"),
"mapping" jsonb NOT NULL,
"created_at" timestamptz NOT NULL DEFAULT now(),
CONSTRAINT "exam_omr_link_sheet_uq" UNIQUE ("omr_sheet_id")
);
--> statement-breakpoint
CREATE INDEX "exam_omr_link_revision_idx" ON "exam_omr_link" ("revision_id");
--> statement-breakpoint
ALTER TABLE "exam_omr_link" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "exam_omr_link" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "exam_omr_link_teacher_owner" ON "exam_omr_link" FOR ALL
USING (EXISTS (
SELECT 1 FROM teacher_membership tm WHERE tm.id = exam_omr_link.teacher_membership_id
AND tm.account_id = app_current_account() AND tm.status = 'active'
AND tm.workspace_id = exam_omr_link.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_omr_link.school_id
))
WITH CHECK (EXISTS (
SELECT 1 FROM teacher_membership tm WHERE tm.id = exam_omr_link.teacher_membership_id
AND tm.account_id = app_current_account() AND tm.status = 'active'
AND tm.workspace_id = exam_omr_link.workspace_id
AND tm.school_id IS NOT DISTINCT FROM exam_omr_link.school_id
));
--> statement-breakpoint
GRANT SELECT, INSERT ON "exam_omr_link" TO app_rls;
--> statement-breakpoint
CREATE FUNCTION exam_omr_link_validate() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NOT EXISTS (
SELECT 1 FROM exam e JOIN exam_revision r ON r.exam_id = e.id
JOIN omr_sheet s ON s.id = NEW.omr_sheet_id
WHERE e.id = NEW.exam_id AND r.id = NEW.revision_id
AND e.workspace_id = NEW.workspace_id
AND e.school_id IS NOT DISTINCT FROM NEW.school_id
AND e.teacher_membership_id = NEW.teacher_membership_id
AND s.workspace_id = NEW.workspace_id
AND s.assessment_id IS NULL
AND s.exam_revision_id = NEW.revision_id
AND s.set_code IN ('A','B','C','D','E','F','G','H')
AND jsonb_typeof(NEW.mapping) = 'array'
AND jsonb_array_length(NEW.mapping) > 0
) THEN RAISE EXCEPTION 'exam OMR link scope or mapping mismatch'; END IF;
RETURN NEW;
END $$;
--> statement-breakpoint
CREATE TRIGGER exam_omr_link_scope_guard BEFORE INSERT ON exam_omr_link
FOR EACH ROW EXECUTE FUNCTION exam_omr_link_validate();
--> statement-breakpoint
CREATE TRIGGER exam_omr_link_immutable BEFORE UPDATE OR DELETE ON exam_omr_link
FOR EACH ROW EXECUTE FUNCTION exam_reject_immutable_change();
--> statement-breakpoint
CREATE FUNCTION exam_omr_sheet_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF OLD.exam_revision_id IS NOT NULL THEN
IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'linked exam OMR sheet is immutable'; END IF;
IF NEW.workspace_id IS DISTINCT FROM OLD.workspace_id
OR NEW.assessment_id IS DISTINCT FROM OLD.assessment_id
OR NEW.exam_revision_id IS DISTINCT FROM OLD.exam_revision_id
OR NEW.set_code IS DISTINCT FROM OLD.set_code
OR NEW.spec IS DISTINCT FROM OLD.spec
OR NEW.answer_key IS DISTINCT FROM OLD.answer_key
OR NEW.total_points IS DISTINCT FROM OLD.total_points
OR NEW.paper_size IS DISTINCT FROM OLD.paper_size
OR NEW.page_count IS DISTINCT FROM OLD.page_count
OR NEW.title IS DISTINCT FROM OLD.title
OR NEW.created_at IS DISTINCT FROM OLD.created_at
OR OLD.printed_at IS NOT NULL AND NEW.printed_at IS DISTINCT FROM OLD.printed_at
OR OLD.printed_at IS NULL AND NEW.printed_at IS NULL
THEN RAISE EXCEPTION 'linked exam OMR sheet is immutable'; END IF;
END IF;
RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;
--> statement-breakpoint
CREATE TRIGGER exam_omr_sheet_guard BEFORE UPDATE OR DELETE ON omr_sheet
FOR EACH ROW EXECUTE FUNCTION exam_omr_sheet_guard();

ALTER TABLE school
ADD COLUMN IF NOT EXISTS visibility_defaults jsonb NOT NULL DEFAULT '{}'::jsonb;
--> statement-breakpoint
DO $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'combined_group_exact_scope_ck') THEN
ALTER TABLE combined_group
ADD CONSTRAINT combined_group_exact_scope_ck
CHECK (num_nonnulls(workspace_id, school_id) = 1) NOT VALID;
END IF;
END
$$;
--> statement-breakpoint
ALTER TABLE combined_group VALIDATE CONSTRAINT combined_group_exact_scope_ck;

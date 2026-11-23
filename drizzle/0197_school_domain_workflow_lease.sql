ALTER TABLE school_domain ADD COLUMN reconcile_run_token uuid;
--> statement-breakpoint
ALTER TABLE school_domain ADD COLUMN reconcile_run_revision integer;
--> statement-breakpoint
ALTER TABLE school_domain ADD COLUMN reconcile_run_expires_at timestamptz;

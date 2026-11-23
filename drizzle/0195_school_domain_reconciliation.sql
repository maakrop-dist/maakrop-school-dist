ALTER TABLE school_domain ADD COLUMN requested_by uuid REFERENCES account(id) ON DELETE SET NULL;
--> statement-breakpoint
ALTER TABLE school_domain ADD COLUMN claim_expires_at timestamptz;
--> statement-breakpoint
ALTER TABLE school_domain ADD COLUMN last_checked_at timestamptz;
--> statement-breakpoint
ALTER TABLE school_domain ADD COLUMN next_check_at timestamptz NOT NULL DEFAULT now();
--> statement-breakpoint
ALTER TABLE school_domain ADD COLUMN check_attempts integer NOT NULL DEFAULT 0;
--> statement-breakpoint
DROP INDEX school_domain_candidate_uq;
--> statement-breakpoint
CREATE UNIQUE INDEX school_domain_candidate_uq ON school_domain(school_id)
WHERE NOT is_primary AND status NOT IN ('disconnected','disconnecting','legacy_unverified');

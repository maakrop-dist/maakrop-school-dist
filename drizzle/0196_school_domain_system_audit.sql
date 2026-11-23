ALTER TABLE audit_log DROP CONSTRAINT audit_log_actor_kind_ck;
--> statement-breakpoint
ALTER TABLE audit_log ADD CONSTRAINT audit_log_actor_kind_ck CHECK (
(actor_kind = 'account' AND actor_account_id IS NOT NULL) OR
(actor_kind IN ('guest','system') AND actor_account_id IS NULL)
);
--> statement-breakpoint
CREATE POLICY audit_log_no_app_system_actor ON audit_log AS RESTRICTIVE FOR INSERT TO app_rls
WITH CHECK (actor_kind <> 'system');

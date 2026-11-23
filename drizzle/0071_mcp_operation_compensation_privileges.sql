GRANT SELECT, INSERT ON integration_operation_compensation TO app_rls;
--> statement-breakpoint
GRANT UPDATE (manifest, reverted_by_operation_id, reverted_at)
ON integration_operation_compensation TO app_rls;
--> statement-breakpoint
REVOKE DELETE ON integration_operation_compensation FROM app_rls;

ALTER TABLE "subscription"
ADD CONSTRAINT "subscription_scope_ck"
CHECK (
("plan" = 'school_annual' AND "school_id" IS NOT NULL)
OR
("plan" <> 'school_annual' AND "school_id" IS NULL)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subscription_app_read ON subscription;
--> statement-breakpoint
CREATE POLICY subscription_app_read ON subscription
FOR SELECT TO app_rls
USING (
(
account_id = app_current_account()
AND school_id IS NULL
AND plan <> 'school_annual'
)
OR (
school_id IS NOT NULL
AND plan = 'school_annual'
AND app_can_manage_school(school_id)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS subscription_app_update ON subscription;
--> statement-breakpoint
CREATE POLICY subscription_app_update ON subscription
FOR UPDATE TO app_rls
USING (
account_id = app_current_account()
AND school_id IS NULL
AND plan <> 'school_annual'
)
WITH CHECK (
account_id = app_current_account()
AND school_id IS NULL
AND plan <> 'school_annual'
);

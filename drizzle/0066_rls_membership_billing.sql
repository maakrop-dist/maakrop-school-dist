ALTER TABLE teacher_membership ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE teacher_membership FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_membership_app_read ON teacher_membership;
--> statement-breakpoint
CREATE POLICY teacher_membership_app_read ON teacher_membership
FOR SELECT TO app_rls
USING (
account_id = app_current_account()
OR app_can_read_workspace_catalog(workspace_id)
OR (school_id IS NOT NULL AND app_can_read_school_catalog(school_id))
OR EXISTS (
SELECT 1
FROM account a
WHERE a.id = teacher_membership.account_id
AND a.managed_by_school_id IS NOT NULL
AND app_can_manage_school(a.managed_by_school_id)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_membership_app_insert ON teacher_membership;
--> statement-breakpoint
CREATE POLICY teacher_membership_app_insert ON teacher_membership
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_school(school_id)
OR (
school_id IS NULL
AND EXISTS (
SELECT 1
FROM account a
WHERE a.id = teacher_membership.account_id
AND a.managed_by_school_id IS NOT NULL
AND app_can_manage_school(a.managed_by_school_id)
)
)
);
--> statement-breakpoint
DROP POLICY IF EXISTS teacher_membership_app_update ON teacher_membership;
--> statement-breakpoint
CREATE POLICY teacher_membership_app_update ON teacher_membership
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE registrar_membership ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE registrar_membership FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS registrar_membership_app_read ON registrar_membership;
--> statement-breakpoint
CREATE POLICY registrar_membership_app_read ON registrar_membership
FOR SELECT TO app_rls
USING (
account_id = app_current_account()
OR app_can_manage_school(school_id)
);
--> statement-breakpoint
DROP POLICY IF EXISTS registrar_membership_app_update ON registrar_membership;
--> statement-breakpoint
CREATE POLICY registrar_membership_app_update ON registrar_membership
FOR UPDATE TO app_rls
USING (app_can_manage_school(school_id))
WITH CHECK (app_can_manage_school(school_id));
--> statement-breakpoint
ALTER TABLE subscription ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE subscription FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS subscription_app_read ON subscription;
--> statement-breakpoint
CREATE POLICY subscription_app_read ON subscription
FOR SELECT TO app_rls
USING (
account_id = app_current_account()
OR (school_id IS NOT NULL AND app_can_manage_school(school_id))
);
--> statement-breakpoint
DROP POLICY IF EXISTS subscription_app_update ON subscription;
--> statement-breakpoint
CREATE POLICY subscription_app_update ON subscription
FOR UPDATE TO app_rls
USING (account_id = app_current_account())
WITH CHECK (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE payment ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE payment FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS payment_app_read ON payment;
--> statement-breakpoint
CREATE POLICY payment_app_read ON payment
FOR SELECT TO app_rls
USING (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE billing_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE billing_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS billing_event_app_read ON billing_event;
--> statement-breakpoint
CREATE POLICY billing_event_app_read ON billing_event
FOR SELECT TO app_rls
USING (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE gift_code_redemption ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE gift_code_redemption FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS gift_code_redemption_app_read ON gift_code_redemption;
--> statement-breakpoint
CREATE POLICY gift_code_redemption_app_read ON gift_code_redemption
FOR SELECT TO app_rls
USING (account_id = app_current_account());
--> statement-breakpoint
ALTER TABLE school_payment ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE school_payment FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS school_payment_app_read ON school_payment;
--> statement-breakpoint
CREATE POLICY school_payment_app_read ON school_payment
FOR SELECT TO app_rls
USING (app_can_manage_school(school_id));

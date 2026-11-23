UPDATE "subscription"
SET
"current_period_end" = (
date_trunc('day', "current_period_end" AT TIME ZONE 'Asia/Bangkok')
+ interval '1 day' - interval '1 millisecond'
) AT TIME ZONE 'Asia/Bangkok',
"updated_at" = now()
WHERE "provider_subscription_id" IS NULL
AND "plan" <> 'school_annual'
AND "status" IN ('active', 'trialing')
AND "current_period_end" <> (
(
date_trunc('day', "current_period_end" AT TIME ZONE 'Asia/Bangkok')
+ interval '1 day' - interval '1 millisecond'
) AT TIME ZONE 'Asia/Bangkok'
);

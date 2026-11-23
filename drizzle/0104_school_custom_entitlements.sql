CREATE TABLE "school_subscription_feature_entitlement" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"subscription_id" uuid NOT NULL REFERENCES "subscription"("id") ON DELETE CASCADE,
"feature_id" uuid NOT NULL REFERENCES "feature_definition"("id") ON DELETE CASCADE,
"state" text,
"limit_value" bigint,
"number_value" integer,
"config" jsonb,
"updated_by_account_id" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "school_subscription_feature_entitlement_state_chk" CHECK ("state" IS NULL OR "state" IN ('on','off','soon')),
CONSTRAINT "school_subscription_feature_entitlement_limit_chk" CHECK ("limit_value" IS NULL OR "limit_value" >= 0),
CONSTRAINT "school_subscription_feature_entitlement_number_chk" CHECK ("number_value" IS NULL OR "number_value" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX "school_subscription_feature_entitlement_sub_feature_uq"
ON "school_subscription_feature_entitlement" ("subscription_id", "feature_id");
--> statement-breakpoint
CREATE INDEX "school_subscription_feature_entitlement_sub_idx"
ON "school_subscription_feature_entitlement" ("subscription_id");
--> statement-breakpoint
CREATE INDEX "school_subscription_feature_entitlement_feature_idx"
ON "school_subscription_feature_entitlement" ("feature_id");
--> statement-breakpoint
REVOKE ALL ON "school_subscription_feature_entitlement" FROM app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION "snapshot_school_subscription_entitlements"()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
previous_subscription_id uuid;
BEGIN
IF NEW."plan"::text <> 'school_annual' OR NEW."school_id" IS NULL THEN
RETURN NEW;
END IF;
SELECT s."id"
INTO previous_subscription_id
FROM "subscription" s
WHERE s."school_id" = NEW."school_id"
AND s."plan"::text = 'school_annual'
AND s."id" <> NEW."id"
ORDER BY s."current_period_end" DESC, s."created_at" DESC
LIMIT 1;
IF previous_subscription_id IS NOT NULL
AND EXISTS (
SELECT 1
FROM "school_subscription_feature_entitlement" e
WHERE e."subscription_id" = previous_subscription_id
) THEN
INSERT INTO "school_subscription_feature_entitlement" (
"subscription_id", "feature_id", "state", "limit_value", "number_value", "config", "updated_by_account_id"
)
SELECT
NEW."id",
fd."id",
CASE WHEN fd."value_type" = 'state' THEN COALESCE(prev."state", 'off') ELSE NULL END,
CASE WHEN fd."value_type" = 'quota' THEN COALESCE(prev."limit_value", 0) ELSE NULL END,
CASE WHEN fd."value_type" = 'number' THEN COALESCE(prev."number_value", 0) ELSE NULL END,
prev."config",
prev."updated_by_account_id"
FROM "feature_definition" fd
LEFT JOIN "school_subscription_feature_entitlement" prev
ON prev."subscription_id" = previous_subscription_id
AND prev."feature_id" = fd."id"
WHERE fd."active" = true;
ELSE
INSERT INTO "school_subscription_feature_entitlement" (
"subscription_id", "feature_id", "state", "limit_value", "number_value", "config", "updated_by_account_id"
)
SELECT
NEW."id",
fd."id",
CASE WHEN fd."value_type" = 'state' THEN COALESCE(tpl."state", 'off') ELSE NULL END,
CASE WHEN fd."value_type" = 'quota' THEN COALESCE(tpl."limit_value", 0) ELSE NULL END,
CASE WHEN fd."value_type" = 'number' THEN COALESCE(tpl."number_value", 0) ELSE NULL END,
tpl."config",
tpl."updated_by_account_id"
FROM "feature_definition" fd
LEFT JOIN "plan_feature_entitlement" tpl
ON tpl."plan_key" = 'school_annual'
AND tpl."feature_id" = fd."id"
WHERE fd."active" = true;
END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION "snapshot_school_subscription_entitlements"() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER "subscription_school_entitlement_snapshot_trg"
AFTER INSERT ON "subscription"
FOR EACH ROW
EXECUTE FUNCTION "snapshot_school_subscription_entitlements"();
--> statement-breakpoint
INSERT INTO "school_subscription_feature_entitlement" (
"subscription_id",
"feature_id",
"state",
"limit_value",
"number_value",
"config",
"updated_by_account_id"
)
SELECT
s."id",
fd."id",
CASE WHEN fd."value_type" = 'state' THEN COALESCE(pfe."state", 'off') ELSE NULL END,
CASE WHEN fd."value_type" = 'quota' THEN COALESCE(pfe."limit_value", 0) ELSE NULL END,
CASE WHEN fd."value_type" = 'number' THEN COALESCE(pfe."number_value", 0) ELSE NULL END,
pfe."config",
pfe."updated_by_account_id"
FROM "subscription" s
CROSS JOIN "feature_definition" fd
LEFT JOIN "plan_feature_entitlement" pfe
ON pfe."plan_key" = 'school_annual'
AND pfe."feature_id" = fd."id"
WHERE s."plan"::text = 'school_annual'
AND s."school_id" IS NOT NULL
AND fd."active" = true
ON CONFLICT ("subscription_id", "feature_id") DO NOTHING;
--> statement-breakpoint
ALTER TABLE "ai_usage_event"
ADD COLUMN "scope_key" text NOT NULL DEFAULT 'personal';
--> statement-breakpoint
ALTER TABLE "ai_credit_period"
ADD COLUMN "scope_key" text NOT NULL DEFAULT 'personal';
--> statement-breakpoint
UPDATE "ai_usage_event" AS usage
SET "scope_key" = 'school:' || conversation."school_id"::text
FROM "ai_conversation" AS conversation
WHERE conversation."id" = usage."conversation_id"
AND conversation."school_id" IS NOT NULL;
--> statement-breakpoint
DROP INDEX IF EXISTS "ai_credit_period_account_start_uq";
--> statement-breakpoint
UPDATE "ai_credit_period" AS period
SET "used_credits" = GREATEST(
0,
COALESCE((
SELECT SUM(usage."credits_delta")::int
FROM "ai_usage_event" AS usage
WHERE usage."account_id" = period."account_id"
AND usage."scope_key" = 'personal'
AND usage."occurred_at" >= period."period_start"
AND usage."occurred_at" < period."period_end"
), 0)
);
--> statement-breakpoint
INSERT INTO "ai_credit_period" (
"account_id",
"scope_key",
"period_start",
"period_end",
"plan_key",
"granted_credits",
"bonus_credits",
"used_credits"
)
SELECT
period."account_id",
usage."scope_key",
period."period_start",
period."period_end",
'school_annual',
0,
0,
GREATEST(0, SUM(usage."credits_delta")::int)
FROM "ai_credit_period" AS period
JOIN "ai_usage_event" AS usage
ON usage."account_id" = period."account_id"
AND usage."occurred_at" >= period."period_start"
AND usage."occurred_at" < period."period_end"
AND usage."scope_key" LIKE 'school:%'
WHERE period."scope_key" = 'personal'
GROUP BY period."account_id", usage."scope_key", period."period_start", period."period_end";
--> statement-breakpoint
CREATE UNIQUE INDEX "ai_credit_period_account_scope_start_uq"
ON "ai_credit_period" ("account_id", "scope_key", "period_start");
--> statement-breakpoint
CREATE INDEX "ai_credit_period_account_scope_end_idx"
ON "ai_credit_period" ("account_id", "scope_key", "period_end");
--> statement-breakpoint
CREATE INDEX "ai_usage_event_account_scope_time_idx"
ON "ai_usage_event" ("account_id", "scope_key", "occurred_at");
--> statement-breakpoint
ALTER TABLE "ai_usage_event"
ADD CONSTRAINT "ai_usage_event_scope_key_ck"
CHECK ("scope_key" = 'personal' OR "scope_key" LIKE 'school:%');
--> statement-breakpoint
ALTER TABLE "ai_credit_period"
ADD CONSTRAINT "ai_credit_period_scope_key_ck"
CHECK ("scope_key" = 'personal' OR "scope_key" LIKE 'school:%');

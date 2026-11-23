CREATE TABLE IF NOT EXISTS "ai_credit_offer" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"key" text NOT NULL,
"credits" integer NOT NULL,
"price_thb" integer NOT NULL,
"is_active" boolean DEFAULT true NOT NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"starts_at" timestamp with time zone,
"ends_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_offer_key_ck" CHECK (char_length(btrim("key")) BETWEEN 1 AND 80),
CONSTRAINT "ai_credit_offer_credits_ck" CHECK ("credits" > 0),
CONSTRAINT "ai_credit_offer_price_ck" CHECK ("price_thb" > 0),
CONSTRAINT "ai_credit_offer_window_ck" CHECK ("ends_at" IS NULL OR "starts_at" IS NULL OR "ends_at" > "starts_at")
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_offer_key_uq" ON "ai_credit_offer" ("key");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_offer_active_idx" ON "ai_credit_offer" ("is_active", "sort_order");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_credit_admin_campaign" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"kind" text DEFAULT 'quota_reset' NOT NULL,
"period_start" timestamp with time zone NOT NULL,
"period_end" timestamp with time zone NOT NULL,
"status" text DEFAULT 'applying' NOT NULL,
"criteria" jsonb NOT NULL,
"eligible_count" integer DEFAULT 0 NOT NULL,
"recipient_count" integer DEFAULT 0 NOT NULL,
"credits_granted_total" integer DEFAULT 0 NOT NULL,
"created_by_account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE RESTRICT,
"completed_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_admin_campaign_kind_ck" CHECK ("kind" = 'quota_reset'),
CONSTRAINT "ai_credit_admin_campaign_status_ck" CHECK ("status" IN ('applying', 'completed', 'failed')),
CONSTRAINT "ai_credit_admin_campaign_period_ck" CHECK ("period_end" > "period_start"),
CONSTRAINT "ai_credit_admin_campaign_totals_ck" CHECK ("eligible_count" >= 0 AND "recipient_count" >= 0 AND "credits_granted_total" >= 0)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_admin_campaign_period_idx" ON "ai_credit_admin_campaign" ("period_start", "created_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_credit_purchase" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"offer_id" uuid NOT NULL REFERENCES "ai_credit_offer"("id") ON DELETE RESTRICT,
"credits_snapshot" integer NOT NULL,
"price_thb_snapshot" integer NOT NULL,
"status" text DEFAULT 'pending' NOT NULL,
"provider_checkout_session_id" text,
"payment_id" uuid REFERENCES "payment"("id") ON DELETE SET NULL,
"grant_id" uuid,
"fulfilled_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_purchase_credits_ck" CHECK ("credits_snapshot" > 0),
CONSTRAINT "ai_credit_purchase_price_ck" CHECK ("price_thb_snapshot" > 0),
CONSTRAINT "ai_credit_purchase_status_ck" CHECK ("status" IN ('pending', 'paid', 'failed', 'cancelled'))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_purchase_account_idx" ON "ai_credit_purchase" ("account_id", "created_at");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_purchase_checkout_uq" ON "ai_credit_purchase" ("provider_checkout_session_id") WHERE "provider_checkout_session_id" IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_purchase_grant_uq" ON "ai_credit_purchase" ("grant_id") WHERE "grant_id" IS NOT NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_credit_admin_campaign_recipient" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"campaign_id" uuid NOT NULL REFERENCES "ai_credit_admin_campaign"("id") ON DELETE CASCADE,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"plan_key_snapshot" text NOT NULL,
"monthly_allowance_snapshot" integer NOT NULL,
"reset_balance_before" integer NOT NULL,
"credits_granted" integer DEFAULT 0 NOT NULL,
"grant_id" uuid,
"status" text NOT NULL,
"skip_reason" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_admin_recipient_status_ck" CHECK ("status" IN ('granted', 'skipped')),
CONSTRAINT "ai_credit_admin_recipient_amounts_ck" CHECK ("monthly_allowance_snapshot" >= 0 AND "reset_balance_before" >= 0 AND "credits_granted" >= 0)
);
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_admin_recipient_campaign_account_uq" ON "ai_credit_admin_campaign_recipient" ("campaign_id", "account_id");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_admin_recipient_account_idx" ON "ai_credit_admin_campaign_recipient" ("account_id", "created_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_credit_grant" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"kind" text NOT NULL,
"granted_credits" integer NOT NULL,
"remaining_credits" integer NOT NULL,
"starts_at" timestamp with time zone DEFAULT now() NOT NULL,
"expires_at" timestamp with time zone,
"credit_period_id" uuid REFERENCES "ai_credit_period"("id") ON DELETE SET NULL,
"purchase_id" uuid REFERENCES "ai_credit_purchase"("id") ON DELETE SET NULL,
"gift_code_redemption_id" uuid REFERENCES "gift_code_redemption"("id") ON DELETE SET NULL,
"admin_campaign_id" uuid REFERENCES "ai_credit_admin_campaign"("id") ON DELETE SET NULL,
"created_by_account_id" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"note" text,
"revoked_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_grant_kind_ck" CHECK ("kind" IN ('topup', 'admin_reset', 'admin_grant', 'gift_code', 'legacy_bonus')),
CONSTRAINT "ai_credit_grant_amount_ck" CHECK ("granted_credits" > 0 AND "remaining_credits" >= 0 AND "remaining_credits" <= "granted_credits"),
CONSTRAINT "ai_credit_grant_window_ck" CHECK ("expires_at" IS NULL OR "expires_at" > "starts_at"),
CONSTRAINT "ai_credit_grant_topup_ck" CHECK ("kind" <> 'topup' OR ("purchase_id" IS NOT NULL AND "expires_at" IS NULL)),
CONSTRAINT "ai_credit_grant_admin_reset_ck" CHECK ("kind" <> 'admin_reset' OR ("credit_period_id" IS NOT NULL AND "admin_campaign_id" IS NOT NULL AND "expires_at" IS NOT NULL))
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_grant_account_expiry_idx" ON "ai_credit_grant" ("account_id", "expires_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_grant_account_period_kind_idx" ON "ai_credit_grant" ("account_id", "credit_period_id", "kind");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_grant_purchase_uq" ON "ai_credit_grant" ("purchase_id") WHERE "purchase_id" IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_grant_redemption_uq" ON "ai_credit_grant" ("gift_code_redemption_id") WHERE "gift_code_redemption_id" IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_grant_campaign_account_uq" ON "ai_credit_grant" ("admin_campaign_id", "account_id") WHERE "admin_campaign_id" IS NOT NULL;
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_grant_legacy_period_uq" ON "ai_credit_grant" ("credit_period_id", "kind") WHERE "kind" = 'legacy_bonus' AND "credit_period_id" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "ai_credit_purchase" ADD CONSTRAINT "ai_credit_purchase_grant_fk" FOREIGN KEY ("grant_id") REFERENCES "ai_credit_grant"("id") ON DELETE SET NULL;
--> statement-breakpoint
ALTER TABLE "ai_credit_admin_campaign_recipient" ADD CONSTRAINT "ai_credit_admin_recipient_grant_fk" FOREIGN KEY ("grant_id") REFERENCES "ai_credit_grant"("id") ON DELETE SET NULL;
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "ai_credit_transaction" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"account_id" uuid NOT NULL REFERENCES "account"("id") ON DELETE CASCADE,
"grant_id" uuid REFERENCES "ai_credit_grant"("id") ON DELETE SET NULL,
"credit_period_id" uuid REFERENCES "ai_credit_period"("id") ON DELETE SET NULL,
"usage_event_id" uuid REFERENCES "ai_usage_event"("id") ON DELETE SET NULL,
"kind" text NOT NULL,
"credits_delta" integer NOT NULL,
"reference_key" text,
"metadata" jsonb,
"occurred_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "ai_credit_transaction_kind_ck" CHECK ("kind" IN ('grant', 'consume', 'revoke', 'adjustment')),
CONSTRAINT "ai_credit_transaction_sign_ck" CHECK (
("kind" = 'grant' AND "credits_delta" > 0)
OR ("kind" IN ('consume', 'revoke') AND "credits_delta" < 0)
OR "kind" = 'adjustment'
)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_transaction_account_time_idx" ON "ai_credit_transaction" ("account_id", "occurred_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "ai_credit_transaction_usage_idx" ON "ai_credit_transaction" ("usage_event_id");
--> statement-breakpoint
CREATE UNIQUE INDEX IF NOT EXISTS "ai_credit_transaction_reference_uq" ON "ai_credit_transaction" ("reference_key") WHERE "reference_key" IS NOT NULL;
--> statement-breakpoint
ALTER TABLE "ai_credit_grant" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_grant" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "ai_credit_grant_self_select" ON "ai_credit_grant" FOR SELECT USING ("account_id" = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_credit_transaction" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_transaction" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "ai_credit_transaction_self_select" ON "ai_credit_transaction" FOR SELECT USING ("account_id" = app_current_account());
--> statement-breakpoint
ALTER TABLE "ai_credit_purchase" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_purchase" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY "ai_credit_purchase_self_select" ON "ai_credit_purchase" FOR SELECT USING ("account_id" = app_current_account());
--> statement-breakpoint
REVOKE ALL ON "ai_credit_grant", "ai_credit_transaction", "ai_credit_purchase" FROM app_rls;
--> statement-breakpoint
GRANT SELECT ON "ai_credit_grant", "ai_credit_transaction", "ai_credit_purchase" TO app_rls;
--> statement-breakpoint
ALTER TABLE "ai_credit_offer" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_offer" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_admin_campaign" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_admin_campaign" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_admin_campaign_recipient" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "ai_credit_admin_campaign_recipient" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON "ai_credit_offer", "ai_credit_admin_campaign", "ai_credit_admin_campaign_recipient" FROM app_rls;
--> statement-breakpoint
INSERT INTO "ai_credit_transaction" (
"account_id", "credit_period_id", "kind", "credits_delta", "reference_key", "metadata", "occurred_at"
)
SELECT
p."account_id",
p."id",
'consume',
-LEAST(p."used_credits", p."granted_credits"),
'legacy-monthly-consume:' || p."id"::text,
'{"source":"monthly","migration":"part75"}'::jsonb,
p."updated_at"
FROM "ai_credit_period" p
WHERE p."scope_key" = 'personal'
AND LEAST(p."used_credits", p."granted_credits") > 0
ON CONFLICT ("reference_key") WHERE "reference_key" IS NOT NULL DO NOTHING;
--> statement-breakpoint
WITH migrated AS (
INSERT INTO "ai_credit_grant" (
"account_id", "kind", "granted_credits", "remaining_credits",
"starts_at", "expires_at", "credit_period_id", "note"
)
SELECT
p."account_id",
'legacy_bonus',
GREATEST(p."bonus_credits" - GREATEST(p."used_credits" - p."granted_credits", 0), 0),
GREATEST(p."bonus_credits" - GREATEST(p."used_credits" - p."granted_credits", 0), 0),
p."period_start",
p."period_end",
p."id",
'Migrated from ai_credit_period.bonus_credits'
FROM "ai_credit_period" p
WHERE p."scope_key" = 'personal'
AND GREATEST(p."bonus_credits" - GREATEST(p."used_credits" - p."granted_credits", 0), 0) > 0
ON CONFLICT DO NOTHING
RETURNING "id", "account_id", "credit_period_id", "granted_credits", "starts_at"
)
INSERT INTO "ai_credit_transaction" (
"account_id", "grant_id", "credit_period_id", "kind", "credits_delta", "reference_key", "metadata", "occurred_at"
)
SELECT
m."account_id",
m."id",
m."credit_period_id",
'grant',
m."granted_credits",
'legacy-bonus-grant:' || m."credit_period_id"::text,
'{"source":"legacy_bonus","migration":"part75"}'::jsonb,
m."starts_at"
FROM migrated m
ON CONFLICT ("reference_key") WHERE "reference_key" IS NOT NULL DO NOTHING;
--> statement-breakpoint
UPDATE "ai_credit_period"
SET "bonus_credits" = 0, "updated_at" = now()
WHERE "scope_key" = 'personal' AND "bonus_credits" <> 0;

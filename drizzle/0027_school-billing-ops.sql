CREATE TYPE "public"."school_payment_method" AS ENUM('transfer', 'cheque', 'cash', 'other');--> statement-breakpoint
CREATE TABLE "school_payment" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid NOT NULL,
"subscription_id" uuid NOT NULL,
"amount_thb" integer NOT NULL,
"paid_at" date NOT NULL,
"method" "school_payment_method" DEFAULT 'transfer' NOT NULL,
"reference_no" text,
"note" text,
"recorded_by" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "school_payment" ADD CONSTRAINT "school_payment_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "school_payment" ADD CONSTRAINT "school_payment_subscription_id_subscription_id_fk" FOREIGN KEY ("subscription_id") REFERENCES "public"."subscription"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "school_payment" ADD CONSTRAINT "school_payment_recorded_by_account_id_fk" FOREIGN KEY ("recorded_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "school_payment_school_idx" ON "school_payment" ("school_id", "created_at");
CREATE INDEX "school_payment_sub_idx" ON "school_payment" ("subscription_id");
ALTER TABLE "school" ADD COLUMN "contact_name" text;
ALTER TABLE "school" ADD COLUMN "contact_phone" text;
ALTER TABLE "school" ADD COLUMN "contact_email" text;
ALTER TABLE "school" ADD COLUMN "admin_note" text;

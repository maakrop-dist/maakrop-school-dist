CREATE TABLE "platform_holiday" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"date" date NOT NULL,
"label" text NOT NULL,
"active" boolean DEFAULT true NOT NULL,
"created_by" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE "platform_holiday" ADD CONSTRAINT "platform_holiday_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "platform_holiday_date_idx" ON "platform_holiday" USING btree ("date");
CREATE TABLE "no_class_day" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"classroom_id" uuid,
"date" date NOT NULL,
"label" text NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE "no_class_day" ADD CONSTRAINT "no_class_day_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "no_class_day" ADD CONSTRAINT "no_class_day_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE cascade ON UPDATE no action;
CREATE INDEX "no_class_day_workspace_idx" ON "no_class_day" USING btree ("workspace_id","date");

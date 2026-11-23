CREATE TABLE "leave_reason" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"label" text NOT NULL,
"symbol" text NOT NULL,
"system_key" text,
"sort_order" integer DEFAULT 0 NOT NULL,
"active" boolean DEFAULT true NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE "leave_reason" ADD CONSTRAINT "leave_reason_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "leave_reason_workspace_idx" ON "leave_reason" USING btree ("workspace_id");
CREATE UNIQUE INDEX "leave_reason_system_uq" ON "leave_reason" USING btree ("workspace_id","system_key") WHERE system_key IS NOT NULL;
ALTER TABLE "attendance_record" ADD COLUMN "leave_reason_id" uuid;
ALTER TABLE "attendance_record" ADD CONSTRAINT "attendance_record_leave_reason_id_leave_reason_id_fk" FOREIGN KEY ("leave_reason_id") REFERENCES "public"."leave_reason"("id") ON DELETE set null ON UPDATE no action;

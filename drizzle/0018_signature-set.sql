CREATE TABLE "signature_set" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"workspace_id" uuid NOT NULL,
"name" text NOT NULL,
"slots" jsonb NOT NULL,
"date_mode" text DEFAULT 'blank' NOT NULL,
"fixed_date" date,
"is_default" boolean DEFAULT false NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE "signature_set" ADD CONSTRAINT "signature_set_workspace_id_workspace_id_fk" FOREIGN KEY ("workspace_id") REFERENCES "public"."workspace"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "signature_set_workspace_idx" ON "signature_set" USING btree ("workspace_id");

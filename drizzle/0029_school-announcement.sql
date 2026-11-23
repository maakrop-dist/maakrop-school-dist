CREATE TYPE "public"."school_announcement_status" AS ENUM('draft', 'published', 'archived');--> statement-breakpoint
CREATE TABLE "school_announcement" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_id" uuid NOT NULL,
"title" text NOT NULL,
"body" jsonb NOT NULL,
"body_html" text NOT NULL,
"excerpt" text NOT NULL,
"cover_s3_key" text,
"audience_teachers" boolean DEFAULT true NOT NULL,
"audience_students" boolean DEFAULT true NOT NULL,
"audience_parents" boolean DEFAULT true NOT NULL,
"status" "school_announcement_status" DEFAULT 'draft' NOT NULL,
"pinned" boolean DEFAULT false NOT NULL,
"published_at" timestamp with time zone,
"edited_at" timestamp with time zone,
"created_by" uuid NOT NULL,
"updated_by" uuid,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "school_announcement" ADD CONSTRAINT "school_announcement_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "school_announcement" ADD CONSTRAINT "school_announcement_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "school_announcement" ADD CONSTRAINT "school_announcement_updated_by_account_id_fk" FOREIGN KEY ("updated_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
CREATE INDEX "school_announcement_feed_idx" ON "school_announcement" ("school_id", "status", "pinned", "published_at");

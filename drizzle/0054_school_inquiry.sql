CREATE TABLE IF NOT EXISTS "school_inquiry" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"school_name" text NOT NULL,
"province" text,
"contact_name" text NOT NULL,
"contact_role" text,
"email" text NOT NULL,
"phone" text NOT NULL,
"student_count" integer NOT NULL,
"teacher_count" integer NOT NULL,
"service_duration" text NOT NULL,
"message" text,
"locale" text DEFAULT 'th' NOT NULL,
"source" text DEFAULT 'for-schools' NOT NULL,
"status" text DEFAULT 'new' NOT NULL,
"consented_at" timestamp with time zone DEFAULT now() NOT NULL,
"email_sent_at" timestamp with time zone,
"email_message_id" text,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "school_inquiry_student_count_ck" CHECK ("student_count" BETWEEN 1 AND 1000000),
CONSTRAINT "school_inquiry_teacher_count_ck" CHECK ("teacher_count" BETWEEN 1 AND 100000),
CONSTRAINT "school_inquiry_duration_ck" CHECK ("service_duration" IN ('one_term', 'one_year', 'multi_year')),
CONSTRAINT "school_inquiry_locale_ck" CHECK ("locale" IN ('th', 'en')),
CONSTRAINT "school_inquiry_status_ck" CHECK ("status" IN ('new', 'contacted', 'qualified', 'closed'))
);
CREATE INDEX IF NOT EXISTS "school_inquiry_created_idx"
ON "school_inquiry" ("created_at");
CREATE INDEX IF NOT EXISTS "school_inquiry_status_idx"
ON "school_inquiry" ("status", "created_at");
CREATE INDEX IF NOT EXISTS "school_inquiry_duration_idx"
ON "school_inquiry" ("service_duration", "created_at");
CREATE INDEX IF NOT EXISTS "school_inquiry_email_idx"
ON "school_inquiry" ("email", "created_at");
ALTER TABLE "school_inquiry" ENABLE ROW LEVEL SECURITY;

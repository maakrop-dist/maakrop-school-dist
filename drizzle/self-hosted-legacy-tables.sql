-- Maakrop Self-Hosted — Idempotent Legacy Tables (pre-journal db:push tables)

-- Runs after 0000..0023 (so base enums exist) and before 0024+.



CREATE TABLE IF NOT EXISTS "school_invite" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"role" "school_invite_role" DEFAULT 'teacher' NOT NULL,
	"display_name" text NOT NULL,
	"teacher_code" text,
	"email" text,
	"token_uuid" uuid DEFAULT gen_random_uuid() NOT NULL,
	"expires_at" timestamp with time zone,
	"used_at" timestamp with time zone,
	"used_by_account_id" uuid,
	"created_by" uuid NOT NULL,
	"revoked_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "school_invite_token_uuid_unique" UNIQUE("token_uuid")
);

CREATE TABLE IF NOT EXISTS "submission" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"teacher_membership_id" uuid NOT NULL,
	"ref_type" "submission_ref_type" NOT NULL,
	"ref_id" uuid NOT NULL,
	"academic_term_id" uuid NOT NULL,
	"version" integer DEFAULT 1 NOT NULL,
	"payload" jsonb,
	"status" "submission_status" DEFAULT 'submitted' NOT NULL,
	"is_locked" boolean DEFAULT true NOT NULL,
	"unlocked_by" uuid,
	"returned_reason" text,
	"submitted_at" timestamp with time zone DEFAULT now() NOT NULL,
	"acknowledged_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "custom_form" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"title" text NOT NULL,
	"description" text,
	"status" "custom_form_status" DEFAULT 'draft' NOT NULL,
	"academic_term_id" uuid,
	"created_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "custom_form_entry" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"form_id" uuid NOT NULL,
	"teacher_membership_id" uuid NOT NULL,
	"student_id" uuid NOT NULL,
	"values" jsonb,
	"status" "custom_entry_status" DEFAULT 'draft' NOT NULL,
	"submitted_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "custom_form_field" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"form_id" uuid NOT NULL,
	"label" text NOT NULL,
	"field_type" "custom_field_type" DEFAULT 'text' NOT NULL,
	"value_options" jsonb,
	"position" integer DEFAULT 0 NOT NULL,
	"required" boolean DEFAULT false NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "bell_period" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"bell_template_id" uuid NOT NULL,
	"period_no" integer NOT NULL,
	"display_no" integer,
	"label" text,
	"kind" "period_kind" DEFAULT 'class' NOT NULL,
	"start_time" time NOT NULL,
	"end_time" time NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "bell_period_template_period_uq" UNIQUE("bell_template_id","period_no")
);

CREATE TABLE IF NOT EXISTS "bell_template" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"name" text NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "building" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"name" text NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "room" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"building_id" uuid,
	"name" text NOT NULL,
	"code" text,
	"room_type" "room_type" DEFAULT 'general' NOT NULL,
	"capacity" integer,
	"max_concurrent_groups" integer DEFAULT 1,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "room_max_groups_ck" CHECK (max_concurrent_groups IS NULL OR max_concurrent_groups >= 1)
);

CREATE TABLE IF NOT EXISTS "assignment_assistant" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"teaching_assignment_id" uuid NOT NULL,
	"teacher_membership_id" uuid NOT NULL,
	"note" text,
	"added_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "assignment_assistant_uq" UNIQUE("teaching_assignment_id","teacher_membership_id")
);

CREATE TABLE IF NOT EXISTS "draft_slot" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"draft_id" uuid NOT NULL,
	"teaching_assignment_id" uuid NOT NULL,
	"classroom_id" uuid NOT NULL,
	"teacher_membership_id" uuid NOT NULL,
	"subject_id" uuid NOT NULL,
	"day_of_week" integer NOT NULL,
	"period_no" integer NOT NULL,
	"room_id" uuid,
	"combined_group_id" uuid,
	"block_id" uuid NOT NULL,
	"block_version" integer DEFAULT 1 NOT NULL,
	"locked" boolean DEFAULT false NOT NULL,
	"updated_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "draft_slot_class_cell_uq" UNIQUE("draft_id","classroom_id","day_of_week","period_no"),
	CONSTRAINT "draft_slot_day_ck" CHECK (day_of_week BETWEEN 1 AND 5)
);

CREATE TABLE IF NOT EXISTS "schedule_claim" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"draft_id" uuid NOT NULL,
	"registrar_membership_id" uuid NOT NULL,
	"scope" "schedule_claim_scope" NOT NULL,
	"education_level" "education_level",
	"grade_number" integer,
	"classroom_id" uuid,
	"released_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "schedule_job" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"academic_term_id" uuid NOT NULL,
	"draft_id" uuid NOT NULL,
	"status" "schedule_job_status" DEFAULT 'queued' NOT NULL,
	"phase" text,
	"progress" integer DEFAULT 0 NOT NULL,
	"params" jsonb,
	"result" jsonb,
	"error" text,
	"cancel_requested" boolean DEFAULT false NOT NULL,
	"requested_by" uuid,
	"started_at" timestamp with time zone,
	"finished_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "scheduling_requirement" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"academic_term_id" uuid NOT NULL,
	"teaching_assignment_id" uuid NOT NULL,
	"periods_per_week" integer NOT NULL,
	"block_pattern" jsonb,
	"max_per_day" integer DEFAULT 1 NOT NULL,
	"min_days_between" integer,
	"required_room_id" uuid,
	"required_room_type" "room_type",
	"allowed_days" integer[],
	"source" "requirement_source" DEFAULT 'registrar' NOT NULL,
	"confirmed_by" uuid,
	"confirmed_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "scheduling_requirement_ta_uq" UNIQUE("teaching_assignment_id"),
	CONSTRAINT "scheduling_requirement_ppw_ck" CHECK (periods_per_week BETWEEN 1 AND 40),
	CONSTRAINT "scheduling_requirement_mpd_ck" CHECK (max_per_day >= 1)
);

CREATE TABLE IF NOT EXISTS "teacher_availability" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"academic_term_id" uuid NOT NULL,
	"teacher_membership_id" uuid NOT NULL,
	"day_of_week" integer NOT NULL,
	"period_no" integer NOT NULL,
	"kind" text DEFAULT 'unavailable' NOT NULL,
	"reason" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "teacher_availability_uq" UNIQUE("school_id","academic_term_id","teacher_membership_id","day_of_week","period_no"),
	CONSTRAINT "teacher_availability_day_ck" CHECK (day_of_week BETWEEN 1 AND 5)
);

CREATE TABLE IF NOT EXISTS "teaching_handover" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"from_ta_id" uuid NOT NULL,
	"to_ta_id" uuid NOT NULL,
	"from_teacher_id" uuid NOT NULL,
	"to_teacher_id" uuid NOT NULL,
	"reason" text,
	"transferred_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "template_lock" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"academic_term_id" uuid NOT NULL,
	"education_level" "education_level",
	"grade_number" integer,
	"classroom_id" uuid,
	"day_of_week" integer,
	"period_no" integer NOT NULL,
	"kind" "template_lock_kind" DEFAULT 'reserved' NOT NULL,
	"label" text,
	"created_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "template_lock_day_ck" CHECK (day_of_week IS NULL OR (day_of_week BETWEEN 1 AND 5)),
	CONSTRAINT "template_lock_scope_ck" CHECK (classroom_id IS NULL OR (education_level IS NULL AND grade_number IS NULL)),
	CONSTRAINT "template_lock_grade_ck" CHECK (grade_number IS NULL OR education_level IS NOT NULL)
);

CREATE TABLE IF NOT EXISTS "timetable_draft" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"school_id" uuid NOT NULL,
	"academic_term_id" uuid NOT NULL,
	"name" text NOT NULL,
	"status" timetable_draft_status DEFAULT 'draft' NOT NULL,
	"base_draft_id" uuid,
	"created_by" uuid,
	"published_at" timestamp with time zone,
	"published_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "material_category" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" text NOT NULL,
	"name_en" text,
	"sort_order" integer DEFAULT 0 NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS "teaching_material" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"title" text NOT NULL,
	"description" text,
	"category_id" uuid,
	"tags" text[] DEFAULT '{}' NOT NULL,
	"s3_key" text NOT NULL,
	"file_size" integer NOT NULL,
	"file_kind" "material_file_kind" DEFAULT 'html' NOT NULL,
	"file_name" text,
	"mime_type" text,
	"bridge_protocol_version" integer,
	"config_schema_version" integer,
	"bridge_validated_at" timestamp with time zone,
	"cover_s3_key" text,
	"access_level" "material_access_level" DEFAULT 'free' NOT NULL,
	"status" "material_status" DEFAULT 'draft' NOT NULL,
	"features" text[] DEFAULT '{}' NOT NULL,
	"allow_camera" boolean DEFAULT false NOT NULL,
	"allow_microphone" boolean DEFAULT false NOT NULL,
	"allow_download" boolean DEFAULT false NOT NULL,
	"guide_doc" jsonb,
	"guide_html" text,
	"guide_markdown" text,
	"prompt_markdown" text,
	"view_count" integer DEFAULT 0 NOT NULL,
	"created_by" uuid,
	"updated_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- Core RLS helper functions (from db/rls/policies.sql, required by 0025+ RLS policies)
CREATE OR REPLACE FUNCTION app_current_account() RETURNS uuid
  LANGUAGE sql STABLE AS $$ SELECT NULLIF(current_setting('app.current_account_id', true), '')::uuid $$;

CREATE OR REPLACE FUNCTION app_owned_workspace_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$ SELECT id FROM workspace WHERE owner_account_id = app_current_account() $$;

CREATE OR REPLACE FUNCTION app_linked_student_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT student_id FROM student_account WHERE account_id = app_current_account()
    UNION
    SELECT student_id FROM parent_link WHERE account_id = app_current_account()
  $$;

CREATE OR REPLACE FUNCTION app_teacher_school_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT school_id FROM teacher_membership
    WHERE account_id = app_current_account() AND status = 'active' AND school_id IS NOT NULL
  $$;

CREATE OR REPLACE FUNCTION app_registrar_school_ids() RETURNS SETOF uuid
  LANGUAGE plpgsql STABLE AS $$
  BEGIN
    RETURN QUERY
      SELECT school_id FROM registrar_membership
      WHERE account_id = app_current_account() AND status = 'active';
  END
  $$;

CREATE OR REPLACE FUNCTION app_student_school_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT DISTINCT s.school_id FROM student_account sa
      JOIN student s ON s.id = sa.student_id
      WHERE sa.account_id = app_current_account() AND s.school_id IS NOT NULL
  $$;

CREATE OR REPLACE FUNCTION app_parent_school_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT DISTINCT s.school_id FROM parent_link pl
      JOIN student s ON s.id = pl.student_id
      WHERE pl.account_id = app_current_account() AND s.school_id IS NOT NULL
  $$;

CREATE OR REPLACE FUNCTION app_school_classroom_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT ta.classroom_id FROM teaching_assignment ta
      JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
      JOIN classroom c ON c.id = ta.classroom_id AND c.school_id = tm.school_id
      WHERE tm.account_id = app_current_account() AND tm.status = 'active' AND tm.school_id IS NOT NULL
    UNION
    SELECT ha.classroom_id FROM homeroom_assignment ha
      JOIN teacher_membership tm ON tm.id = ha.teacher_membership_id
      JOIN classroom c ON c.id = ha.classroom_id AND c.school_id = tm.school_id
      WHERE tm.account_id = app_current_account() AND tm.status = 'active' AND tm.school_id IS NOT NULL
  $$;

CREATE OR REPLACE FUNCTION app_teacher_membership_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT id FROM teacher_membership WHERE account_id = app_current_account() AND status = 'active'
  $$;

CREATE OR REPLACE FUNCTION app_homeroom_classroom_ids() RETURNS SETOF uuid
  LANGUAGE sql STABLE AS $$
    SELECT ha.classroom_id FROM homeroom_assignment ha
      JOIN teacher_membership tm ON tm.id = ha.teacher_membership_id
      WHERE tm.account_id = app_current_account() AND tm.status = 'active'
  $$;

CREATE OR REPLACE FUNCTION app_homeroom_can_view(cid uuid, dt homeroom_data_type) RETURNS boolean
  LANGUAGE sql STABLE AS $$
    SELECT cid IN (SELECT app_homeroom_classroom_ids())
       AND EXISTS (SELECT 1 FROM homeroom_permission hp WHERE hp.classroom_id = cid AND hp.data_type = dt AND hp.can_view)
  $$;

CREATE OR REPLACE FUNCTION app_managed_class_fund_ids() RETURNS SETOF uuid
  LANGUAGE plpgsql STABLE SECURITY DEFINER
  SET search_path = public, pg_temp
  AS $$
  BEGIN
    RETURN QUERY
      SELECT m.fund_id
      FROM class_fund_manager m
        JOIN student_account sa ON sa.student_id = m.student_id
        JOIN cohort_member cm ON cm.id = m.cohort_member_id AND cm.student_id = m.student_id
        JOIN class_fund f ON f.id = m.fund_id AND f.cohort_id = cm.cohort_id
      WHERE sa.account_id = app_current_account()
        AND m.status = 'active'
        AND cm.status = 'active';
  END
  $$;
REVOKE ALL ON FUNCTION app_managed_class_fund_ids() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_managed_class_fund_ids() TO app_rls, maakrop_service;

-- Pre-journal db:push columns on core tables
ALTER TABLE "registrar_membership"
  ADD COLUMN IF NOT EXISTS "status" "membership_status" DEFAULT 'active' NOT NULL,
  ADD COLUMN IF NOT EXISTS "joined_at" timestamp with time zone DEFAULT now() NOT NULL,
  ADD COLUMN IF NOT EXISTS "left_at" timestamp with time zone;
ALTER TABLE "school" ADD COLUMN IF NOT EXISTS "deputy_academic_name" text;
ALTER TABLE "academic_term" ADD COLUMN IF NOT EXISTS "grades_released_at" timestamp with time zone;
ALTER TABLE "classroom" ADD COLUMN IF NOT EXISTS "default_room_id" uuid;
ALTER TABLE "subscription"
  ADD COLUMN IF NOT EXISTS "billed_student_count" integer,
  ADD COLUMN IF NOT EXISTS "teacher_seats" integer,
  ADD COLUMN IF NOT EXISTS "student_quota" integer,
  ADD COLUMN IF NOT EXISTS "teacher_seat_price_thb" integer,
  ADD COLUMN IF NOT EXISTS "student_unit_price_thb" integer;
ALTER TABLE "school" ADD COLUMN IF NOT EXISTS "allow_teacher_self_assign" boolean DEFAULT false NOT NULL;
ALTER TABLE "classroom" ADD COLUMN IF NOT EXISTS "bell_template_id" uuid;
ALTER TABLE "combined_group" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "timetable_slot" ADD COLUMN IF NOT EXISTS "room_id" uuid;
ALTER TABLE "learning_unit" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "no_class_day" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "leave_reason" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "grading_template" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "audit_log" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "document_template" ADD COLUMN IF NOT EXISTS "school_id" uuid;
ALTER TABLE "signature_set" ADD COLUMN IF NOT EXISTS "school_id" uuid;

-- Pre-journal db:push enum values on base enums
ALTER TYPE "public"."subscription_plan" ADD VALUE IF NOT EXISTS 'school_annual';
ALTER TYPE "public"."enrollment_change_type" ADD VALUE IF NOT EXISTS 'graduate';
ALTER TYPE "public"."enrollment_change_type" ADD VALUE IF NOT EXISTS 'retain';
ALTER TYPE "public"."enrollment_end_reason" ADD VALUE IF NOT EXISTS 'promoted';

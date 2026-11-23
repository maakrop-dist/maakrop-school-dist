-- Maakrop Self-Hosted — Idempotent Legacy Enums (pre-journal db:push enums + material_file_kind)

-- Runs before 0000..0263.



DO $$ BEGIN
  CREATE TYPE "public"."school_invite_role" AS ENUM('teacher', 'registrar');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."submission_ref_type" AS ENUM('score', 'attendance', 'form', 'evaluation', 'offering_attendance', 'offering_score');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."submission_status" AS ENUM('submitted', 'acknowledged', 'returned');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."custom_entry_status" AS ENUM('draft', 'submitted');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."custom_field_type" AS ENUM('select', 'text', 'number');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."custom_form_status" AS ENUM('draft', 'open', 'closed');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."room_type" AS ENUM('general', 'homeroom', 'science_lab', 'computer', 'language_lab', 'sport', 'music', 'art', 'library', 'other');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."requirement_source" AS ENUM('teacher', 'registrar');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."schedule_claim_scope" AS ENUM('level', 'grade', 'classroom');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."schedule_job_status" AS ENUM('queued', 'running', 'succeeded', 'partial', 'failed', 'canceled');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."template_lock_kind" AS ENUM('break', 'activity', 'assembly', 'reserved');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."timetable_draft_status" AS ENUM('draft', 'published', 'archived');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."material_access_level" AS ENUM('open', 'free', 'pro', 'pro_plus', 'max');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."material_file_kind" AS ENUM('html', 'pdf', 'image', 'document', 'archive', 'other');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE "public"."material_status" AS ENUM('draft', 'published', 'archived');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

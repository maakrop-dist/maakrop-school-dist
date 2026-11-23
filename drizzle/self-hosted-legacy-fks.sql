-- Maakrop Self-Hosted — Idempotent Legacy Foreign Keys & Indexes

-- Automatically executed after incremental drizzle/*.sql migrations.



DO $$ BEGIN
  ALTER TABLE "school_invite" ADD CONSTRAINT "school_invite_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "school_invite" ADD CONSTRAINT "school_invite_used_by_account_id_account_id_fk" FOREIGN KEY ("used_by_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "school_invite" ADD CONSTRAINT "school_invite_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "submission" ADD CONSTRAINT "submission_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "submission" ADD CONSTRAINT "submission_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "submission" ADD CONSTRAINT "submission_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "submission" ADD CONSTRAINT "submission_unlocked_by_account_id_fk" FOREIGN KEY ("unlocked_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form" ADD CONSTRAINT "custom_form_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form" ADD CONSTRAINT "custom_form_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form" ADD CONSTRAINT "custom_form_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form_entry" ADD CONSTRAINT "custom_form_entry_form_id_custom_form_id_fk" FOREIGN KEY ("form_id") REFERENCES "public"."custom_form"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form_entry" ADD CONSTRAINT "custom_form_entry_teacher_membership_id_teacher_membership_id_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form_entry" ADD CONSTRAINT "custom_form_entry_student_id_student_id_fk" FOREIGN KEY ("student_id") REFERENCES "public"."student"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "custom_form_field" ADD CONSTRAINT "custom_form_field_form_id_custom_form_id_fk" FOREIGN KEY ("form_id") REFERENCES "public"."custom_form"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "bell_period" ADD CONSTRAINT "bell_period_bell_template_id_bell_template_id_fk" FOREIGN KEY ("bell_template_id") REFERENCES "public"."bell_template"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "bell_template" ADD CONSTRAINT "bell_template_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "building" ADD CONSTRAINT "building_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "room" ADD CONSTRAINT "room_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "room" ADD CONSTRAINT "room_building_id_building_id_fk" FOREIGN KEY ("building_id") REFERENCES "public"."building"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "assignment_assistant" ADD CONSTRAINT "assignment_assistant_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "assignment_assistant" ADD CONSTRAINT "assignment_assistant_added_by_account_id_fk" FOREIGN KEY ("added_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "assignment_assistant" ADD CONSTRAINT "assignment_assistant_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "assignment_assistant" ADD CONSTRAINT "assignment_assistant_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_draft_id_timetable_draft_id_fk" FOREIGN KEY ("draft_id") REFERENCES "public"."timetable_draft"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_room_id_room_id_fk" FOREIGN KEY ("room_id") REFERENCES "public"."room"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_updated_by_account_id_fk" FOREIGN KEY ("updated_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_subject_fk" FOREIGN KEY ("subject_id") REFERENCES "public"."subject"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "draft_slot" ADD CONSTRAINT "draft_slot_combined_instance_fk" FOREIGN KEY ("draft_combined_block_id","draft_id") REFERENCES "public"."draft_combined_block"("id","draft_id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_claim" ADD CONSTRAINT "schedule_claim_draft_id_timetable_draft_id_fk" FOREIGN KEY ("draft_id") REFERENCES "public"."timetable_draft"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_claim" ADD CONSTRAINT "schedule_claim_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_claim" ADD CONSTRAINT "schedule_claim_registrar_fk" FOREIGN KEY ("registrar_membership_id") REFERENCES "public"."registrar_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_job" ADD CONSTRAINT "schedule_job_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_job" ADD CONSTRAINT "schedule_job_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_job" ADD CONSTRAINT "schedule_job_draft_id_timetable_draft_id_fk" FOREIGN KEY ("draft_id") REFERENCES "public"."timetable_draft"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "schedule_job" ADD CONSTRAINT "schedule_job_requested_by_account_id_fk" FOREIGN KEY ("requested_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "scheduling_requirement" ADD CONSTRAINT "scheduling_requirement_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "scheduling_requirement" ADD CONSTRAINT "scheduling_requirement_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "scheduling_requirement" ADD CONSTRAINT "scheduling_requirement_required_room_id_room_id_fk" FOREIGN KEY ("required_room_id") REFERENCES "public"."room"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "scheduling_requirement" ADD CONSTRAINT "scheduling_requirement_confirmed_by_account_id_fk" FOREIGN KEY ("confirmed_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "scheduling_requirement" ADD CONSTRAINT "scheduling_requirement_ta_fk" FOREIGN KEY ("teaching_assignment_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teacher_availability" ADD CONSTRAINT "teacher_availability_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teacher_availability" ADD CONSTRAINT "teacher_availability_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teacher_availability" ADD CONSTRAINT "teacher_availability_teacher_fk" FOREIGN KEY ("teacher_membership_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_handover" ADD CONSTRAINT "teaching_handover_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_handover" ADD CONSTRAINT "teaching_handover_transferred_by_account_id_fk" FOREIGN KEY ("transferred_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_handover" ADD CONSTRAINT "teaching_handover_from_ta_fk" FOREIGN KEY ("from_ta_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_handover" ADD CONSTRAINT "teaching_handover_to_ta_fk" FOREIGN KEY ("to_ta_id") REFERENCES "public"."teaching_assignment"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_handover" ADD CONSTRAINT "teaching_handover_from_teacher_fk" FOREIGN KEY ("from_teacher_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_handover" ADD CONSTRAINT "teaching_handover_to_teacher_fk" FOREIGN KEY ("to_teacher_id") REFERENCES "public"."teacher_membership"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "template_lock" ADD CONSTRAINT "template_lock_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "template_lock" ADD CONSTRAINT "template_lock_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "template_lock" ADD CONSTRAINT "template_lock_classroom_id_classroom_id_fk" FOREIGN KEY ("classroom_id") REFERENCES "public"."classroom"("id") ON DELETE cascade ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "template_lock" ADD CONSTRAINT "template_lock_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "timetable_draft" ADD CONSTRAINT "timetable_draft_school_id_school_id_fk" FOREIGN KEY ("school_id") REFERENCES "public"."school"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "timetable_draft" ADD CONSTRAINT "timetable_draft_academic_term_id_academic_term_id_fk" FOREIGN KEY ("academic_term_id") REFERENCES "public"."academic_term"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "timetable_draft" ADD CONSTRAINT "timetable_draft_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "timetable_draft" ADD CONSTRAINT "timetable_draft_published_by_account_id_fk" FOREIGN KEY ("published_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_material" ADD CONSTRAINT "teaching_material_category_id_material_category_id_fk" FOREIGN KEY ("category_id") REFERENCES "public"."material_category"("id") ON DELETE set null ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_material" ADD CONSTRAINT "teaching_material_created_by_account_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  ALTER TABLE "teaching_material" ADD CONSTRAINT "teaching_material_updated_by_account_id_fk" FOREIGN KEY ("updated_by") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE INDEX IF NOT EXISTS "school_invite_school_idx" ON "school_invite" USING btree ("school_id");

CREATE UNIQUE INDEX IF NOT EXISTS "submission_unit_version_uq" ON "submission" USING btree ("school_id","ref_type","ref_id","academic_term_id","version");

CREATE INDEX IF NOT EXISTS "submission_school_idx" ON "submission" USING btree ("school_id");

CREATE INDEX IF NOT EXISTS "submission_teacher_idx" ON "submission" USING btree ("teacher_membership_id");

CREATE INDEX IF NOT EXISTS "custom_form_school_idx" ON "custom_form" USING btree ("school_id");

CREATE UNIQUE INDEX IF NOT EXISTS "custom_form_entry_unit_uq" ON "custom_form_entry" USING btree ("form_id","student_id","teacher_membership_id");

CREATE INDEX IF NOT EXISTS "custom_form_entry_form_idx" ON "custom_form_entry" USING btree ("form_id");

CREATE INDEX IF NOT EXISTS "custom_form_entry_teacher_idx" ON "custom_form_entry" USING btree ("teacher_membership_id");

CREATE INDEX IF NOT EXISTS "custom_form_field_form_idx" ON "custom_form_field" USING btree ("form_id");

CREATE INDEX IF NOT EXISTS "bell_template_school_idx" ON "bell_template" USING btree ("school_id");

CREATE INDEX IF NOT EXISTS "building_school_idx" ON "building" USING btree ("school_id");

CREATE INDEX IF NOT EXISTS "room_school_idx" ON "room" USING btree ("school_id","room_type");

CREATE INDEX IF NOT EXISTS "assignment_assistant_teacher_idx" ON "assignment_assistant" USING btree ("teacher_membership_id");

CREATE INDEX IF NOT EXISTS "draft_slot_combined_instance_idx" ON "draft_slot" USING btree ("draft_combined_block_id");

CREATE INDEX IF NOT EXISTS "draft_slot_draft_idx" ON "draft_slot" USING btree ("draft_id");

CREATE INDEX IF NOT EXISTS "draft_slot_teacher_idx" ON "draft_slot" USING btree ("draft_id","teacher_membership_id","day_of_week");

CREATE INDEX IF NOT EXISTS "draft_slot_room_idx" ON "draft_slot" USING btree ("draft_id","room_id","day_of_week");

CREATE INDEX IF NOT EXISTS "draft_slot_block_idx" ON "draft_slot" USING btree ("block_id");

CREATE INDEX IF NOT EXISTS "schedule_claim_draft_idx" ON "schedule_claim" USING btree ("draft_id");

CREATE INDEX IF NOT EXISTS "schedule_job_draft_idx" ON "schedule_job" USING btree ("draft_id");

CREATE INDEX IF NOT EXISTS "schedule_job_status_idx" ON "schedule_job" USING btree ("status");

CREATE INDEX IF NOT EXISTS "scheduling_requirement_term_idx" ON "scheduling_requirement" USING btree ("school_id","academic_term_id");

CREATE INDEX IF NOT EXISTS "teaching_handover_school_idx" ON "teaching_handover" USING btree ("school_id");

CREATE INDEX IF NOT EXISTS "template_lock_term_idx" ON "template_lock" USING btree ("school_id","academic_term_id");

CREATE INDEX IF NOT EXISTS "timetable_draft_term_idx" ON "timetable_draft" USING btree ("school_id","academic_term_id");

CREATE UNIQUE INDEX IF NOT EXISTS "timetable_draft_one_published_uq" ON "timetable_draft" USING btree ("school_id","academic_term_id") WHERE "timetable_draft"."status" = 'published';

CREATE UNIQUE INDEX IF NOT EXISTS "timetable_draft_one_working_uq" ON "timetable_draft" USING btree ("school_id","academic_term_id") WHERE "timetable_draft"."is_working" = true;

CREATE INDEX IF NOT EXISTS "teaching_material_status_idx" ON "teaching_material" USING btree ("status","category_id");

CREATE INDEX IF NOT EXISTS "teaching_material_access_idx" ON "teaching_material" USING btree ("status","access_level");

CREATE INDEX IF NOT EXISTS "teaching_material_kind_idx" ON "teaching_material" USING btree ("status","file_kind");

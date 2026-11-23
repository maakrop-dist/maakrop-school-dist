ALTER TABLE "attendance_session" ADD COLUMN "combined_group_id" uuid;
ALTER TABLE "attendance_session" ADD CONSTRAINT "attendance_session_combined_group_id_combined_group_id_fk" FOREIGN KEY ("combined_group_id") REFERENCES "public"."combined_group"("id") ON DELETE set null ON UPDATE no action;
CREATE INDEX "attendance_session_combined_group_idx" ON "attendance_session" USING btree ("combined_group_id");

ALTER TABLE "exam_delivery" ADD COLUMN "guest_fields" jsonb DEFAULT '["studentNumber"]'::jsonb NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_guest_fields_ck"
CHECK (jsonb_typeof("guest_fields") = 'array' AND "guest_fields" <@ '["studentNumber","rollNumber"]'::jsonb);

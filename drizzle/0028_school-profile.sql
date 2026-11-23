CREATE TYPE "public"."school_affiliation" AS ENUM('obec', 'opec', 'local_gov', 'bkk', 'university', 'bpp', 'vocational', 'other');--> statement-breakpoint
ALTER TABLE "school" ADD COLUMN "address_line" text;
ALTER TABLE "school" ADD COLUMN "subdistrict" text;
ALTER TABLE "school" ADD COLUMN "district" text;
ALTER TABLE "school" ADD COLUMN "province" text;
ALTER TABLE "school" ADD COLUMN "postal_code" text;
ALTER TABLE "school" ADD COLUMN "phone" text;
ALTER TABLE "school" ADD COLUMN "school_email" text;
ALTER TABLE "school" ADD COLUMN "website" text;
ALTER TABLE "school" ADD COLUMN "affiliation" "school_affiliation";
ALTER TABLE "school" ADD COLUMN "affiliation_detail" text;
ALTER TABLE "school" ADD COLUMN "education_area" text;
ALTER TABLE "school" ADD COLUMN "ministry_code" text;
ALTER TABLE "school" ADD COLUMN "smis_code" text;
ALTER TABLE "school" ADD COLUMN "director_name" text;
ALTER TABLE "school" ADD COLUMN "director_position" text;
ALTER TABLE "school" ADD COLUMN "logo_s3_key" text;
ALTER TABLE "school" ADD COLUMN "profile_extra" jsonb;

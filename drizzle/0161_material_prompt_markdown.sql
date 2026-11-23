ALTER TABLE "teaching_material"
ADD COLUMN IF NOT EXISTS "guide_markdown" text,
ADD COLUMN IF NOT EXISTS "prompt_markdown" text;

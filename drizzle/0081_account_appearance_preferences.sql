ALTER TABLE "account" ADD COLUMN "appearance_color" text DEFAULT 'original' NOT NULL;
--> statement-breakpoint
ALTER TABLE "account" ADD COLUMN "appearance_font" text DEFAULT 'ibmplex' NOT NULL;
--> statement-breakpoint
ALTER TABLE "account" ADD COLUMN "appearance_font_size" integer DEFAULT 3 NOT NULL;

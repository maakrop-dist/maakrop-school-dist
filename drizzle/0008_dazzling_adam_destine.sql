CREATE TYPE "public"."board_notification_type" AS ENUM('comment_on_post', 'reply_to_comment', 'like_post', 'like_comment', 'solved_comment');--> statement-breakpoint
CREATE TABLE "board_bookmark" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"account_id" uuid NOT NULL,
"post_id" uuid NOT NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_notification" (
"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
"recipient_account_id" uuid NOT NULL,
"type" "board_notification_type" NOT NULL,
"actor_account_id" uuid,
"post_id" uuid,
"comment_id" uuid,
"payload" jsonb,
"read_at" timestamp with time zone,
"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "board_bookmark" ADD CONSTRAINT "board_bookmark_account_id_account_id_fk" FOREIGN KEY ("account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_bookmark" ADD CONSTRAINT "board_bookmark_post_id_board_post_id_fk" FOREIGN KEY ("post_id") REFERENCES "public"."board_post"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "board_notification" ADD CONSTRAINT "board_notification_recipient_account_id_account_id_fk" FOREIGN KEY ("recipient_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_notification" ADD CONSTRAINT "board_notification_actor_account_id_account_id_fk" FOREIGN KEY ("actor_account_id") REFERENCES "public"."account"("id") ON DELETE no action ON UPDATE no action;
ALTER TABLE "board_notification" ADD CONSTRAINT "board_notification_post_id_board_post_id_fk" FOREIGN KEY ("post_id") REFERENCES "public"."board_post"("id") ON DELETE cascade ON UPDATE no action;
ALTER TABLE "board_notification" ADD CONSTRAINT "board_notification_comment_id_board_comment_id_fk" FOREIGN KEY ("comment_id") REFERENCES "public"."board_comment"("id") ON DELETE cascade ON UPDATE no action;
CREATE UNIQUE INDEX "board_bookmark_once_uq" ON "board_bookmark" USING btree ("account_id","post_id");
CREATE INDEX "board_bookmark_account_idx" ON "board_bookmark" USING btree ("account_id","created_at");
CREATE INDEX "board_notification_inbox_idx" ON "board_notification" USING btree ("recipient_account_id","read_at","created_at");
CREATE INDEX "board_notification_agg_idx" ON "board_notification" USING btree ("recipient_account_id","type","post_id","comment_id");

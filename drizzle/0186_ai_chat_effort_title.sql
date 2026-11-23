ALTER TABLE ai_run ADD COLUMN model_config jsonb;
--> statement-breakpoint
ALTER TABLE ai_tier_routing ADD COLUMN effort text;
--> statement-breakpoint
ALTER TABLE ai_task_routing ADD COLUMN effort text;
--> statement-breakpoint
ALTER TABLE ai_user_model_option ADD COLUMN default_effort text;
--> statement-breakpoint
ALTER TABLE ai_conversation_model_preference ADD COLUMN effort text;
--> statement-breakpoint
ALTER TABLE ai_tier_routing ADD CONSTRAINT ai_tier_routing_effort_ck CHECK (effort IS NULL OR effort IN ('none', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max'));
--> statement-breakpoint
ALTER TABLE ai_task_routing ADD CONSTRAINT ai_task_routing_effort_ck CHECK (effort IS NULL OR effort IN ('none', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max'));
--> statement-breakpoint
ALTER TABLE ai_user_model_option ADD CONSTRAINT ai_user_model_option_effort_ck CHECK (default_effort IS NULL OR default_effort IN ('none', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max'));
--> statement-breakpoint
ALTER TABLE ai_conversation_model_preference ADD CONSTRAINT ai_conversation_model_pref_effort_ck CHECK (effort IS NULL OR effort IN ('none', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max'));
--> statement-breakpoint
ALTER TABLE ai_task_routing DROP CONSTRAINT ai_task_routing_task_ck;
--> statement-breakpoint
ALTER TABLE ai_task_routing ADD CONSTRAINT ai_task_routing_task_ck CHECK (task_key IN ('conversation_title', 'intent_route', 'text_rewrite', 'voice_transcribe', 'image_generate', 'image_edit'));

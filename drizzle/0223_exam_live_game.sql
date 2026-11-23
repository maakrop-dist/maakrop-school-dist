ALTER TABLE exam ADD COLUMN game_settings jsonb;
--> statement-breakpoint
ALTER TABLE exam ADD CONSTRAINT exam_game_settings_ck CHECK (
game_settings IS NULL OR (jsonb_typeof(game_settings) = 'object' AND octet_length(game_settings::text) < 32768));
--> statement-breakpoint
CREATE TABLE exam_game_session (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
exam_id uuid NOT NULL REFERENCES exam(id),
revision_id uuid NOT NULL REFERENCES exam_revision(id),
title text NOT NULL CONSTRAINT exam_game_session_title_ck CHECK (char_length(btrim(title)) BETWEEN 1 AND 200),
pin text NOT NULL CONSTRAINT exam_game_session_pin_ck CHECK (pin ~ '^[1-9][0-9]{5}$'),
status text NOT NULL DEFAULT 'lobby' CONSTRAINT exam_game_session_status_ck CHECK (status IN ('lobby', 'running', 'paused', 'ended', 'cancelled')),
pacing text NOT NULL DEFAULT 'self' CONSTRAINT exam_game_session_pacing_ck CHECK (pacing IN ('self', 'host')),
settings jsonb NOT NULL CONSTRAINT exam_game_session_settings_ck CHECK (jsonb_typeof(settings) = 'object' AND octet_length(settings::text) < 32768),
question_ids jsonb NOT NULL CONSTRAINT exam_game_session_questions_ck CHECK (jsonb_typeof(question_ids) = 'array' AND jsonb_array_length(question_ids) BETWEEN 1 AND 300),
locked boolean NOT NULL DEFAULT false,
starts_at timestamptz,
ends_at timestamptz,
started_at timestamptz,
ended_at timestamptz,
expires_at timestamptz NOT NULL,
state_version integer NOT NULL DEFAULT 0,
player_count integer NOT NULL DEFAULT 0 CONSTRAINT exam_game_session_player_count_ck CHECK (player_count >= 0),
player_cap integer CONSTRAINT exam_game_session_player_cap_ck CHECK (player_cap IS NULL OR player_cap >= 1),
reaction_counts jsonb NOT NULL DEFAULT '{}'::jsonb CONSTRAINT exam_game_session_reaction_counts_ck CHECK (jsonb_typeof(reaction_counts) = 'object'),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now()
);
--> statement-breakpoint
CREATE UNIQUE INDEX exam_game_session_live_pin_uq ON exam_game_session(pin) WHERE status IN ('lobby', 'running', 'paused');
--> statement-breakpoint
CREATE INDEX exam_game_session_owner_idx ON exam_game_session(teacher_membership_id, created_at);
--> statement-breakpoint
CREATE INDEX exam_game_session_exam_idx ON exam_game_session(exam_id, created_at);
--> statement-breakpoint
ALTER TABLE exam_game_session ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_session FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_session_teacher_owner ON exam_game_session FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_session.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_session.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_session.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_session.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_game_session
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_game_session.school_id))
WITH CHECK (app_host_allows_school(exam_game_session.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_game_session TO app_rls;
--> statement-breakpoint
CREATE TABLE exam_game_player (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
session_id uuid NOT NULL REFERENCES exam_game_session(id) ON DELETE CASCADE,
nickname text NOT NULL CONSTRAINT exam_game_player_nickname_ck CHECK (char_length(btrim(nickname)) BETWEEN 1 AND 16),
nickname_key text NOT NULL,
avatar_key text NOT NULL CONSTRAINT exam_game_player_avatar_ck CHECK (avatar_key ~ '^[a-z]{2,20}$'),
student_id uuid REFERENCES student(id),
token_hash text NOT NULL,
status text NOT NULL DEFAULT 'active' CONSTRAINT exam_game_player_status_ck CHECK (status IN ('active', 'kicked', 'left')),
seed text NOT NULL CONSTRAINT exam_game_player_seed_ck CHECK (seed ~ '^[A-Za-z0-9_-]{16,64}$'),
question_order jsonb NOT NULL CONSTRAINT exam_game_player_order_ck CHECK (jsonb_typeof(question_order) = 'array'),
score integer NOT NULL DEFAULT 0 CONSTRAINT exam_game_player_score_ck CHECK (score >= 0),
correct_count integer NOT NULL DEFAULT 0,
answered_count integer NOT NULL DEFAULT 0,
streak integer NOT NULL DEFAULT 0,
best_streak integer NOT NULL DEFAULT 0,
correct_ms_total bigint NOT NULL DEFAULT 0,
powerups jsonb NOT NULL DEFAULT '{}'::jsonb CONSTRAINT exam_game_player_powerups_ck CHECK (jsonb_typeof(powerups) = 'object'),
current_index integer NOT NULL DEFAULT 0,
current_question_id uuid,
served_at timestamptz,
deadline_at timestamptz,
finished_at timestamptz,
joined_at timestamptz NOT NULL DEFAULT now(),
last_seen_at timestamptz NOT NULL DEFAULT now(),
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_game_player_token_uq UNIQUE (token_hash),
CONSTRAINT exam_game_player_nickname_uq UNIQUE (session_id, nickname_key)
);
--> statement-breakpoint
CREATE INDEX exam_game_player_board_idx ON exam_game_player(session_id, score DESC, correct_ms_total, joined_at);
--> statement-breakpoint
CREATE UNIQUE INDEX exam_game_player_student_uq ON exam_game_player(session_id, student_id) WHERE student_id IS NOT NULL;
--> statement-breakpoint
ALTER TABLE exam_game_player ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_player FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_player_teacher_owner ON exam_game_player FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_player.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_player.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_player.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_player.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_game_player
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_game_player.school_id))
WITH CHECK (app_host_allows_school(exam_game_player.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_game_player TO app_rls;
--> statement-breakpoint
CREATE TABLE exam_game_answer (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
session_id uuid NOT NULL REFERENCES exam_game_session(id) ON DELETE CASCADE,
player_id uuid NOT NULL REFERENCES exam_game_player(id) ON DELETE CASCADE,
question_id uuid NOT NULL,
answer jsonb,
outcome text NOT NULL CONSTRAINT exam_game_answer_outcome_ck CHECK (outcome IN ('correct', 'partial', 'incorrect', 'timeout', 'skipped')),
fraction numeric(5, 4) NOT NULL DEFAULT 0 CONSTRAINT exam_game_answer_fraction_ck CHECK (fraction BETWEEN 0 AND 1),
elapsed_ms integer NOT NULL DEFAULT 0 CONSTRAINT exam_game_answer_elapsed_ck CHECK (elapsed_ms >= 0),
speed_points integer NOT NULL DEFAULT 0,
streak_points integer NOT NULL DEFAULT 0,
multiplier numeric(5, 2) NOT NULL DEFAULT 1,
points integer NOT NULL DEFAULT 0 CONSTRAINT exam_game_answer_points_ck CHECK (points >= 0),
powerups text[] NOT NULL DEFAULT '{}',
answered_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_game_answer_once_uq UNIQUE (player_id, question_id)
);
--> statement-breakpoint
CREATE INDEX exam_game_answer_question_idx ON exam_game_answer(session_id, question_id);
--> statement-breakpoint
ALTER TABLE exam_game_answer ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_answer FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_answer_teacher_owner ON exam_game_answer FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_answer.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_answer.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_answer.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_answer.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_game_answer
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_game_answer.school_id))
WITH CHECK (app_host_allows_school(exam_game_answer.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_game_answer TO app_rls;
--> statement-breakpoint
CREATE TABLE exam_game_powerup_use (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
session_id uuid NOT NULL REFERENCES exam_game_session(id) ON DELETE CASCADE,
player_id uuid NOT NULL REFERENCES exam_game_player(id) ON DELETE CASCADE,
question_id uuid NOT NULL,
kind text NOT NULL CONSTRAINT exam_game_powerup_use_kind_ck CHECK (kind IN ('fifty_fifty', 'double_pick', 'second_chance', 'double_points', 'streak_shield', 'time_plus', 'skip')),
effect jsonb NOT NULL DEFAULT '{}'::jsonb,
created_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_game_powerup_use_once_uq UNIQUE (player_id, question_id, kind)
);
--> statement-breakpoint
CREATE INDEX exam_game_powerup_use_session_idx ON exam_game_powerup_use(session_id);
--> statement-breakpoint
ALTER TABLE exam_game_powerup_use ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_powerup_use FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_powerup_use_teacher_owner ON exam_game_powerup_use FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_powerup_use.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_powerup_use.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_powerup_use.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_powerup_use.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_game_powerup_use
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_game_powerup_use.school_id))
WITH CHECK (app_host_allows_school(exam_game_powerup_use.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_game_powerup_use TO app_rls;
--> statement-breakpoint
CREATE TABLE exam_game_reaction_event (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id),
school_id uuid REFERENCES school(id),
teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
session_id uuid NOT NULL REFERENCES exam_game_session(id) ON DELETE CASCADE,
seq bigint GENERATED ALWAYS AS IDENTITY,
sticker_key text NOT NULL CONSTRAINT exam_game_reaction_event_key_ck CHECK (char_length(sticker_key) BETWEEN 1 AND 64),
popup boolean NOT NULL DEFAULT false,
created_at timestamptz NOT NULL DEFAULT now()
);
--> statement-breakpoint
CREATE INDEX exam_game_reaction_event_cursor_idx ON exam_game_reaction_event(session_id, seq);
--> statement-breakpoint
ALTER TABLE exam_game_reaction_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_reaction_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_reaction_event_teacher_owner ON exam_game_reaction_event FOR ALL USING (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_reaction_event.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_reaction_event.school_id)) WITH CHECK (
EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_reaction_event.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_reaction_event.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.exam_game_reaction_event
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school(exam_game_reaction_event.school_id))
WITH CHECK (app_host_allows_school(exam_game_reaction_event.school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_game_reaction_event TO app_rls;
--> statement-breakpoint
INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exam_live_game', 'grading', 'state', 'hard', '["personal", "school"]'::jsonb, 214)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state)
SELECT profile.plan_key, fd.id, 'on'
FROM feature_definition fd
CROSS JOIN (VALUES ('free'), ('teacher_pro'), ('teacher_pro_plus'), ('teacher_max'), ('school_annual')) AS profile(plan_key)
WHERE fd.key = 'grading.exam_live_game'
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state)
SELECT existing.subscription_id, fd.id, 'on'
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key = 'grading.exam_live_game'
ON CONFLICT (subscription_id, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO feature_definition (key, category, value_type, restriction_mode, scopes, sort_order)
VALUES ('grading.exam_game_players_max', 'grading', 'quota', 'create_only', '["personal", "school"]'::jsonb, 215)
ON CONFLICT (key) DO NOTHING;
--> statement-breakpoint
INSERT INTO plan_feature_entitlement (plan_key, feature_id, state, limit_value)
SELECT profile.plan_key, fd.id, 'on', profile.limit_value
FROM feature_definition fd
CROSS JOIN (
VALUES ('free', 10), ('teacher_pro', 60), ('teacher_pro_plus', 100), ('teacher_max', 200), ('school_annual', 200)
) AS profile(plan_key, limit_value)
WHERE fd.key = 'grading.exam_game_players_max'
ON CONFLICT (plan_key, feature_id) DO NOTHING;
--> statement-breakpoint
INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state, limit_value)
SELECT existing.subscription_id, fd.id, 'on', 200
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key = 'grading.exam_game_players_max'
ON CONFLICT (subscription_id, feature_id) DO NOTHING;

ALTER TABLE exam ADD COLUMN host_game_settings jsonb;
--> statement-breakpoint
ALTER TABLE exam ADD CONSTRAINT exam_host_game_settings_ck CHECK (host_game_settings IS NULL OR (jsonb_typeof(host_game_settings) = 'object' AND octet_length(host_game_settings::text) < 32768));
--> statement-breakpoint
ALTER TABLE exam_game_session ADD COLUMN host_index integer NOT NULL DEFAULT 0 CHECK (host_index >= 0), ADD COLUMN competition_ended boolean NOT NULL DEFAULT false, ADD COLUMN winner_ids jsonb NOT NULL DEFAULT '[]';
--> statement-breakpoint
ALTER TABLE exam_game_player ADD COLUMN competition_status text NOT NULL DEFAULT 'competing' CHECK (competition_status IN ('competing','eliminated','spectator')), ADD COLUMN mistakes integer NOT NULL DEFAULT 0 CHECK (mistakes >= 0), ADD COLUMN eliminated_at_index integer CHECK (eliminated_at_index >= 0);
--> statement-breakpoint
CREATE TABLE exam_game_round (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id), school_id uuid REFERENCES school(id), teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
session_id uuid NOT NULL REFERENCES exam_game_session(id) ON DELETE CASCADE,
question_id uuid NOT NULL, index integer NOT NULL CHECK (index >= 0),
phase text NOT NULL DEFAULT 'answering' CONSTRAINT exam_game_round_phase_ck CHECK (phase IN ('answering','revealed','ranking')),
opens_at timestamptz NOT NULL, deadline_at timestamptz NOT NULL, closed_at timestamptz,
close_reason text CHECK (close_reason IN ('deadline','host_reveal')), finalized_at timestamptz,
roster jsonb NOT NULL CHECK (jsonb_typeof(roster) = 'array'), choices jsonb NOT NULL CHECK (jsonb_typeof(choices) = 'array'),
CONSTRAINT exam_game_round_index_uq UNIQUE(session_id,index),
CONSTRAINT exam_game_round_time_ck CHECK (deadline_at > opens_at)
);
--> statement-breakpoint
CREATE TABLE exam_game_submission (
id uuid PRIMARY KEY DEFAULT uuidv7(),
workspace_id uuid NOT NULL REFERENCES workspace(id), school_id uuid REFERENCES school(id), teacher_membership_id uuid NOT NULL REFERENCES teacher_membership(id),
session_id uuid NOT NULL REFERENCES exam_game_session(id) ON DELETE CASCADE,
round_id uuid NOT NULL REFERENCES exam_game_round(id) ON DELETE CASCADE,
player_id uuid NOT NULL REFERENCES exam_game_player(id) ON DELETE CASCADE,
option_id uuid NOT NULL, submitted_at timestamptz NOT NULL DEFAULT now(),
CONSTRAINT exam_game_submission_once_uq UNIQUE(round_id,player_id)
);
--> statement-breakpoint
CREATE INDEX exam_game_submission_session_idx ON exam_game_submission(session_id,round_id);
--> statement-breakpoint
ALTER TABLE exam_game_round ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_round FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_round_teacher_owner ON exam_game_round FOR ALL USING (EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_round.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_round.school_id)) WITH CHECK (EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_round.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_round.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON exam_game_round AS RESTRICTIVE FOR ALL TO app_rls USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
ALTER TABLE exam_game_submission ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE exam_game_submission FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
CREATE POLICY exam_game_submission_teacher_owner ON exam_game_submission FOR ALL USING (EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_submission.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_submission.school_id)) WITH CHECK (EXISTS (SELECT 1 FROM teacher_membership tm WHERE tm.id = teacher_membership_id AND tm.account_id = app_current_account() AND tm.status = 'active' AND tm.workspace_id = exam_game_submission.workspace_id AND tm.school_id IS NOT DISTINCT FROM exam_game_submission.school_id));
--> statement-breakpoint
CREATE POLICY school_host_restriction ON exam_game_submission AS RESTRICTIVE FOR ALL TO app_rls USING (app_host_allows_school(school_id)) WITH CHECK (app_host_allows_school(school_id));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON exam_game_round, exam_game_submission TO app_rls, maakrop_service;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION exam_game_host_submit(p_session uuid,p_token_hash text,p_round uuid,p_question uuid,p_option uuid)
RETURNS jsonb LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
DECLARE room exam_game_session%ROWTYPE; actor exam_game_player%ROWTYPE; turn exam_game_round%ROWTYPE; previous exam_game_submission%ROWTYPE; accepted_at timestamptz;
BEGIN
SELECT * INTO room FROM exam_game_session WHERE id=p_session AND pacing='host' FOR SHARE;
IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
SELECT * INTO actor FROM exam_game_player WHERE session_id=p_session AND token_hash=p_token_hash FOR UPDATE;
IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
IF actor.status='kicked' THEN RETURN jsonb_build_object('error','kicked'); END IF;
IF actor.status<>'active' THEN RETURN jsonb_build_object('error','not_found'); END IF;
SELECT * INTO turn FROM exam_game_round WHERE session_id=p_session AND index=room.host_index;
IF NOT FOUND OR room.status<>'running' OR turn.id<>p_round OR turn.question_id<>p_question OR actor.competition_status<>'competing' OR NOT turn.roster @> jsonb_build_array(actor.id::text) THEN RETURN jsonb_build_object('error','not_current'); END IF;
SELECT * INTO previous FROM exam_game_submission WHERE round_id=turn.id AND player_id=actor.id;
IF FOUND THEN
IF previous.option_id<>p_option THEN RETURN jsonb_build_object('error','not_current'); END IF;
RETURN jsonb_build_object('roundId',turn.id,'optionId',previous.option_id,'submittedAt',previous.submitted_at);
END IF;
IF turn.phase<>'answering' THEN RETURN jsonb_build_object('error','not_current'); END IF;
IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(turn.choices) c WHERE c->>'id'=p_option::text) THEN RETURN jsonb_build_object('error','invalid'); END IF;
accepted_at:=clock_timestamp();
IF accepted_at<turn.opens_at OR accepted_at>=turn.deadline_at OR accepted_at>=room.expires_at OR (room.ends_at IS NOT NULL AND accepted_at>=room.ends_at) THEN RETURN jsonb_build_object('error','not_current'); END IF;
INSERT INTO exam_game_submission(workspace_id,school_id,teacher_membership_id,session_id,round_id,player_id,option_id,submitted_at)
VALUES(room.workspace_id,room.school_id,room.teacher_membership_id,room.id,turn.id,actor.id,p_option,accepted_at);
RETURN jsonb_build_object('roundId',turn.id,'optionId',p_option,'submittedAt',accepted_at);
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION exam_game_host_submit(uuid,text,uuid,uuid,uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION exam_game_host_submit(uuid,text,uuid,uuid,uuid) TO maakrop_service;

CREATE OR REPLACE FUNCTION app_can_manage_subject_rewards(p_subject_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM subject s
WHERE s.id = p_subject_id
AND (
app_can_manage_owner_scope(s.workspace_id, s.school_id)
OR EXISTS (
SELECT 1
FROM teaching_assignment ta
JOIN teacher_membership tm ON tm.id = ta.teacher_membership_id
WHERE ta.subject_id = s.id
AND tm.account_id = app_current_account()
AND tm.status = 'active'
)
)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_manage_subject_rewards(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_manage_subject_rewards(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_read_subject_rewards(p_subject_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM subject s
WHERE s.id = p_subject_id
AND app_can_read_owner_scope(s.workspace_id, s.school_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_read_subject_rewards(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_read_subject_rewards(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_play_island(p_island_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM island i
WHERE i.id = p_island_id
AND app_can_read_subject_rewards(i.subject_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_play_island(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_play_island(uuid) TO app_rls;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_can_play_tree(p_tree_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
SELECT EXISTS (
SELECT 1
FROM class_tree t
WHERE t.id = p_tree_id
AND app_can_read_subject_rewards(t.subject_id)
)
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_can_play_tree(uuid) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION app_can_play_tree(uuid) TO app_rls;
--> statement-breakpoint
ALTER TABLE gamification_config ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE gamification_config FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS gamification_config_app_read ON gamification_config;
--> statement-breakpoint
CREATE POLICY gamification_config_app_read ON gamification_config
FOR SELECT TO app_rls
USING (app_can_read_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS gamification_config_app_insert ON gamification_config;
--> statement-breakpoint
CREATE POLICY gamification_config_app_insert ON gamification_config
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS gamification_config_app_update ON gamification_config;
--> statement-breakpoint
CREATE POLICY gamification_config_app_update ON gamification_config
FOR UPDATE TO app_rls
USING (app_can_manage_subject_rewards(subject_id))
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS gamification_config_app_delete ON gamification_config;
--> statement-breakpoint
CREATE POLICY gamification_config_app_delete ON gamification_config
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE student_points_wallet ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE student_points_wallet FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_wallet_app_read ON student_points_wallet;
--> statement-breakpoint
CREATE POLICY student_points_wallet_app_read ON student_points_wallet
FOR SELECT TO app_rls
USING (app_can_read_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_wallet_app_insert ON student_points_wallet;
--> statement-breakpoint
CREATE POLICY student_points_wallet_app_insert ON student_points_wallet
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_wallet_app_update ON student_points_wallet;
--> statement-breakpoint
CREATE POLICY student_points_wallet_app_update ON student_points_wallet
FOR UPDATE TO app_rls
USING (app_can_manage_subject_rewards(subject_id))
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_wallet_app_delete ON student_points_wallet;
--> statement-breakpoint
CREATE POLICY student_points_wallet_app_delete ON student_points_wallet
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE student_points_ledger ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE student_points_ledger FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_ledger_app_read ON student_points_ledger;
--> statement-breakpoint
CREATE POLICY student_points_ledger_app_read ON student_points_ledger
FOR SELECT TO app_rls
USING (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_ledger_app_insert ON student_points_ledger;
--> statement-breakpoint
CREATE POLICY student_points_ledger_app_insert ON student_points_ledger
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_ledger_app_update ON student_points_ledger;
--> statement-breakpoint
CREATE POLICY student_points_ledger_app_update ON student_points_ledger
FOR UPDATE TO app_rls
USING (app_can_manage_subject_rewards(subject_id))
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS student_points_ledger_app_delete ON student_points_ledger;
--> statement-breakpoint
CREATE POLICY student_points_ledger_app_delete ON student_points_ledger
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE student_badge ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE student_badge FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS student_badge_app_read ON student_badge;
--> statement-breakpoint
CREATE POLICY student_badge_app_read ON student_badge
FOR SELECT TO app_rls
USING (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS student_badge_app_insert ON student_badge;
--> statement-breakpoint
CREATE POLICY student_badge_app_insert ON student_badge
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS student_badge_app_update ON student_badge;
--> statement-breakpoint
CREATE POLICY student_badge_app_update ON student_badge
FOR UPDATE TO app_rls
USING (app_can_manage_subject_rewards(subject_id))
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS student_badge_app_delete ON student_badge;
--> statement-breakpoint
CREATE POLICY student_badge_app_delete ON student_badge
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE island ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE island FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS island_app_read ON island;
--> statement-breakpoint
CREATE POLICY island_app_read ON island
FOR SELECT TO app_rls
USING (app_can_read_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_app_insert ON island;
--> statement-breakpoint
CREATE POLICY island_app_insert ON island
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_app_update ON island;
--> statement-breakpoint
CREATE POLICY island_app_update ON island
FOR UPDATE TO app_rls
USING (app_can_manage_subject_rewards(subject_id))
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_app_delete ON island;
--> statement-breakpoint
CREATE POLICY island_app_delete ON island
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE island_plot ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE island_plot FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS island_plot_app_read ON island_plot;
--> statement-breakpoint
CREATE POLICY island_plot_app_read ON island_plot
FOR SELECT TO app_rls
USING (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_plot_app_insert ON island_plot;
--> statement-breakpoint
CREATE POLICY island_plot_app_insert ON island_plot
FOR INSERT TO app_rls
WITH CHECK (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_plot_app_update ON island_plot;
--> statement-breakpoint
CREATE POLICY island_plot_app_update ON island_plot
FOR UPDATE TO app_rls
USING (app_can_play_island(island_id))
WITH CHECK (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_plot_app_delete ON island_plot;
--> statement-breakpoint
CREATE POLICY island_plot_app_delete ON island_plot
FOR DELETE TO app_rls
USING (app_can_play_island(island_id));
--> statement-breakpoint
ALTER TABLE island_decoration ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE island_decoration FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS island_decoration_app_read ON island_decoration;
--> statement-breakpoint
CREATE POLICY island_decoration_app_read ON island_decoration
FOR SELECT TO app_rls
USING (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_decoration_app_insert ON island_decoration;
--> statement-breakpoint
CREATE POLICY island_decoration_app_insert ON island_decoration
FOR INSERT TO app_rls
WITH CHECK (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_decoration_app_update ON island_decoration;
--> statement-breakpoint
CREATE POLICY island_decoration_app_update ON island_decoration
FOR UPDATE TO app_rls
USING (app_can_play_island(island_id))
WITH CHECK (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_decoration_app_delete ON island_decoration;
--> statement-breakpoint
CREATE POLICY island_decoration_app_delete ON island_decoration
FOR DELETE TO app_rls
USING (app_can_play_island(island_id));
--> statement-breakpoint
ALTER TABLE island_event ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE island_event FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS island_event_app_read ON island_event;
--> statement-breakpoint
CREATE POLICY island_event_app_read ON island_event
FOR SELECT TO app_rls
USING (app_can_play_island(island_id));
--> statement-breakpoint
DROP POLICY IF EXISTS island_event_app_insert ON island_event;
--> statement-breakpoint
CREATE POLICY island_event_app_insert ON island_event
FOR INSERT TO app_rls
WITH CHECK (app_can_play_island(island_id));
--> statement-breakpoint
ALTER TABLE coin_wallet ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE coin_wallet FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS coin_wallet_app_read ON coin_wallet;
--> statement-breakpoint
CREATE POLICY coin_wallet_app_read ON coin_wallet
FOR SELECT TO app_rls
USING (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS coin_wallet_app_insert ON coin_wallet;
--> statement-breakpoint
CREATE POLICY coin_wallet_app_insert ON coin_wallet
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS coin_wallet_app_update ON coin_wallet;
--> statement-breakpoint
CREATE POLICY coin_wallet_app_update ON coin_wallet
FOR UPDATE TO app_rls
USING (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
)
WITH CHECK (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS coin_wallet_app_delete ON coin_wallet;
--> statement-breakpoint
CREATE POLICY coin_wallet_app_delete ON coin_wallet
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE coin_ledger ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE coin_ledger FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS coin_ledger_app_read ON coin_ledger;
--> statement-breakpoint
CREATE POLICY coin_ledger_app_read ON coin_ledger
FOR SELECT TO app_rls
USING (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS coin_ledger_app_insert ON coin_ledger;
--> statement-breakpoint
CREATE POLICY coin_ledger_app_insert ON coin_ledger
FOR INSERT TO app_rls
WITH CHECK (
app_can_manage_subject_rewards(subject_id)
OR student_id IN (SELECT app_linked_student_ids())
);
--> statement-breakpoint
DROP POLICY IF EXISTS coin_ledger_app_update ON coin_ledger;
--> statement-breakpoint
CREATE POLICY coin_ledger_app_update ON coin_ledger
FOR UPDATE TO app_rls
USING (app_can_manage_subject_rewards(subject_id))
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS coin_ledger_app_delete ON coin_ledger;
--> statement-breakpoint
CREATE POLICY coin_ledger_app_delete ON coin_ledger
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE class_tree ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE class_tree FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS class_tree_app_read ON class_tree;
--> statement-breakpoint
CREATE POLICY class_tree_app_read ON class_tree
FOR SELECT TO app_rls
USING (app_can_read_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS class_tree_app_insert ON class_tree;
--> statement-breakpoint
CREATE POLICY class_tree_app_insert ON class_tree
FOR INSERT TO app_rls
WITH CHECK (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS class_tree_app_update ON class_tree;
--> statement-breakpoint
CREATE POLICY class_tree_app_update ON class_tree
FOR UPDATE TO app_rls
USING (app_can_read_subject_rewards(subject_id))
WITH CHECK (app_can_read_subject_rewards(subject_id));
--> statement-breakpoint
DROP POLICY IF EXISTS class_tree_app_delete ON class_tree;
--> statement-breakpoint
CREATE POLICY class_tree_app_delete ON class_tree
FOR DELETE TO app_rls
USING (app_can_manage_subject_rewards(subject_id));
--> statement-breakpoint
ALTER TABLE tree_water ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE tree_water FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS tree_water_app_read ON tree_water;
--> statement-breakpoint
CREATE POLICY tree_water_app_read ON tree_water
FOR SELECT TO app_rls
USING (app_can_play_tree(tree_id));
--> statement-breakpoint
DROP POLICY IF EXISTS tree_water_app_insert ON tree_water;
--> statement-breakpoint
CREATE POLICY tree_water_app_insert ON tree_water
FOR INSERT TO app_rls
WITH CHECK (app_can_play_tree(tree_id));

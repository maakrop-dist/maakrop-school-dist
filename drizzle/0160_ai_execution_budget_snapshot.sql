ALTER TABLE "ai_run"
ADD COLUMN IF NOT EXISTS "execution_budget" jsonb,
ADD COLUMN IF NOT EXISTS "budget_policy_revision" integer,
ADD COLUMN IF NOT EXISTS "stop_reason" text,
ADD COLUMN IF NOT EXISTS "main_steps_started" integer NOT NULL DEFAULT 0,
ADD COLUMN IF NOT EXISTS "main_steps_completed" integer NOT NULL DEFAULT 0,
ADD COLUMN IF NOT EXISTS "child_steps_started" integer NOT NULL DEFAULT 0,
ADD COLUMN IF NOT EXISTS "child_steps_completed" integer NOT NULL DEFAULT 0;
ALTER TABLE "ai_run"
DROP CONSTRAINT IF EXISTS "ai_run_budget_policy_revision_ck",
DROP CONSTRAINT IF EXISTS "ai_run_interruption_reason_ck",
DROP CONSTRAINT IF EXISTS "ai_run_stop_reason_ck",
DROP CONSTRAINT IF EXISTS "ai_run_model_step_counters_ck";
ALTER TABLE "ai_run"
ADD CONSTRAINT "ai_run_budget_policy_revision_ck"
CHECK ("budget_policy_revision" IS NULL OR "budget_policy_revision" >= 1),
ADD CONSTRAINT "ai_run_interruption_reason_ck"
CHECK (
"interruption_reason" IS NULL OR
"interruption_reason" IN (
'credit_exhausted',
'connection_interrupted',
'user_stopped',
'awaiting_user_input',
'step_budget_reached',
'time_budget_reached',
'tool_budget_reached',
'no_progress'
)
),
ADD CONSTRAINT "ai_run_stop_reason_ck"
CHECK (
"stop_reason" IS NULL OR
"stop_reason" IN (
'completed',
'step_budget_reached',
'time_budget_reached',
'tool_budget_reached',
'credit_exhausted',
'awaiting_user_input',
'user_stopped',
'connection_interrupted',
'no_progress',
'provider_failure',
'account_blocked',
'paid_operations_paused'
)
),
ADD CONSTRAINT "ai_run_model_step_counters_ck"
CHECK (
"main_steps_started" >= 0 AND
"main_steps_completed" >= 0 AND
"main_steps_completed" <= "main_steps_started" AND
"child_steps_started" >= 0 AND
"child_steps_completed" >= 0 AND
"child_steps_completed" <= "child_steps_started"
);

ALTER TABLE "ai_run" DROP CONSTRAINT IF EXISTS "ai_run_stop_reason_ck";
ALTER TABLE "ai_run"
ADD CONSTRAINT "ai_run_stop_reason_ck"
CHECK (
"stop_reason" IS NULL OR "stop_reason" IN (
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
'model_output_failure',
'tool_failure',
'validation_failure',
'validation_infrastructure_failure',
'persistence_failure',
'account_blocked',
'paid_operations_paused'
)
);

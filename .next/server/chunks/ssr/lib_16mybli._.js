module.exports=[66955,a=>{"use strict";let b=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;a.s(["normalizeAuditTarget",0,function(a){let c=a.targetId??null;return null===c||b.test(c)?{targetId:c,metadata:a.metadata??null}:{targetId:null,metadata:{...a.metadata??{},targetRef:c}}}])},894478,a=>a.a(async(b,c)=>{try{var d=a.i(131778);a.i(672769);var e=a.i(771524),f=a.i(66955),g=b([d]);async function h(a){let b=(0,f.normalizeAuditTarget)(a);await (a.exec??d.serviceDb).insert(e.auditLog).values({actorAccountId:a.actorAccountId,action:a.action,targetType:a.targetType??null,targetId:b.targetId,schoolId:a.schoolId??null,metadata:b.metadata})}[d]=g.then?(await g)():g,a.s(["logAdminAction",0,h]),c()}catch(a){c(a)}},!1),21339,a=>{"use strict";var b=a.i(197850);let c=[25,50,100],d=c[0],e=["failed","succeeded","running","awaiting_approval","queued","cancelled","interrupted"],f=["direct","queued","durable"];function g(a,b){return b.includes(a)?a:""}a.s(["AI_RUN_DEFAULT_PAGE_SIZE",0,d,"AI_RUN_PAGE_SIZES",0,c,"parseRunFilters",0,function(a){return{search:a("search").slice(0,120),status:g(a("status"),e),tier:g(a("tier"),b.AI_TIER_KEYS),provider:a("provider").slice(0,64),channel:a("channel").slice(0,32),lane:g(a("lane"),f),source:a("source").slice(0,64),kind:a("kind").slice(0,64)}},"parseRunPaging",0,function(a){let b=Number.parseInt(a("page"),10),e=Number.parseInt(a("pageSize"),10);return{page:Number.isFinite(b)&&b>0?b:1,pageSize:c.includes(e)?e:d}}])},656e3,a=>a.a(async(b,c)=>{try{var d=a.i(548635),e=a.i(530385),f=a.i(351674),g=a.i(131778);a.i(672769);var h=a.i(764400),i=a.i(290891),j=a.i(894478),k=a.i(171078),l=a.i(141522),m=a.i(21339),n=b([g,j,k]);[g,j,k]=n.then?(await n)():n;let u=f.sql`(extract(epoch from (${i.aiRun.completedAt} - ${i.aiRun.startedAt})) * 1000)::int`,v={id:i.aiRun.id,accountId:i.aiRun.accountId,email:h.account.email,status:i.aiRun.status,channel:i.aiRun.channel,modelTier:i.aiRun.modelTier,provider:i.aiRun.provider,model:i.aiRun.model,creditsUsed:i.aiRun.creditsUsed,providerCostMicro:i.aiRun.providerCostMicro,toolCallCount:i.aiRun.toolCallCount,stepCount:i.aiRun.stepCount,errorCode:i.aiRun.errorCode,createdAt:i.aiRun.createdAt,durationMs:u,executionLane:i.aiRun.executionLane,routeKind:i.aiRun.routeKind,routeSource:i.aiRun.routeSource,exposedToolCount:i.aiRun.exposedToolCount},w=f.sql`
  WITH activity AS (
    SELECT
      r.id::text AS activity_id,
      'run'::text AS activity_type,
      r.id::text AS run_id,
      r.account_id::text AS account_id,
      a.email AS email,
      'ai_chat'::text AS source,
      'model'::text AS kind,
      r.status::text AS status,
      r.channel::text AS channel,
      r.model_tier::text AS model_tier,
      r.provider::text AS provider,
      r.model::text AS model,
      r.credits_used::int AS credits_used,
      r.provider_cost_micro::bigint AS provider_cost_micro,
      r.tool_call_count::int AS tool_call_count,
      r.step_count::int AS step_count,
      r.error_code::text AS error_code,
      r.created_at AS occurred_at,
      CASE
        WHEN r.started_at IS NOT NULL AND r.completed_at IS NOT NULL
        THEN (extract(epoch FROM (r.completed_at - r.started_at)) * 1000)::int
        ELSE NULL
      END AS duration_ms,
      r.execution_lane::text AS execution_lane
      , r.route_kind::text AS route_kind
      , r.route_source::text AS route_source
      , r.exposed_tool_count::int AS exposed_tool_count
    FROM ai_run r
    LEFT JOIN account a ON a.id = r.account_id

    UNION ALL

    SELECT
      e.id::text AS activity_id,
      'standalone'::text AS activity_type,
      NULL::text AS run_id,
      e.account_id::text AS account_id,
      a.email AS email,
      COALESCE(
        NULLIF(e.metrics->>'source', ''),
        CASE WHEN e.kind IN ('assist', 'transcribe') THEN 'teaching_log' ELSE 'system' END
      )::text AS source,
      e.kind::text AS kind,
      COALESCE(NULLIF(e.metrics->>'status', ''), 'succeeded')::text AS status,
      NULL::text AS channel,
      COALESCE(e.model_tier, e.kind)::text AS model_tier,
      e.provider::text AS provider,
      e.model::text AS model,
      e.credits_delta::int AS credits_used,
      e.provider_cost_micro::bigint AS provider_cost_micro,
      0::int AS tool_call_count,
      0::int AS step_count,
      NULLIF(e.metrics->>'errorCode', '')::text AS error_code,
      e.occurred_at AS occurred_at,
      CASE
        WHEN COALESCE(e.metrics->>'durationMs', '') ~ '^[0-9]+$'
        THEN (e.metrics->>'durationMs')::int
        ELSE NULL
      END AS duration_ms,
      NULL::text AS execution_lane
      , NULL::text AS route_kind
      , NULL::text AS route_source
      , 0::int AS exposed_tool_count
    FROM ai_usage_event e
    LEFT JOIN account a ON a.id = e.account_id
    WHERE e.run_id IS NULL
      AND (
        e.kind IN ('assist', 'transcribe')
        OR (
          NULLIF(e.metrics->>'source', '') IS NOT NULL
          AND e.metrics->>'source' <> 'system'
        )
      )
  )
`;function o(a){return"string"==typeof a&&a?a:null}function p(a){return{id:String(a.activity_id),activityType:"standalone"===a.activity_type?"standalone":"run",runId:o(a.run_id),accountId:String(a.account_id),email:o(a.email),source:o(a.source)??"system",kind:o(a.kind)??"model",status:o(a.status)??"succeeded",channel:o(a.channel),modelTier:o(a.model_tier)??"",provider:o(a.provider),model:o(a.model),creditsUsed:Number(a.credits_used??0),providerCostMicro:Number(a.provider_cost_micro??0),toolCallCount:Number(a.tool_call_count??0),stepCount:Number(a.step_count??0),errorCode:o(a.error_code),createdAt:a.occurred_at instanceof Date?a.occurred_at:new Date(String(a.occurred_at)),durationMs:null==a.duration_ms?null:Number(a.duration_ms),executionLane:o(a.execution_lane),routeKind:o(a.route_kind),routeSource:o(a.route_source),exposedToolCount:Number(a.exposed_tool_count??0)}}function q(a){return Array.isArray(a)?a.filter(a=>"string"==typeof a&&!!a).sort():[]}async function r(a={}){var b;let c,d=(c=[],a.status&&c.push(f.sql`status = ${a.status}`),a.tier&&c.push(f.sql`model_tier = ${a.tier}`),a.provider&&c.push(f.sql`provider = ${a.provider}`),a.channel&&c.push(f.sql`channel = ${a.channel}`),a.lane&&c.push(f.sql`execution_lane = ${a.lane}`),a.source&&c.push(f.sql`source = ${a.source}`),a.kind&&c.push(f.sql`kind = ${a.kind}`),a.accountId&&c.push(f.sql`account_id = ${a.accountId}`),a.search?.trim()&&c.push(f.sql`email ILIKE ${(b=a.search.trim(),`%${b.replace(/[\\%_]/g,a=>`\\${a}`)}%`)}`),a.from&&c.push(f.sql`occurred_at >= ${a.from}`),a.to&&c.push(f.sql`occurred_at < ${a.to}`),c.length?f.sql`WHERE ${f.sql.join(c,f.sql` AND `)}`:f.sql``),e=m.AI_RUN_PAGE_SIZES.includes(a.pageSize??0)?a.pageSize:m.AI_RUN_DEFAULT_PAGE_SIZE,[h,i]=await Promise.all([g.serviceDb.execute(f.sql`${w} SELECT count(*)::int AS total FROM activity ${d}`),g.serviceDb.execute(f.sql`
      ${w}
      SELECT
        COALESCE(jsonb_agg(DISTINCT provider) FILTER (WHERE provider IS NOT NULL), '[]'::jsonb) AS providers,
        COALESCE(jsonb_agg(DISTINCT channel) FILTER (WHERE channel IS NOT NULL), '[]'::jsonb) AS channels,
        COALESCE(jsonb_agg(DISTINCT source) FILTER (WHERE source IS NOT NULL), '[]'::jsonb) AS sources,
        COALESCE(jsonb_agg(DISTINCT kind) FILTER (WHERE kind IS NOT NULL), '[]'::jsonb) AS kinds
      FROM activity
    `)]),j=Number(h.rows[0]?.total??0),k=Math.max(1,Math.ceil(j/e)),l=Math.min(Math.max(Math.floor(a.page??1),1),k),n=await g.serviceDb.execute(f.sql`
    ${w}
    SELECT *
    FROM activity
    ${d}
    ORDER BY occurred_at DESC, activity_id DESC
    LIMIT ${e}
    OFFSET ${(l-1)*e}
  `),o=i.rows[0]??{};return{rows:n.rows.map(p),total:j,page:l,pageSize:e,pageCount:k,providers:q(o.providers),channels:q(o.channels),sources:q(o.sources),kinds:q(o.kinds)}}async function s(a){var b;let[c]=await g.serviceDb.select({...v,conversationId:i.aiRun.conversationId,workflowRunId:i.aiRun.workflowRunId,errorMessage:i.aiRun.errorMessage,inputTokens:i.aiRun.inputTokens,cachedInputTokens:i.aiRun.cachedInputTokens,outputTokens:i.aiRun.outputTokens,reasoningTokens:i.aiRun.reasoningTokens,webSearchCount:i.aiRun.webSearchCount,fileCount:i.aiRun.fileCount,pricingVersion:i.aiRun.pricingVersion,attempts:i.aiRun.attempts,routeMetadata:i.aiRun.routeMetadata,executionBudget:i.aiRun.executionBudget,budgetPolicyRevision:i.aiRun.budgetPolicyRevision,stopReason:i.aiRun.stopReason,mainStepsStarted:i.aiRun.mainStepsStarted,mainStepsCompleted:i.aiRun.mainStepsCompleted,childStepsStarted:i.aiRun.childStepsStarted,childStepsCompleted:i.aiRun.childStepsCompleted,interruptionReason:i.aiRun.interruptionReason,resumedFromRunId:i.aiRun.resumedFromRunId}).from(i.aiRun).leftJoin(h.account,(0,d.eq)(h.account.id,i.aiRun.accountId)).where((0,d.eq)(i.aiRun.id,a)).limit(1);if(!c)return null;let f=await g.serviceDb.select({operationKey:i.aiUsageEvent.operationKey,kind:i.aiUsageEvent.kind,credits:i.aiUsageEvent.creditsDelta,occurredAt:i.aiUsageEvent.occurredAt,id:i.aiUsageEvent.id}).from(i.aiUsageEvent).where((0,d.eq)(i.aiUsageEvent.runId,a)).orderBy((0,e.asc)(i.aiUsageEvent.occurredAt),(0,e.asc)(i.aiUsageEvent.id)),j=c.routeMetadata&&"object"==typeof c.routeMetadata?c.routeMetadata:null,m=j?.runCreditLimit,n="number"==typeof m&&Number.isFinite(m)&&m>=0?Math.round(m):null,o=0,p=0,q=f.map(a=>{let b=Math.max(0,Number(a.credits??0)),c=o+b,d=null===n?0:Math.max(0,c-n);p=Math.max(p,d);let e={operationKey:a.operationKey,kind:a.kind,creditsBefore:o,actualCredits:b,creditsAfter:c,overrunCredits:d,occurredAt:a.occurredAt};return o=c,e}),r=a=>{let b=j?.[a];return"number"==typeof b&&Number.isFinite(b)&&b>=0?Math.round(b):0},s=await g.serviceDb.select({id:i.aiToolExecution.id,toolName:i.aiToolExecution.toolName,toolAction:i.aiToolExecution.toolAction,kind:i.aiToolExecution.kind,status:i.aiToolExecution.status,deniedReason:i.aiToolExecution.deniedReason,durationMs:i.aiToolExecution.durationMs,startedAt:i.aiToolExecution.startedAt,resultSummary:i.aiToolExecution.resultSummary}).from(i.aiToolExecution).where((0,d.and)((0,d.eq)(i.aiToolExecution.runId,a),(0,d.ne)(i.aiToolExecution.toolName,k.PAID_TOOL_CLAIM_NAME))).orderBy((0,e.asc)(i.aiToolExecution.startedAt)),t=!s.some(a=>{if("web_search"!==a.toolName)return!1;let b=a.resultSummary&&"object"==typeof a.resultSummary&&!Array.isArray(a.resultSummary)?a.resultSummary:null;return b?.countKnown!==!0}),u=s.map(a=>({id:a.id,toolName:a.toolName,toolAction:a.toolAction,kind:a.kind,status:a.status,deniedReason:a.deniedReason,durationMs:a.durationMs,startedAt:a.startedAt}));return{...{...c,activityType:"run",runId:c.id,source:"ai_chat",kind:"model",providerCostMicro:Number(c.providerCostMicro)},conversationId:c.conversationId,workflowRunId:c.workflowRunId,errorMessage:c.errorMessage,inputTokens:c.inputTokens,cachedInputTokens:c.cachedInputTokens,outputTokens:c.outputTokens,reasoningTokens:c.reasoningTokens,webSearchCount:c.webSearchCount,webSearchCountKnown:t,fileCount:c.fileCount,pricingVersion:c.pricingVersion,attempts:(b=c.attempts,Array.isArray(b)?b.filter(a=>!!a&&"object"==typeof a):[]),routeMetadata:j,executionBudget:c.executionBudget&&"object"==typeof c.executionBudget?c.executionBudget:null,budgetPolicyRevision:c.budgetPolicyRevision,stopReason:c.stopReason,failureClass:(0,l.aiFailureClass)({errorCode:c.errorCode,stopReason:c.stopReason}),mainStepsStarted:c.mainStepsStarted,mainStepsCompleted:c.mainStepsCompleted,childStepsStarted:c.childStepsStarted,childStepsCompleted:c.childStepsCompleted,statefulObservability:{creditLimit:n,totalActualCredits:o,maxOverrunCredits:p,boundaryStopReason:c.interruptionReason??c.errorCode??null,resumeSourceRunId:c.resumedFromRunId,reusedUnits:r("checkpointReuseCount"),revalidatedUnits:r("checkpointRevalidateCount"),rerunLiveUnits:r("checkpointRerunLiveCount"),duplicateWorkAvoided:r("checkpointDuplicateWorkAvoidedCount"),paidOperations:q},tools:u}}async function t(a){let[b]=await g.serviceDb.select({conversationId:i.aiRun.conversationId,accountId:i.aiRun.accountId}).from(i.aiRun).where((0,d.eq)(i.aiRun.id,a.runId)).limit(1);return b?(await (0,j.logAdminAction)({actorAccountId:a.adminAccountId,action:"ai_conversation_revealed",targetType:"ai_run",targetId:a.runId,metadata:{conversationId:b.conversationId,subjectAccountId:b.accountId,reason:a.reason}}),(await g.serviceDb.select({id:i.aiMessage.id,role:i.aiMessage.role,createdAt:i.aiMessage.createdAt,parts:i.aiMessage.parts}).from(i.aiMessage).where((0,d.eq)(i.aiMessage.conversationId,b.conversationId)).orderBy((0,e.asc)(i.aiMessage.seq)).limit(100)).map(a=>{var b;return{id:a.id,role:a.role,createdAt:a.createdAt,text:(b=a.parts,Array.isArray(b)?b.flatMap(a=>a&&"object"==typeof a&&"text"===a.type&&"string"==typeof a.text?[a.text]:[]).join("\n").trim():"")}})):[]}a.s(["listAiRuns",0,r,"readAiRunDetail",0,s,"revealAiConversationForInvestigation",0,t]),c()}catch(a){c(a)}},!1),141522,a=>{"use strict";function b(a){let b=a.errorCode?.trim()||a.stopReason?.trim()||"";return b&&"completed"!==b?"animation_unverified"===b||"animation_validation_failed"===b||"validation_failed"===b?"validation":"animation_validation_unavailable"===b||"animation_validator_not_configured"===b||"animation_validator_unavailable"===b||"animation_validator_environment_mismatch"===b||"animation_validator_process_failed"===b||"animation_validator_invalid_result"===b||"animation_validation_metering_failed"===b||"validator_unavailable"===b||"validator_environment_mismatch"===b?"validation_infrastructure":"step_budget_reached"===b||"time_budget_reached"===b||"tool_budget_reached"===b||"credit_exhausted"===b||"no_progress"===b?"execution_budget":"missing_final_response"===b||"empty_response"===b?"model_output":"tool_failure"===b||b.startsWith("tool_")?"tool":"persistence_failure"===b||"finalization_failure"===b||"assistant_persist_failed"===b?"persistence":"user_stopped"===b||"cancelled"===b||"awaiting_user_input"===b?"user_interaction":"account_blocked"===b||"paid_operations_paused"===b||"daily_limit"===b?"access_policy":"provider_failure"===b||"all_models_failed"===b||"stream_failed"===b||"connection_interrupted"===b?"provider_transport":"unknown":null}a.s(["aiFailureClass",0,b,"aiFailureStopReason",0,function(a){if("account_blocked"===a)return"account_blocked";if("paid_operations_paused"===a)return"paid_operations_paused";if("step_budget_reached"===a||"time_budget_reached"===a||"tool_budget_reached"===a||"credit_exhausted"===a||"no_progress"===a||"connection_interrupted"===a||"user_stopped"===a)return a;let c=b({errorCode:a});return"model_output"===c?"model_output_failure":"tool"===c?"tool_failure":"validation"===c?"validation_failure":"validation_infrastructure"===c?"validation_infrastructure_failure":"persistence"===c?"persistence_failure":"provider_failure"}])},197850,a=>{"use strict";let b=[{key:"light",rank:0,presentation:{nameKey:"tierLight",descKey:"tierLightDesc"},capability:"ai.tier_light"},{key:"economy",rank:1,presentation:{nameKey:"tierEconomy",descKey:"tierEconomyDesc"},capability:"ai.tier_economy"},{key:"balanced",rank:2,presentation:{nameKey:"tierBalanced",descKey:"tierBalancedDesc"},capability:"ai.tier_balanced"},{key:"advanced",rank:3,presentation:{nameKey:"tierAdvanced",descKey:"tierAdvancedDesc"},capability:"ai.tier_advanced"},{key:"max",rank:4,presentation:{nameKey:"tierMax",descKey:"tierMaxDesc"},capability:"ai.tier_max"}],c=b.map(a=>a.key);a.s(["AI_TIERS",0,b,"AI_TIER_KEYS",0,c,"DEFAULT_AI_TIER",0,"economy","aiTiersAtMost",0,function(a){let c=function(a){let c=b.find(b=>b.key===a);if(!c)throw Error(`Unknown AI tier: ${a}`);return c}(a).rank;return b.filter(a=>a.rank<=c).sort((a,b)=>b.rank-a.rank).map(a=>a.key)},"isAiTier",0,function(a){return"string"==typeof a&&c.includes(a)}])},171078,a=>a.a(async(b,c)=>{try{a.i(666680),a.i(672769);var d=a.i(42893),e=b([d]);[d]=e.then?(await e)():e,a.s(["PAID_TOOL_CLAIM_NAME",0,"__paid_tool_claim"]),c()}catch(a){c(a)}},!1)];
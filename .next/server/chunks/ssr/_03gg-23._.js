module.exports=[614815,a=>a.a(async(b,c)=>{try{var d=a.i(137936),e=a.i(305155),f=a.i(942334),g=a.i(713095),h=b([e,f]);function i(a,b=500){return"string"==typeof a&&a.trim()?a.trim().slice(0,b):null}async function j(a){let b=await (0,e.requirePlatformAdmin)();if(!b.ok)return{ok:!1,error:"forbidden"};let c=i(a.feedbackId,64),d=i(a.reason);if(!c)return{ok:!1,error:"invalid_feedback"};if(!d||d.length<10)return{ok:!1,error:"reason_required"};let g=await (0,f.revealAiFeedbackPairForInvestigation)({adminAccountId:b.ctx.account.id,feedbackId:c,reason:d});return g?{ok:!0,pair:g}:{ok:!1,error:"not_found"}}[e,f]=h.then?(await h)():h,(0,g.ensureServerEntryExports)([j]),(0,d.registerServerReference)(j,"401c37c72912c3c90f9a2c63fc1fec38a9fc604410",null),a.s(["revealAiFeedbackPair",0,j]),c()}catch(a){c(a)}},!1),956046,a=>a.a(async(b,c)=>{try{a.i(857929);var d=a.i(51746),e=a.i(73555),f=a.i(742639),g=a.i(474656),h=a.i(614815),i=b([d,e,f,g,h]);[d,e,f,g,h]=i.then?(await i)():i,a.s([]),c()}catch(a){c(a)}},!1),243768,a=>a.a(async(b,c)=>{try{var d=a.i(956046),e=a.i(857929),f=a.i(51746),g=a.i(73555),h=a.i(742639),i=a.i(474656),j=a.i(614815),k=b([d,f,g,h,i,j]);[d,f,g,h,i,j]=k.then?(await k)():k,a.s(["0016885a4de38f94ef2c4922b5079a53312fa95c02",()=>f.dismissGettingStarted,"00878ba565aa1e689e8e4b732c3117d9792b82f437",()=>f.completeGettingStarted,"4001d3fbbb3da09d2f97c9a5c520afa682e44072d7",()=>i.createAssetUploadIntent,"400c3a8bf3b5797cab2fd9d98c444df2c94b7f4d9c",()=>g.saveEvaluationSummaryOverrideAction,"4019a5ad78585af9fab43e0198585eb9d543693a08",()=>h.updateTeachingLogContent,"401c37c72912c3c90f9a2c63fc1fec38a9fc604410",()=>j.revealAiFeedbackPair,"402eccd931a9657245b0ed52d1f33d5d56fb7add41",()=>f.markTourSeen,"40434164d46f7579eaf6249cfee875ccdd2d98b453",()=>g.clearEvaluationSummaryOverrideAction,"4050cf676161cfab129403048a36bf845fb382a58c",()=>e.setLocale,"405eb153f8360f883088131b70dfa0870923a66283",()=>i.createPortfolioWork,"4066947bd3b09dd66e50e302f0f2bc5a72879517c7",()=>h.saveScheduledTeachingLog,"40799ccd544f9e34a2cf31b8e20fe98f22d248b86e",()=>h.removeTeachingLogAssetAction,"40b3829b13863a03e779570e8f661257178b7a601b",()=>h.resolveCaptureLesson,"40bae0febf8b09910f3b16c30633cedd2807b5e7d6",()=>h.deleteTeachingLog,"40c272d823a17f7e04209eaf2ca6ddbf805e2d811f",()=>h.saveManualTeachingLog,"40c7d4bcab1f17575680d3f964f612499042e3ba96",()=>e.setDisplayTimeZone,"40f22fe7a3ecc1d64b3940922e274972528a192d2c",()=>g.saveEvaluationRatingsAction,"6052a2091171c596e22c192c3bda22ebe8a7a2236a",()=>i.finalizeAssetUpload]),c()}catch(a){c(a)}},!1),942334,a=>a.a(async(b,c)=>{try{var d=a.i(93321),e=a.i(530385),f=a.i(351674),g=a.i(131778);a.i(672769);var h=a.i(290891),i=a.i(270832),j=a.i(894478),k=a.i(171078),l=b([g,j,k]);[g,j,k]=l.then?(await l)():l;let q=[25,50,100],r=f.sql`
  WITH feedback_runs AS (
    SELECT
      f.id::text AS feedback_id,
      f.assistant_message_id::text AS assistant_message_id,
      f.rating::text AS rating,
      f.reason_code::text AS reason_code,
      f.reason_note::text AS reason_note,
      f.updated_at AS feedback_at,
      f.account_id::text AS account_id,
      a.email AS email,
      r.id::text AS run_id,
      r.status::text AS status,
      r.provider::text AS provider,
      r.model::text AS model,
      r.model_tier::text AS model_tier,
      r.execution_lane::text AS execution_lane,
      CASE
        WHEN r.started_at IS NOT NULL AND r.completed_at IS NOT NULL
        THEN (extract(epoch FROM (r.completed_at - r.started_at)) * 1000)::int
        ELSE NULL
      END AS duration_ms,
      r.attempts AS attempts,
      COALESCE(r.input_tokens, 0)::int AS input_tokens,
      COALESCE(r.cached_input_tokens, 0)::int AS cached_input_tokens,
      COALESCE(r.output_tokens, 0)::int AS output_tokens,
      COALESCE(r.reasoning_tokens, 0)::int AS reasoning_tokens,
      COALESCE(r.provider_cost_micro, 0)::bigint AS provider_cost_micro,
      COALESCE(r.tool_call_count, 0)::int AS tool_call_count,
      COALESCE(r.step_count, 0)::int AS step_count,
      r.error_code::text AS error_code
    FROM ai_message_feedback f
    LEFT JOIN account a ON a.id = f.account_id
    LEFT JOIN LATERAL (
      SELECT candidate.*
      FROM ai_run candidate
      WHERE candidate.response_message_id = f.assistant_message_id
        AND candidate.account_id = f.account_id
      ORDER BY candidate.created_at DESC
      LIMIT 1
    ) r ON true
  )
`;function m(a){return"string"==typeof a&&a?a:null}function n(a){return Array.isArray(a)?a.filter(a=>"string"==typeof a&&!!a).sort():[]}async function o(a={}){let b=function(a){let b=[];if(("up"===a.rating||"down"===a.rating)&&b.push(f.sql`rating = ${a.rating}`),a.provider?.trim()&&b.push(f.sql`provider = ${a.provider.trim()}`),a.model?.trim()&&b.push(f.sql`model = ${a.model.trim()}`),a.tier?.trim()&&b.push(f.sql`model_tier = ${a.tier.trim()}`),a.search?.trim()){var c;let d=(c=a.search.trim(),`%${c.replace(/[\\%_]/g,a=>`\\${a}`)}%`);b.push(f.sql`(email ILIKE ${d} ESCAPE '\\' OR account_id ILIKE ${d} ESCAPE '\\')`)}return a.from&&b.push(f.sql`feedback_at >= ${a.from}`),a.to&&b.push(f.sql`feedback_at < ${a.to}`),b.length?f.sql`WHERE ${f.sql.join(b,f.sql` AND `)}`:f.sql``}(a),c=q.includes(a.pageSize??0)?a.pageSize:50,[i,j]=await Promise.all([g.serviceDb.execute(f.sql`${r} SELECT count(*)::int AS total FROM feedback_runs ${b}`),g.serviceDb.execute(f.sql`
      ${r}
      SELECT
        COALESCE(jsonb_agg(DISTINCT provider) FILTER (WHERE provider IS NOT NULL), '[]'::jsonb) AS providers,
        COALESCE(jsonb_agg(DISTINCT model) FILTER (WHERE model IS NOT NULL), '[]'::jsonb) AS models,
        COALESCE(jsonb_agg(DISTINCT model_tier) FILTER (WHERE model_tier IS NOT NULL), '[]'::jsonb) AS tiers
      FROM feedback_runs
    `)]),l=Number(i.rows[0]?.total??0),p=Math.max(1,Math.ceil(l/c)),s=Math.min(Math.max(Math.floor(a.page??1),1),p),t=(await g.serviceDb.execute(f.sql`
    ${r}
    SELECT * FROM feedback_runs
    ${b}
    ORDER BY feedback_at DESC, feedback_id DESC
    LIMIT ${c}
    OFFSET ${(s-1)*c}
  `)).rows,u=t.map(a=>m(a.run_id)).filter(a=>!!a),v=new Map;if(u.length)for(let a of(await g.serviceDb.select({id:h.aiToolExecution.id,runId:h.aiToolExecution.runId,toolName:h.aiToolExecution.toolName,toolAction:h.aiToolExecution.toolAction,kind:h.aiToolExecution.kind,status:h.aiToolExecution.status,durationMs:h.aiToolExecution.durationMs}).from(h.aiToolExecution).where((0,d.and)((0,d.inArray)(h.aiToolExecution.runId,u),(0,d.ne)(h.aiToolExecution.toolName,k.PAID_TOOL_CLAIM_NAME))).orderBy((0,e.asc)(h.aiToolExecution.startedAt)))){let b=v.get(a.runId)??[];b.push({id:a.id,toolName:a.toolName,toolAction:a.toolAction,kind:a.kind,status:a.status,durationMs:a.durationMs}),v.set(a.runId,b)}let w=j.rows[0]??{};return{rows:t.map(a=>{var b,c;let d=m(a.run_id);return{feedbackId:String(a.feedback_id),assistantMessageId:String(a.assistant_message_id),rating:"down"===a.rating?"down":"up",reasonCode:m(a.reason_code),reasonNote:m(a.reason_note),feedbackAt:(b=a.feedback_at)instanceof Date?b:new Date(String(b)),accountId:String(a.account_id),email:m(a.email),runId:d,status:m(a.status),provider:m(a.provider),model:m(a.model),modelTier:m(a.model_tier),executionLane:m(a.execution_lane),durationMs:null==a.duration_ms?null:Number(a.duration_ms),attempts:(c=a.attempts,Array.isArray(c)?c.flatMap(a=>{if(!a||"object"!=typeof a)return[];let b="number"==typeof a.durationMs&&Number.isFinite(a.durationMs)?a.durationMs:null;return[{kind:"main"===a.kind||"subagent"===a.kind?a.kind:null,provider:m(a.provider),model:m(a.model),route:m(a.route),ok:"boolean"==typeof a.ok?a.ok:null,errorCode:m(a.errorCode),durationMs:b}]}):[]),inputTokens:Number(a.input_tokens??0),cachedInputTokens:Number(a.cached_input_tokens??0),outputTokens:Number(a.output_tokens??0),reasoningTokens:Number(a.reasoning_tokens??0),providerCostMicro:Number(a.provider_cost_micro??0),toolCallCount:Number(a.tool_call_count??0),stepCount:Number(a.step_count??0),errorCode:m(a.error_code),tools:d?v.get(d)??[]:[]}}),total:l,page:s,pageSize:c,pageCount:p,providers:n(w.providers),models:n(w.models),tiers:n(w.tiers)}}async function p(a){let[b]=await g.serviceDb.select({feedbackId:i.aiMessageFeedback.id,accountId:i.aiMessageFeedback.accountId,assistantMessageId:i.aiMessageFeedback.assistantMessageId,runId:h.aiRun.id,conversationId:h.aiRun.conversationId,triggerMessageId:h.aiRun.triggerMessageId,responseMessageId:h.aiRun.responseMessageId}).from(i.aiMessageFeedback).leftJoin(h.aiRun,(0,d.and)((0,d.eq)(h.aiRun.responseMessageId,i.aiMessageFeedback.assistantMessageId),(0,d.eq)(h.aiRun.accountId,i.aiMessageFeedback.accountId))).where((0,d.eq)(i.aiMessageFeedback.id,a.feedbackId)).orderBy((0,e.desc)(h.aiRun.createdAt)).limit(1);if(!b)return null;if(await (0,j.logAdminAction)({actorAccountId:a.adminAccountId,action:"ai_feedback_pair_revealed",targetType:"ai_message_feedback",targetId:b.feedbackId,metadata:{subjectAccountId:b.accountId,assistantMessageId:b.assistantMessageId,runId:b.runId,triggerMessageId:b.triggerMessageId,responseMessageId:b.responseMessageId,reason:a.reason}}),!b.runId||!b.conversationId||!b.triggerMessageId||!b.responseMessageId)return{runId:b.runId,trigger:null,response:null};let c=await g.serviceDb.select({id:h.aiMessage.id,role:h.aiMessage.role,createdAt:h.aiMessage.createdAt,parts:h.aiMessage.parts}).from(h.aiMessage).where((0,d.and)((0,d.eq)(h.aiMessage.conversationId,b.conversationId),(0,d.inArray)(h.aiMessage.id,[b.triggerMessageId,b.responseMessageId]))).limit(2),f=new Map(c.map(a=>[a.id,a])),k=a=>{var b;let c=f.get(a);return c?{id:c.id,role:"assistant"===c.role||"system"===c.role?c.role:"user",createdAt:c.createdAt,text:(b=c.parts,Array.isArray(b)?b.flatMap(a=>a&&"object"==typeof a&&"text"===a.type&&"string"==typeof a.text?[a.text]:[]).join("\n").trim():"")}:null};return{runId:b.runId,trigger:k(b.triggerMessageId),response:k(b.responseMessageId)}}a.s(["listAiFeedback",0,o,"revealAiFeedbackPairForInvestigation",0,p]),c()}catch(a){c(a)}},!1),171078,a=>a.a(async(b,c)=>{try{a.i(666680),a.i(672769);var d=a.i(42893),e=b([d]);[d]=e.then?(await e)():e,a.s(["PAID_TOOL_CLAIM_NAME",0,"__paid_tool_claim"]),c()}catch(a){c(a)}},!1),406194,a=>{a.v(b=>Promise.all(["server/chunks/ssr/lib_1i9xbko._.js"].map(b=>a.l(b))).then(()=>b(882846)))},363,a=>{a.v(b=>Promise.all(["server/chunks/ssr/lib_year-scope_ts_1tpv1kh._.js"].map(b=>a.l(b))).then(()=>b(6736)))},707629,a=>{a.v(b=>Promise.all(["server/chunks/ssr/[root-of-the-server]__032wsvd._.js","server/chunks/ssr/[root-of-the-server]__18ccgf3._.js","server/chunks/ssr/node_modules_@workflow_world_dist_index_1nywh0j.js","server/chunks/ssr/node_modules_0lfpi78._.js"].map(b=>a.l(b))).then(()=>b(868647)))},417372,a=>{a.v(b=>Promise.all(["server/chunks/ssr/_143dnth._.js"].map(b=>a.l(b))).then(()=>b(528406)))}];
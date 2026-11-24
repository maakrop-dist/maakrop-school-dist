module.exports=[532597,a=>{"use strict";a.s(["AdminDateRangeFilter",()=>b]);let b=(0,a.i(211857).registerClientReference)(function(){throw Error("Attempted to call AdminDateRangeFilter() from the server but AdminDateRangeFilter is on the client. It's not possible to invoke a client function from the server, it can only be rendered as a Component or passed to props of a Client Component.")},"[project]/components/admin/admin-date-range-filter.tsx","AdminDateRangeFilter")},622844,a=>{"use strict";var b=a.i(532597);a.n(b)},984342,a=>{"use strict";a.s(["AiConsoleHeader",()=>c,"AiConsoleNav",()=>d]);var b=a.i(211857);let c=(0,b.registerClientReference)(function(){throw Error("Attempted to call AiConsoleHeader() from the server but AiConsoleHeader is on the client. It's not possible to invoke a client function from the server, it can only be rendered as a Component or passed to props of a Client Component.")},"[project]/components/admin/ai/ai-console-nav.tsx","AiConsoleHeader"),d=(0,b.registerClientReference)(function(){throw Error("Attempted to call AiConsoleNav() from the server but AiConsoleNav is on the client. It's not possible to invoke a client function from the server, it can only be rendered as a Component or passed to props of a Client Component.")},"[project]/components/admin/ai/ai-console-nav.tsx","AiConsoleNav")},92017,a=>{"use strict";var b=a.i(984342);a.n(b)},671859,a=>{"use strict";var b=a.i(907997);a.i(865439);var c=a.i(440129),d=a.i(250669);let e={info:{wrap:"bg-leave-soft border-leave-line",icon:"text-leave",ic:d.InformationCircleIcon},success:{wrap:"bg-present-soft border-present-line",icon:"text-present",ic:d.CheckmarkCircle02Icon},warning:{wrap:"bg-late-soft border-late-line",icon:"text-late",ic:d.Alert01Icon},danger:{wrap:"bg-absent-soft border-absent-line",icon:"text-absent",ic:d.AlertCircleIcon}};a.s(["Alert",0,function({variant:a="info",title:d,children:f,className:g=""}){let h=e[a];return(0,b.jsxs)("div",{role:"alert",className:`flex gap-2.5 rounded-lg border p-3 ${h.wrap} ${g}`,children:[(0,b.jsx)("span",{className:`mt-px shrink-0 ${h.icon}`,children:(0,b.jsx)(c.HugeiconsIcon,{icon:h.ic,size:18,strokeWidth:1.8})}),(0,b.jsxs)("div",{className:"flex min-w-0 flex-col gap-0.5 text-sm",children:[d&&(0,b.jsx)("p",{className:"font-medium text-foreground",children:d}),f&&(0,b.jsx)("div",{className:"text-foreground/70",children:f})]})]})}])},664242,a=>a.a(async(b,c)=>{try{var d=a.i(548635),e=a.i(131778);a.i(672769);var f=a.i(771524),g=a.i(325883),h=b([e,g]);[e,g]=h.then?(await h)():h;let m="ai.alert_error_rate",n="ai.alert_hourly_cost_micro",o="ai.alert_last_sent",p={errorRate:.2,hourlyCostMicro:5e6};async function i(){try{let a=await e.serviceDb.select({key:f.platformSetting.key,value:f.platformSetting.value}).from(f.platformSetting).where((0,d.inArray)(f.platformSetting.key,[m,n])),b=new Map(a.map(a=>[a.key,a.value])),c=(a,b)=>"number"==typeof a&&Number.isFinite(a)&&a>0?a:b;return{errorRate:c(b.get(m),p.errorRate),hourlyCostMicro:c(b.get(n),p.hourlyCostMicro)}}catch(a){return console.error("[ai-alerts] failed to read thresholds, using defaults",a),p}}async function j(a=new Date){let b=new Date(a.getTime()-36e5),[c,d,e]=await Promise.all([(0,g.readAiHealthMetrics)(b,a),i(),(0,g.readAiTotalCostMicro)(b,a)]),f=[],h=c.runs?c.failed/c.runs:0;return c.runs>=10&&h>=d.errorRate&&f.push({kind:"error_rate",value:h,threshold:d.errorRate,detail:{runs:c.runs,failed:c.failed}}),e>=d.hourlyCostMicro&&f.push({kind:"hourly_cost",value:e,threshold:d.hourlyCostMicro,detail:{runs:c.runs,failed:c.failed}}),f}async function k(){let[a]=await e.serviceDb.select({value:f.platformSetting.value}).from(f.platformSetting).where((0,d.eq)(f.platformSetting.key,o)).limit(1),b=a?.value;return b&&"object"==typeof b&&!Array.isArray(b)?b:{}}async function l(a,b=new Date){if(!a.length)return[];let c=await k(),d=a.filter(a=>!function(a,b){if(!a)return!1;let c=Date.parse(a);return!!Number.isFinite(c)&&b.getTime()-c<108e5}(c[a.kind],b));if(!d.length)return[];let g={...c};for(let a of d)g[a.kind]=b.toISOString();return await e.serviceDb.insert(f.platformSetting).values({key:o,value:g}).onConflictDoUpdate({target:f.platformSetting.key,set:{value:g,updatedAt:new Date}}),d}a.s(["ALERT_COOLDOWN_MINUTES",0,180,"claimAlertsToSend",0,l,"evaluateAiAlerts",0,j]),c()}catch(a){c(a)}},!1),325883,a=>a.a(async(b,c)=>{try{var d=a.i(548635),e=a.i(351674),f=a.i(131778);a.i(672769);var g=a.i(290891),h=b([f]);[f]=h.then?(await h)():h;let m=e.sql`case when jsonb_typeof(${g.aiRun.attempts}) = 'array' then jsonb_array_length(${g.aiRun.attempts}) else 0 end`;e.sql`extract(epoch from (${g.aiRun.completedAt} - ${g.aiRun.startedAt}))`;let n=e.sql`
  ${g.aiUsageEvent.runId} is null
  and (
    ${g.aiUsageEvent.kind} in ('assist', 'transcribe')
    or (
      nullif(${g.aiUsageEvent.metrics}->>'source', '') is not null
      and ${g.aiUsageEvent.metrics}->>'source' <> 'system'
    )
  )
`,o=e.sql`coalesce(nullif(${g.aiUsageEvent.metrics}->>'status', ''), 'succeeded')`;async function i(a,b){let c=(0,d.and)((0,d.gte)(g.aiRun.createdAt,a),(0,d.lt)(g.aiRun.createdAt,b)),h=(0,d.and)((0,d.gte)(g.aiUsageEvent.occurredAt,a),(0,d.lt)(g.aiUsageEvent.occurredAt,b),n),[i,j,k,l]=await Promise.all([f.serviceDb.select({runs:e.sql`count(*)::int`,succeeded:e.sql`count(*) filter (where ${g.aiRun.status} = 'succeeded')::int`,failed:e.sql`count(*) filter (where ${g.aiRun.status} = 'failed')::int`,withAttempts:e.sql`count(*) filter (where ${m} > 0)::int`,multiAttempt:e.sql`count(*) filter (where ${m} > 1)::int`,recovered:e.sql`count(*) filter (where ${m} > 1 and ${g.aiRun.status} = 'succeeded')::int`}).from(g.aiRun).where(c),f.serviceDb.select({runs:e.sql`count(*)::int`,succeeded:e.sql`count(*) filter (where ${o} = 'succeeded')::int`,failed:e.sql`count(*) filter (where ${o} = 'failed')::int`}).from(g.aiUsageEvent).where(h),f.serviceDb.execute(e.sql`
      with activity_duration as (
        select (extract(epoch from (completed_at - started_at)) * 1000)::double precision as duration_ms
        from ai_run
        where created_at >= ${a} and created_at < ${b}
          and completed_at is not null and started_at is not null
        union all
        select (metrics->>'durationMs')::double precision as duration_ms
        from ai_usage_event
        where occurred_at >= ${a} and occurred_at < ${b}
          and run_id is null
          and (
            kind in ('assist', 'transcribe')
            or (nullif(metrics->>'source', '') is not null and metrics->>'source' <> 'system')
          )
          and coalesce(metrics->>'durationMs', '') ~ '^[0-9]+(?:\\.[0-9]+)?$'
      )
      select
        percentile_cont(0.95) within group (order by duration_ms)::int as p95,
        percentile_cont(0.5) within group (order by duration_ms)::int as median
      from activity_duration
    `),f.serviceDb.execute(e.sql`
      with activity_error as (
        select error_code::text as code
        from ai_run
        where created_at >= ${a} and created_at < ${b} and error_code is not null
        union all
        select nullif(metrics->>'errorCode', '')::text as code
        from ai_usage_event
        where occurred_at >= ${a} and occurred_at < ${b}
          and run_id is null
          and (
            kind in ('assist', 'transcribe')
            or (nullif(metrics->>'source', '') is not null and metrics->>'source' <> 'system')
          )
          and nullif(metrics->>'errorCode', '') is not null
      )
      select code, count(*)::int as count
      from activity_error
      group by code
      order by count(*) desc
      limit 10
    `)]),p=i[0],q=j[0],r=(p?.runs??0)+(q?.runs??0),s=(p?.succeeded??0)+(q?.succeeded??0),t=(p?.failed??0)+(q?.failed??0),u=p?.withAttempts??0,v=k.rows[0]??{};return{runs:r,succeeded:s,failed:t,successRate:r?s/r:null,p95DurationMs:null==v.p95?null:Number(v.p95),medianDurationMs:null==v.median?null:Number(v.median),fallbackRate:u?(p?.multiAttempt??0)/u:null,recoveredByFallback:p?.recovered??0,errorsByCode:l.rows.map(a=>({code:"string"==typeof a.code?a.code:"unknown",count:Number(a.count??0)}))}}async function j(a,b){let c=e.sql`to_char(${g.aiUsageEvent.occurredAt} at time zone 'Asia/Bangkok', 'YYYY-MM-DD')`;return(await f.serviceDb.select({day:c,credits:e.sql`coalesce(sum(${g.aiUsageEvent.creditsDelta}), 0)::int`,costMicro:e.sql`coalesce(sum(${g.aiUsageEvent.providerCostMicro}), 0)::bigint`,runs:e.sql`(
        count(distinct ${g.aiUsageEvent.runId})
        + count(*) filter (where ${n})
      )::int`}).from(g.aiUsageEvent).where((0,d.and)((0,d.gte)(g.aiUsageEvent.occurredAt,a),(0,d.lt)(g.aiUsageEvent.occurredAt,b))).groupBy(c).orderBy(c)).map(a=>({day:a.day,credits:a.credits,costMicro:Number(a.costMicro),runs:a.runs}))}async function k(a,b){let[c]=await f.serviceDb.select({turns:e.sql`count(distinct ${g.aiUsageEvent.runId})::int`,costMicro:e.sql`coalesce(sum(${g.aiUsageEvent.providerCostMicro}), 0)::bigint`}).from(g.aiUsageEvent).where((0,d.and)((0,d.gte)(g.aiUsageEvent.occurredAt,a),(0,d.lt)(g.aiUsageEvent.occurredAt,b),e.sql`${g.aiUsageEvent.runId} is not null`)),h=c?.turns??0,i=Number(c?.costMicro??0);return{turns:h,costMicro:i,costMicroPerThousand:h?Math.round(i/h*1e3):null}}async function l(a,b){let[c]=await f.serviceDb.select({costMicro:e.sql`coalesce(sum(${g.aiUsageEvent.providerCostMicro}), 0)::bigint`}).from(g.aiUsageEvent).where((0,d.and)((0,d.gte)(g.aiUsageEvent.occurredAt,a),(0,d.lt)(g.aiUsageEvent.occurredAt,b)));return Number(c?.costMicro??0)}a.s(["readAiCostPerThousandTurns",0,k,"readAiDailySeries",0,j,"readAiHealthMetrics",0,i,"readAiTotalCostMicro",0,l]),c()}catch(a){c(a)}},!1),685609,a=>a.a(async(b,c)=>{try{var d=a.i(548635),e=a.i(530385),f=a.i(351674),g=a.i(131778);a.i(672769);var h=a.i(764400),i=a.i(290891),j=b([g]);[g]=j.then?(await j)():j;let o=f.sql`coalesce(sum(${i.aiUsageEvent.providerCostMicro}), 0)::bigint`,p=f.sql`coalesce(sum(${i.aiUsageEvent.creditsDelta}), 0)::int`,q=f.sql`count(*)::int`,r=f.sql`
  ${i.aiUsageEvent.runId} is null
  and (
    ${i.aiUsageEvent.kind} in ('assist', 'transcribe')
    or (
      nullif(${i.aiUsageEvent.metrics}->>'source', '') is not null
      and ${i.aiUsageEvent.metrics}->>'source' <> 'system'
    )
  )
`,s=f.sql`coalesce(nullif(${i.aiUsageEvent.metrics}->>'status', ''), 'succeeded')`;async function k(a,b,c,h){return(await g.serviceDb.select({key:f.sql`${a}`,costMicro:o,credits:p,events:q}).from(i.aiUsageEvent).where((0,d.and)((0,d.gte)(i.aiUsageEvent.occurredAt,b),(0,d.lt)(i.aiUsageEvent.occurredAt,c))).groupBy(a).orderBy((0,e.desc)(f.sql`sum(${i.aiUsageEvent.providerCostMicro})`))).map(a=>({key:a.key??h,label:a.key??h,costMicro:Number(a.costMicro),credits:a.credits,events:a.events}))}async function l(a,b){return(await g.serviceDb.execute(f.sql`
    select
      coalesce(
        nullif(metrics->>'source', ''),
        case
          when run_id is not null then 'ai_chat'
          when kind in ('assist', 'transcribe') then 'teaching_log'
          else 'system'
        end
      )::text as key,
      coalesce(sum(provider_cost_micro), 0)::bigint as cost_micro,
      coalesce(sum(credits_delta), 0)::int as credits,
      count(*)::int as events
    from ai_usage_event
    where occurred_at >= ${a} and occurred_at < ${b}
    group by 1
    order by sum(provider_cost_micro) desc
  `)).rows.map(a=>({key:String(a.key??"system"),label:String(a.key??"system"),costMicro:Number(a.cost_micro??0),credits:Number(a.credits??0),events:Number(a.events??0)}))}async function m(a,b){let[c,e,h,j,m,n,q,t,u]=await Promise.all([g.serviceDb.select({runs:f.sql`count(*)::int`,succeeded:f.sql`count(*) filter (where ${i.aiRun.status} = 'succeeded')::int`,failed:f.sql`count(*) filter (where ${i.aiRun.status} = 'failed')::int`,open:f.sql`count(*) filter (where ${i.aiRun.status} in ('queued', 'running', 'awaiting_approval'))::int`,avgDurationMs:f.sql`avg(extract(epoch from (${i.aiRun.completedAt} - ${i.aiRun.startedAt})) * 1000)::int`}).from(i.aiRun).where((0,d.and)((0,d.gte)(i.aiRun.createdAt,a),(0,d.lt)(i.aiRun.createdAt,b))),g.serviceDb.select({runs:f.sql`count(*)::int`,succeeded:f.sql`count(*) filter (where ${s} = 'succeeded')::int`,failed:f.sql`count(*) filter (where ${s} = 'failed')::int`}).from(i.aiUsageEvent).where((0,d.and)((0,d.gte)(i.aiUsageEvent.occurredAt,a),(0,d.lt)(i.aiUsageEvent.occurredAt,b),r)),g.serviceDb.select({costMicro:o,credits:p}).from(i.aiUsageEvent).where((0,d.and)((0,d.gte)(i.aiUsageEvent.occurredAt,a),(0,d.lt)(i.aiUsageEvent.occurredAt,b))),g.serviceDb.select({total:f.sql`count(distinct ${i.aiUsageEvent.accountId})::int`}).from(i.aiUsageEvent).where((0,d.and)((0,d.gte)(i.aiUsageEvent.occurredAt,a),(0,d.lt)(i.aiUsageEvent.occurredAt,b))),l(a,b),k(i.aiUsageEvent.provider,a,b,"—"),k(i.aiUsageEvent.model,a,b,"—"),k(i.aiUsageEvent.modelTier,a,b,"—"),k(i.aiUsageEvent.kind,a,b,"—")]),v=c[0],w=e[0];return{from:a,to:b,totals:{runs:(v?.runs??0)+(w?.runs??0),succeeded:(v?.succeeded??0)+(w?.succeeded??0),failed:(v?.failed??0)+(w?.failed??0),open:v?.open??0,costMicro:Number(h[0]?.costMicro??0),credits:h[0]?.credits??0,activeAccounts:j[0]?.total??0,avgDurationMs:v?.avgDurationMs??null},bySource:m,byProvider:n,byModel:q,byTier:t,byKind:u}}async function n(a,b,c=15){return(await g.serviceDb.select({accountId:i.aiUsageEvent.accountId,email:h.account.email,credits:p,costMicro:o,runs:f.sql`(
        count(distinct ${i.aiUsageEvent.runId})
        + count(*) filter (where ${r})
      )::int`}).from(i.aiUsageEvent).leftJoin(h.account,(0,d.eq)(h.account.id,i.aiUsageEvent.accountId)).where((0,d.and)((0,d.gte)(i.aiUsageEvent.occurredAt,a),(0,d.lt)(i.aiUsageEvent.occurredAt,b))).groupBy(i.aiUsageEvent.accountId,h.account.email).orderBy((0,e.desc)(f.sql`sum(${i.aiUsageEvent.creditsDelta})`)).limit(c)).map(a=>({accountId:a.accountId,email:a.email,credits:a.credits,costMicro:Number(a.costMicro),runs:a.runs}))}a.s(["readAiAdminOverview",0,m,"readAiHeavyAccounts",0,n]),c()}catch(a){c(a)}},!1),339410,a=>{"use strict";var b=a.i(775145);let c={th:"th-TH",en:"en-GB"};function d(a){return c[a.slice(0,2).toLowerCase()]??"en-GB"}let e={full:{day:"numeric",month:"long",year:"numeric"},medium:{day:"numeric",month:"short",year:"numeric"},short:{day:"numeric",month:"short"}},f={hour:"2-digit",minute:"2-digit",hourCycle:"h23"},g=new Map;function h(a,b,c,d){let e=`${a}|${b}|${d}`,f=g.get(e);return f||(f=new Intl.DateTimeFormat(a,{...c,timeZone:b}),g.set(e,f)),f}function i(a){return a&&(0,b.isWallClock)(a)?a.slice(0,5):a??""}a.s(["formatCalendarDate",0,function(a,c,f="full"){if(!a)return"";let g=(0,b.calendarDateToUtcAnchor)(a);return g?h(d(c),"UTC",e[f],`d:${f}`).format(g):a},"formatInstant",0,function(a,c){let g=(0,b.toInstant)(a);if(!g)return"";let i=c.dateStyle??"medium";return h(d(c.locale),c.timeZone,{...e[i],...f},`dt:${i}`).format(g)},"formatInstantDate",0,function(a,c){let f=(0,b.toInstant)(a);if(!f)return"";let g=c.dateStyle??"medium";return h(d(c.locale),c.timeZone,e[g],`d:${g}`).format(f)},"formatWallClock",0,i,"formatWallClockRange",0,function(a,b){let c=i(a),d=i(b);return c?d?`${c} – ${d}`:c:d}])},440129,a=>{"use strict";var b=a.i(800717);let c={xmlns:"http://www.w3.org/2000/svg",width:24,height:24,viewBox:"0 0 24 24",fill:"none"},d=(0,b.forwardRef)(({color:a="currentColor",size:d=24,strokeWidth:e,absoluteStrokeWidth:f=!1,className:g="",altIcon:h,showAlt:i=!1,icon:j,primaryColor:k,secondaryColor:l,disableSecondaryOpacity:m=!1,...n},o)=>{let p=void 0!==e?f?24*Number(e)/Number(d):e:void 0,q=void 0!==p?{strokeWidth:p,stroke:"currentColor"}:{},r={ref:o,...c,width:d,height:d,color:k||a,className:g,...q,...n},s=[...i&&h?h:j].sort(([,a],[,b])=>{let c=void 0!==a.opacity;return void 0!==b.opacity?1:c?-1:0}).map(([c,d])=>{let e=void 0!==d.opacity,f=e&&!m?d.opacity:void 0,g=l?{...void 0!==d.stroke?{stroke:e?l:k||a}:{fill:e?l:k||a}}:{};return(0,b.createElement)(c,{...d,...q,...g,opacity:f,key:d.key})});return(0,b.createElement)("svg",r,s)});d.displayName="HugeiconsIcon",a.s(["HugeiconsIcon",0,d])},865439,a=>{"use strict";a.i(440129),a.s([])},757425,a=>{"use strict";var b=a.i(800717),c=a.i(767228),d=a.i(836772),d=d;let e=(0,b.cache)(function(){return new Date}),f=(0,b.cache)(function(a){return(0,d.c)({...a,get now(){return a.now??e()}})}),g=(0,b.cache)(async function(a){return f(await (0,c.default)(a))});async function h(a){return g(a?.locale)}a.s(["getFormatter",0,h],757425)}];
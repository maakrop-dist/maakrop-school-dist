module.exports=[496307,e=>e.a(async(t,s)=>{try{var a=e.i(518899),n=e.i(419458),r=e.i(178347),i=e.i(488004),o=e.i(45464),c=e.i(890546),u=t([n,c]);function d(e){throw Object.assign(Error(e),{code:e})}function l(e){return Buffer.from(JSON.stringify({v:1,...e}),"utf8").toString("base64url")}async function _(e){return(0,n.withTenant)(e.accountId,async()=>{let t=((await n.tenantDb.execute(a.sql`
      SELECT m.seq
      FROM ai_run r
      JOIN ai_message m
        ON m.id = r.trigger_message_id
       AND m.account_id = r.account_id
       AND m.conversation_id = r.conversation_id
      WHERE r.id = ${e.runId}::uuid
        AND r.account_id = ${e.accountId}::uuid
        AND r.conversation_id = ${e.currentConversationId}::uuid
      LIMIT 1
    `)).rows??[])[0];return"number"==typeof t?.seq?t.seq:null})}async function p(e){return(0,n.withTenant)(e.accountId,async()=>{let t=((await n.tenantDb.execute(a.sql`
      SELECT target.id::text AS id, target.title
      FROM ai_conversation target
      JOIN ai_conversation current_scope
        ON current_scope.id = ${e.currentConversationId}::uuid
       AND current_scope.account_id = ${e.accountId}::uuid
      WHERE target.id = ${e.targetConversationId}::uuid
        AND target.account_id = ${e.accountId}::uuid
        AND target.scope_kind IS NOT DISTINCT FROM current_scope.scope_kind
        AND target.workspace_id IS NOT DISTINCT FROM current_scope.workspace_id
        AND target.school_id IS NOT DISTINCT FROM current_scope.school_id
      LIMIT 1
    `)).rows??[])[0];return t?.id?{id:t.id,title:t.title??null}:null})}async function I(e){let t=(0,o.normalizeRetrievalQuery)(e.query);t||d("missing_argument"),"current"===e.scope||await (0,c.readAiChatSearchEnabled)(e.accountId)||d("history_search_disabled");let s=Math.max(1,Math.min(6,e.limit??4)),r=await _(e),u="%"+t+"%",l=(0,o.retrievalLexicalTokens)(t).slice(0,6),p=l.length>0?a.sql.join(l.map(e=>{let t=`%${e}%`;return a.sql`CASE WHEN d.content ILIKE ${t} OR c.title ILIKE ${t} THEN 1 ELSE 0 END`}),a.sql` + `):a.sql`0`,I="user"===e.role?"user_message":"assistant"===e.role?"assistant_message":null,A=await (0,n.withTenant)(e.accountId,async()=>(await n.tenantDb.execute(a.sql`SET LOCAL lakebase_bm25.prefilter = on`),await n.tenantDb.execute(a.sql`SET LOCAL lakebase_bm25.default_limit TO 24`),(await n.tenantDb.execute(a.sql`
      SELECT
        d.conversation_id::text AS "conversationId",
        c.title AS "conversationTitle",
        d.document_type AS "documentType",
        d.first_message_id::text AS "firstMessageId",
        d.content,
        src.seq AS "sourceSeq",
        COALESCE(src.created_at, c.last_message_at, c.created_at) AS "sourceAt",
        CASE WHEN c.title ILIKE ${u} THEN true ELSE false END AS "titleMatch",
        CASE WHEN d.content ILIKE ${u} THEN true ELSE false END AS "exactMatch",
        d.search_tsv <@> to_bm25query(
          to_tsvector('simple', ${t}),
          'ai_chat_search_document_bm25_idx'::regclass
        ) AS "lexicalScore"
      FROM ai_chat_search_document d
      JOIN ai_conversation c ON c.id = d.conversation_id AND c.account_id = d.account_id
      JOIN ai_conversation current_scope
        ON current_scope.id = ${e.currentConversationId}::uuid
       AND current_scope.account_id = ${e.accountId}::uuid
      LEFT JOIN ai_message src ON src.id = d.first_message_id AND src.account_id = d.account_id
      WHERE d.account_id = ${e.accountId}::uuid
        AND d.document_type IN ('user_message', 'assistant_message')
        AND (${I}::text IS NULL OR d.document_type = ${I})
        AND d.first_message_id IS NOT NULL
        AND (
          (${e.scope} = 'current' AND d.conversation_id = ${e.currentConversationId}::uuid)
          OR (${e.scope} = 'other' AND d.conversation_id <> ${e.currentConversationId}::uuid)
          OR ${e.scope} = 'all'
        )
        AND c.scope_kind IS NOT DISTINCT FROM current_scope.scope_kind
        AND c.workspace_id IS NOT DISTINCT FROM current_scope.workspace_id
        AND c.school_id IS NOT DISTINCT FROM current_scope.school_id
        AND d.context_generation = (
          SELECT MAX(d2.context_generation)
          FROM ai_chat_search_document d2
          WHERE d2.account_id = d.account_id AND d2.conversation_id = d.conversation_id
        )
        AND (
          d.conversation_id <> ${e.currentConversationId}::uuid
          OR ${r}::int IS NULL
          OR src.seq IS NULL
          OR src.seq < ${r}
        )
      ORDER BY
        CASE WHEN c.title ILIKE ${u} THEN 0 WHEN d.content ILIKE ${u} THEN 1 ELSE 2 END,
        (${p}) DESC,
        "lexicalScore" ASC,
        "sourceAt" DESC
      LIMIT ${s}
    `)).rows??[]));return{query:t,scope:e.scope,hits:A.flatMap(e=>{let t;if(!e.conversationId||!e.firstMessageId||"string"!=typeof e.content)return[];let s=null;if(e.sourceAt instanceof Date)s=e.sourceAt.toISOString();else if("string"==typeof e.sourceAt){let t=new Date(e.sourceAt);Number.isFinite(t.getTime())&&(s=t.toISOString())}return[{conversationRef:e.conversationId,conversationTitle:(0,i.safeSearchMetadataText)(e.conversationTitle),anchorMessageId:e.firstMessageId,role:"assistant_message"===e.documentType?"assistant":"user",position:"number"==typeof e.sourceSeq?e.sourceSeq:null,timestamp:s,snippet:(t=e.content.replace(/\s+/g," ").trim()).length<=320?t:t.slice(0,317)+"…",matchKind:e.titleMatch?"title":e.exactMatch?"exact":"lexical",canReadAround:!0}]})}}async function A(e){return(0,n.withTenant)(e.accountId,async()=>{let t=((await n.tenantDb.execute(a.sql`
      WITH bounds AS (
        SELECT
          COALESCE((
            SELECT MAX(seq)
            FROM ai_message
            WHERE account_id = ${e.accountId}::uuid
              AND conversation_id = ${e.conversationId}::uuid
              AND is_active = true
              AND seq < ${e.anchorSeq}
              AND parts @> '[{"type":"maakrop-context-reset"}]'::jsonb
          ), 0) AS lower_seq,
          (
            SELECT MIN(seq)
            FROM ai_message
            WHERE account_id = ${e.accountId}::uuid
              AND conversation_id = ${e.conversationId}::uuid
              AND is_active = true
              AND seq > ${e.anchorSeq}
              AND parts @> '[{"type":"maakrop-context-reset"}]'::jsonb
          ) AS upper_seq
      )
      SELECT
        lower_seq AS "lowerExclusive",
        upper_seq AS "upperExclusive",
        EXISTS (
          SELECT 1 FROM ai_message m, bounds b
          WHERE m.account_id = ${e.accountId}::uuid
            AND m.conversation_id = ${e.conversationId}::uuid
            AND m.is_active = true
            AND m.seq > b.lower_seq
            AND (b.upper_seq IS NULL OR m.seq < b.upper_seq)
            AND (
              m.parts @> '[{"type":"maakrop-analysis-snapshots"}]'::jsonb
              OR m.parts @> '[{"type":"maakrop-learner-reports"}]'::jsonb
            )
        ) AS "privateAnalysis"
      FROM bounds
    `)).rows??[])[0];return{lowerExclusive:"number"==typeof t?.lowerExclusive?t.lowerExclusive:0,upperExclusive:"number"==typeof t?.upperExclusive?t.upperExclusive:null,privateAnalysis:t?.privateAnalysis===!0}})}function m(e){return e.flatMap(e=>{let t=((0,r.replayTextFromParts)(e.parts)||e.textPreview||"").trim();if(!t||(0,i.searchContentRejectionReason)(t))return[];let s=e.createdAt instanceof Date?e.createdAt:new Date(e.createdAt);return[{messageRef:e.id,role:e.role,position:e.seq,timestamp:Number.isFinite(s.getTime())?s.toISOString():"",content:t}]})}async function E(e){let t,s=await p({accountId:e.accountId,currentConversationId:e.currentConversationId,targetConversationId:e.conversationRef});s||d("not_found"),e.conversationRef===e.currentConversationId||await (0,c.readAiChatSearchEnabled)(e.accountId)||d("history_search_disabled");let r=e.conversationRef===e.currentConversationId?await _(e):null,o=e.cursor?function(e){try{let t=JSON.parse(Buffer.from(e,"base64url").toString("utf8"));if(1!==t.v||"string"!=typeof t.conversationId||"number"!=typeof t.seq||!Number.isInteger(t.seq)||"before"!==t.direction&&"after"!==t.direction)return null;return{conversationId:t.conversationId,seq:t.seq,direction:t.direction}}catch{return null}}(e.cursor):null;e.cursor&&(!o||o.conversationId!==e.conversationRef)&&d("invalid_cursor");let u=o?.seq??null;if(null===u&&e.anchorMessageId){let t=await (0,n.withTenant)(e.accountId,async()=>((await n.tenantDb.execute(a.sql`
        SELECT seq FROM ai_message
        WHERE id = ${e.anchorMessageId}::uuid
          AND account_id = ${e.accountId}::uuid
          AND conversation_id = ${e.conversationRef}::uuid
          AND is_active = true
        LIMIT 1
      `)).rows??[])[0]);u="number"==typeof t?.seq?t.seq:null}if(null===u&&Number.isInteger(e.startTurn)&&Number.isInteger(e.endTurn)){let t=Math.max(1,e.startTurn??1),o=Math.max(t,e.endTurn??t),c=Math.min(6,o-t+1),_=await (0,n.withTenant)(e.accountId,async()=>(await n.tenantDb.execute(a.sql`
        WITH last_reset AS (
          SELECT COALESCE(MAX(seq), 0) AS seq
          FROM ai_message
          WHERE account_id = ${e.accountId}::uuid
            AND conversation_id = ${e.conversationRef}::uuid
            AND is_active = true
            AND parts @> '[{"type":"maakrop-context-reset"}]'::jsonb
            AND (${r}::int IS NULL OR seq < ${r})
        )
        SELECT id::text AS id, role, ai_message.seq, parts, text_preview AS "textPreview", created_at AS "createdAt"
        FROM ai_message, last_reset
        WHERE account_id = ${e.accountId}::uuid
          AND conversation_id = ${e.conversationRef}::uuid
          AND is_active = true
          AND status = 'complete'
          AND role IN ('user', 'assistant')
          AND ai_message.seq > last_reset.seq
          AND (${r}::int IS NULL OR ai_message.seq < ${r})
        ORDER BY ai_message.seq ASC
        OFFSET ${t-1}
        LIMIT ${c}
      `)).rows??[]);_.length||d("not_found"),u=_[0].seq;let p=await A({accountId:e.accountId,conversationId:e.conversationRef,anchorSeq:u});p.privateAnalysis&&d("not_allowed");let I=m(_);I.length||d("not_allowed");let E=_[0].seq,N=_.at(-1).seq,v=E>p.lowerExclusive+1,f=(null===p.upperExclusive||N<p.upperExclusive-1)&&(null===r||N<r-1);return{conversationRef:e.conversationRef,conversationTitle:(0,i.safeSearchMetadataText)(s.title),messages:I,previousCursor:v?l({conversationId:e.conversationRef,seq:E,direction:"before"}):null,nextCursor:f?l({conversationId:e.conversationRef,seq:N,direction:"after"}):null,hasMoreBefore:v,hasMoreAfter:f}}null===u&&d("missing_argument"),null!==r&&u>=r&&d("not_found");let I=await A({accountId:e.accountId,conversationId:e.conversationRef,anchorSeq:u});if(I.privateAnalysis&&d("not_allowed"),o){let s=o.direction;t=await (0,n.withTenant)(e.accountId,async()=>{let t=(await n.tenantDb.execute(a.sql`
        SELECT id::text AS id, role, seq, parts, text_preview AS "textPreview", created_at AS "createdAt"
        FROM ai_message
        WHERE account_id = ${e.accountId}::uuid
          AND conversation_id = ${e.conversationRef}::uuid
          AND is_active = true
          AND status = 'complete'
          AND role IN ('user', 'assistant')
          AND seq > ${I.lowerExclusive}
          AND (${I.upperExclusive}::int IS NULL OR seq < ${I.upperExclusive})
          AND (${r}::int IS NULL OR seq < ${r})
          AND ((${s} = 'before' AND seq < ${o.seq}) OR (${s} = 'after' AND seq > ${o.seq}))
        ORDER BY
          CASE WHEN ${s} = 'before' THEN seq END DESC,
          CASE WHEN ${s} = 'after' THEN seq END ASC
        LIMIT ${6}
      `)).rows??[];return"before"===s?t.reverse():t})}else{let s=Math.max(0,Math.min(3,e.beforeTurns??2)),i=Math.max(0,Math.min(3,e.afterTurns??2));t=await (0,n.withTenant)(e.accountId,async()=>(await n.tenantDb.execute(a.sql`
        WITH around AS (
          (
            SELECT id, role, seq, parts, text_preview, created_at FROM ai_message
            WHERE account_id = ${e.accountId}::uuid
              AND conversation_id = ${e.conversationRef}::uuid
              AND is_active = true AND status = 'complete' AND role IN ('user', 'assistant')
              AND seq > ${I.lowerExclusive} AND seq < ${u}
            ORDER BY seq DESC LIMIT ${s}
          )
          UNION ALL
          (
            SELECT id, role, seq, parts, text_preview, created_at FROM ai_message
            WHERE account_id = ${e.accountId}::uuid
              AND conversation_id = ${e.conversationRef}::uuid
              AND is_active = true AND status = 'complete' AND role IN ('user', 'assistant')
              AND seq = ${u}
            LIMIT 1
          )
          UNION ALL
          (
            SELECT id, role, seq, parts, text_preview, created_at FROM ai_message
            WHERE account_id = ${e.accountId}::uuid
              AND conversation_id = ${e.conversationRef}::uuid
              AND is_active = true AND status = 'complete' AND role IN ('user', 'assistant')
              AND seq > ${u}
              AND (${I.upperExclusive}::int IS NULL OR seq < ${I.upperExclusive})
              AND (${r}::int IS NULL OR seq < ${r})
            ORDER BY seq ASC LIMIT ${i}
          )
        )
        SELECT id::text AS id, role, seq, parts, text_preview AS "textPreview", created_at AS "createdAt"
        FROM around ORDER BY seq ASC LIMIT ${6}
      `)).rows??[])}t.length||d("not_found");let E=m(t);E.length||d("not_allowed");let N=t[0].seq,v=t.at(-1).seq,f=N>I.lowerExclusive+1,g=(null===I.upperExclusive||v<I.upperExclusive-1)&&(null===r||v<r-1);return{conversationRef:e.conversationRef,conversationTitle:s.title,messages:E,previousCursor:f?l({conversationId:e.conversationRef,seq:N,direction:"before"}):null,nextCursor:g?l({conversationId:e.conversationRef,seq:v,direction:"after"}):null,hasMoreBefore:f,hasMoreAfter:g}}[n,c]=u.then?(await u)():u,e.s(["readChatWindow",0,E,"searchChatHistory",0,I]),s()}catch(e){s(e)}},!1),488004,e=>{"use strict";var t=e.i(666680),s=e.i(658774),a=e.i(178347),n=e.i(282327),r=e.i(347697);let i="r4-v1",o=[/-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----/i,/\bsk-(?:proj-)?[A-Za-z0-9_-]{16,}\b/,/\bgithub_pat_[A-Za-z0-9_]{20,}\b/i,/\bgh[pousr]_[A-Za-z0-9]{20,}\b/,/\bxox[baprs]-[A-Za-z0-9-]{16,}\b/i,/\bAKIA[0-9A-Z]{16}\b/,/\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b/,/\b(?:password|passwd|api[_-]?key|client[_-]?secret|access[_-]?token|refresh[_-]?token)\s*[:=]\s*[^\s"'<>]{8,}/i,/\bauthorization\s*:\s*bearer\s+[^\s"'<>]{8,}/i,/https?:\/\/[^\s]+(?:X-Amz-Signature|X-Goog-Signature|[?&](?:token|signature|sig)=)[^\s&]*/i],c=/data:[^\s;,]{1,120}(?:;[^\s,]{0,120})?;base64,/i,u=/(?:[A-Za-z0-9+/]{256,}={0,2}|[A-Za-z0-9_-]{320,})/,d=/นักเรียน|เลขที่|รหัสนักเรียน|student|learner|attendance|คะแนน|score|grade|submission/i,l=/^\s*(?:\d{1,4}[.)\s,:|\t-]|[^\n]{1,80}[|\t,][^\n]{1,160})/;function _(e){return e.replace(/\r\n?/g,"\n").replace(/\u0000/g,"").trim()}function p(e){let t=_(e);return t?o.some(e=>e.test(t))?"secret":c.test(t)||u.test(t)?"binary_or_base64":!function(e){if(e.length<4e3||!d.test(e))return!1;let t=e.split("\n").filter(e=>e.trim().length>0);if(t.length<18)return!1;let s=t.filter(e=>l.test(e)).length;return s>=12||t.length>=40&&s>=8}(t)?null:"large_learner_dataset":"empty"}function I(e,t){let s=[],a=e.trim();for(;a&&(0,r.estimateTokens)(a)>t;){let e=function(e,t){let s=1,a=e.length,n=1;for(;s<=a;){let i=Math.floor((s+a)/2);(0,r.estimateTokens)(e.slice(0,i))<=t?(n=i,s=i+1):a=i-1}let i=e.slice(0,n),o=Math.max(i.lastIndexOf("\n"),i.lastIndexOf(" "));return o>=Math.floor(.6*n)?o:n}(a,t);s.push(a.slice(0,e).trim()),a=a.slice(e).trim()}return a&&s.push(a),s}function A(e){return"complete"===e.status&&("user"===e.role||"assistant"===e.role)}function m(e){if(p(e.content))return[];let s=function(e,t=1200){if(!Number.isFinite(t)||t<32)throw Error("ai_search_chunk_budget_invalid");let s=_(e);if(!s)return[];let a=s.split(/\n{2,}/).flatMap(e=>I(e,t)).filter(Boolean),n=[],i="";for(let e of a){let s=i?`${i}

${e}`:e;if((0,r.estimateTokens)(s)<=t){i=s;continue}i&&n.push(i),i=e}return i&&n.push(i),n.flatMap(e=>(0,r.estimateTokens)(e)<=t?[e]:I(e,t))}(e.content);return s.map((a,n)=>{var o,c;let u=(o=e.documentType,(0,t.createHash)("sha256").update(i).update("\0").update(o).update("\0").update(_(a)).digest("hex"));return{documentType:e.documentType,contextGeneration:e.contextGeneration,firstMessageId:e.firstMessageId,lastMessageId:e.lastMessageId,chunkIndex:n,chunkCount:s.length,content:a,contentHash:u,sourceKey:(c={documentType:e.documentType,contextGeneration:e.contextGeneration,firstMessageId:e.firstMessageId,lastMessageId:e.lastMessageId,chunkIndex:n,contentHash:u},(0,t.createHash)("sha256").update(i).update("\0").update(c.documentType).update("\0").update(String(c.contextGeneration)).update("\0").update(c.firstMessageId??"").update("\0").update(c.lastMessageId??"").update("\0").update(String(c.chunkIndex)).update("\0").update(c.contentHash).digest("hex")),tokenEstimate:(0,r.estimateTokens)(a),documentVersion:i}})}e.s(["AI_SEARCH_DOCUMENT_VERSION",0,i,"buildAiSearchDocumentDrafts",0,function(e){let t=function(e){let t=[{number:1,messages:[],privateAnalysis:!1}];for(let a of e){if((0,s.isContextResetParts)(a.parts)){t.push({number:t.at(-1).number+1,messages:[],privateAnalysis:!1});continue}let e=t.at(-1);e.messages.push(a),(0,n.hasPrivateAnalysisParts)(a.parts)&&(e.privateAnalysis=!0)}return t}(e.messages),r=[];for(let e of t){if(e.privateAnalysis)continue;let t=e.messages.filter(A).map(e=>({message:e,text:_((0,a.replayTextFromParts)(e.parts))}));for(let s of t){let t="user"===s.message.role?"user_message":"assistant_message";r.push(...m({documentType:t,contextGeneration:e.number,firstMessageId:s.message.id,lastMessageId:s.message.id,content:s.text}))}for(let s=0;s<t.length-1;s+=1){let a=t[s],n=t[s+1];"user"===a.message.role&&"assistant"===n.message.role&&(p(a.text)||p(n.text)||r.push(...m({documentType:"turn_pair",contextGeneration:e.number,firstMessageId:a.message.id,lastMessageId:n.message.id,content:`User:
${a.text}

Assistant:
${n.text}`})))}}let i=t.at(-1);if(e.summary&&i&&!i.privateAnalysis){let t=i.messages.filter(A),s=t.at(0)?.id??null,a=(e.summaryThroughMessageId&&t.some(t=>t.id===e.summaryThroughMessageId)?e.summaryThroughMessageId:t.at(-1)?.id)??null;r.push(...m({documentType:"conversation_summary",contextGeneration:i.number,firstMessageId:s,lastMessageId:a,content:e.summary}))}return r},"safeSearchMetadataText",0,function(e){let t=e?.trim()??"";return!t||p(t)?null:t},"searchContentRejectionReason",0,p])},890546,e=>e.a(async(t,s)=>{try{var a=e.i(875225);e.i(332577);var n=e.i(906342),r=e.i(419458),i=t([r]);async function o(e){return(0,r.withTenant)(e,async()=>{let[t]=await r.tenantDb.select({enabled:n.aiChatSearchSetting.enabled}).from(n.aiChatSearchSetting).where((0,a.eq)(n.aiChatSearchSetting.accountId,e)).limit(1);return t?.enabled??!0})}[r]=i.then?(await i)():i,e.s(["readAiChatSearchEnabled",0,o]),s()}catch(e){s(e)}},!1)];
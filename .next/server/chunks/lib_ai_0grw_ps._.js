module.exports=[178347,e=>{"use strict";function t(e){return Array.isArray(e)?e.map(e=>{if(!e||"object"!=typeof e)return"";if(("maakrop-inline-ui"===e.type||"maakrop-intelligent-ui"===e.type)&&e.data&&"object"==typeof e.data){let t=e.data.spec;return"string"==typeof t?.summary?t.summary.slice(0,4e3):""}return"text"===e.type&&"string"==typeof e.text?e.text:"maakrop-change-result"===e.type?function(e){if(!e||"object"!=typeof e)return"";let t=t=>"number"==typeof e[t]?e[t]:0,a=!0===e.verified?"ตรวจซ้ำแล้วตรง":!1===e.verified?"ตรวจซ้ำแล้วไม่ตรง":"ยังตรวจซ้ำไม่ได้";return`[ครูอนุมัติและระบบบันทึกให้แล้ว] เพิ่ม ${t("created")} \xb7 แก้ไข ${t("updated")} \xb7 ใช้ของเดิม ${t("reused")} \xb7 ข้าม ${t("skipped")} \xb7 ไม่สำเร็จ ${t("failed")} \xb7 ${a}`}(e.data):""}).filter(Boolean).join("\n").trim():""}e.s(["replayTextFromParts",0,function(e){let a=[],s=t(e);if(s&&a.push(s),!Array.isArray(e))return a.join("\n").trim();for(let t of e){if(!t||"object"!=typeof t||"maakrop-attachments"!==t.type&&"maakrop-generated-files"!==t.type||!t.data||"object"!=typeof t.data)continue;let e=t.data.files;if(!Array.isArray(e))continue;let s="maakrop-generated-files"===t.type?"Generated file":"Attached file";for(let t of e){if(!t||"object"!=typeof t)continue;let e=t.filename;"string"==typeof e&&e.trim()&&a.push(`[${s}: ${e.trim()}]`)}}return a.join("\n").trim()},"textFromParts",0,t])},496307,e=>e.a(async(t,a)=>{try{var s=e.i(518899),n=e.i(419458),r=e.i(178347),i=e.i(488004),o=e.i(45464),c=e.i(890546),u=t([n,c]);function d(e){throw Object.assign(Error(e),{code:e})}function l(e){return Buffer.from(JSON.stringify({v:1,...e}),"utf8").toString("base64url")}async function p(e){return(0,n.withTenant)(e.accountId,async()=>{let t=((await n.tenantDb.execute(s.sql`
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
    `)).rows??[])[0];return"number"==typeof t?.seq?t.seq:null})}async function _(e){return(0,n.withTenant)(e.accountId,async()=>{let t=((await n.tenantDb.execute(s.sql`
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
    `)).rows??[])[0];return t?.id?{id:t.id,title:t.title??null}:null})}async function m(e){let t=(0,o.normalizeRetrievalQuery)(e.query);t||d("missing_argument"),"current"===e.scope||await (0,c.readAiChatSearchEnabled)(e.accountId)||d("history_search_disabled");let a=Math.max(1,Math.min(6,e.limit??4)),r=await p(e),u="%"+t+"%",l=(0,o.retrievalLexicalTokens)(t).slice(0,6),_=l.length>0?s.sql.join(l.map(e=>{let t=`%${e}%`;return s.sql`CASE WHEN d.content ILIKE ${t} OR c.title ILIKE ${t} THEN 1 ELSE 0 END`}),s.sql` + `):s.sql`0`,m="user"===e.role?"user_message":"assistant"===e.role?"assistant_message":null,f=await (0,n.withTenant)(e.accountId,async()=>(await n.tenantDb.execute(s.sql`SET LOCAL lakebase_bm25.prefilter = on`),await n.tenantDb.execute(s.sql`SET LOCAL lakebase_bm25.default_limit TO 24`),(await n.tenantDb.execute(s.sql`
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
        AND (${m}::text IS NULL OR d.document_type = ${m})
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
        (${_}) DESC,
        "lexicalScore" ASC,
        "sourceAt" DESC
      LIMIT ${a}
    `)).rows??[]));return{query:t,scope:e.scope,hits:f.flatMap(e=>{let t;if(!e.conversationId||!e.firstMessageId||"string"!=typeof e.content)return[];let a=null;if(e.sourceAt instanceof Date)a=e.sourceAt.toISOString();else if("string"==typeof e.sourceAt){let t=new Date(e.sourceAt);Number.isFinite(t.getTime())&&(a=t.toISOString())}return[{conversationRef:e.conversationId,conversationTitle:(0,i.safeSearchMetadataText)(e.conversationTitle),anchorMessageId:e.firstMessageId,role:"assistant_message"===e.documentType?"assistant":"user",position:"number"==typeof e.sourceSeq?e.sourceSeq:null,timestamp:a,snippet:(t=e.content.replace(/\s+/g," ").trim()).length<=320?t:t.slice(0,317)+"…",matchKind:e.titleMatch?"title":e.exactMatch?"exact":"lexical",canReadAround:!0}]})}}async function f(e){return(0,n.withTenant)(e.accountId,async()=>{let t=((await n.tenantDb.execute(s.sql`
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
    `)).rows??[])[0];return{lowerExclusive:"number"==typeof t?.lowerExclusive?t.lowerExclusive:0,upperExclusive:"number"==typeof t?.upperExclusive?t.upperExclusive:null,privateAnalysis:t?.privateAnalysis===!0}})}function A(e){return e.flatMap(e=>{let t=((0,r.replayTextFromParts)(e.parts)||e.textPreview||"").trim();if(!t||(0,i.searchContentRejectionReason)(t))return[];let a=e.createdAt instanceof Date?e.createdAt:new Date(e.createdAt);return[{messageRef:e.id,role:e.role,position:e.seq,timestamp:Number.isFinite(a.getTime())?a.toISOString():"",content:t}]})}async function I(e){let t,a=await _({accountId:e.accountId,currentConversationId:e.currentConversationId,targetConversationId:e.conversationRef});a||d("not_found"),e.conversationRef===e.currentConversationId||await (0,c.readAiChatSearchEnabled)(e.accountId)||d("history_search_disabled");let r=e.conversationRef===e.currentConversationId?await p(e):null,o=e.cursor?function(e){try{let t=JSON.parse(Buffer.from(e,"base64url").toString("utf8"));if(1!==t.v||"string"!=typeof t.conversationId||"number"!=typeof t.seq||!Number.isInteger(t.seq)||"before"!==t.direction&&"after"!==t.direction)return null;return{conversationId:t.conversationId,seq:t.seq,direction:t.direction}}catch{return null}}(e.cursor):null;e.cursor&&(!o||o.conversationId!==e.conversationRef)&&d("invalid_cursor");let u=o?.seq??null;if(null===u&&e.anchorMessageId){let t=await (0,n.withTenant)(e.accountId,async()=>((await n.tenantDb.execute(s.sql`
        SELECT seq FROM ai_message
        WHERE id = ${e.anchorMessageId}::uuid
          AND account_id = ${e.accountId}::uuid
          AND conversation_id = ${e.conversationRef}::uuid
          AND is_active = true
        LIMIT 1
      `)).rows??[])[0]);u="number"==typeof t?.seq?t.seq:null}if(null===u&&Number.isInteger(e.startTurn)&&Number.isInteger(e.endTurn)){let t=Math.max(1,e.startTurn??1),o=Math.max(t,e.endTurn??t),c=Math.min(6,o-t+1),p=await (0,n.withTenant)(e.accountId,async()=>(await n.tenantDb.execute(s.sql`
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
      `)).rows??[]);p.length||d("not_found"),u=p[0].seq;let _=await f({accountId:e.accountId,conversationId:e.conversationRef,anchorSeq:u});_.privateAnalysis&&d("not_allowed");let m=A(p);m.length||d("not_allowed");let I=p[0].seq,E=p.at(-1).seq,N=I>_.lowerExclusive+1,v=(null===_.upperExclusive||E<_.upperExclusive-1)&&(null===r||E<r-1);return{conversationRef:e.conversationRef,conversationTitle:(0,i.safeSearchMetadataText)(a.title),messages:m,previousCursor:N?l({conversationId:e.conversationRef,seq:I,direction:"before"}):null,nextCursor:v?l({conversationId:e.conversationRef,seq:E,direction:"after"}):null,hasMoreBefore:N,hasMoreAfter:v}}null===u&&d("missing_argument"),null!==r&&u>=r&&d("not_found");let m=await f({accountId:e.accountId,conversationId:e.conversationRef,anchorSeq:u});if(m.privateAnalysis&&d("not_allowed"),o){let a=o.direction;t=await (0,n.withTenant)(e.accountId,async()=>{let t=(await n.tenantDb.execute(s.sql`
        SELECT id::text AS id, role, seq, parts, text_preview AS "textPreview", created_at AS "createdAt"
        FROM ai_message
        WHERE account_id = ${e.accountId}::uuid
          AND conversation_id = ${e.conversationRef}::uuid
          AND is_active = true
          AND status = 'complete'
          AND role IN ('user', 'assistant')
          AND seq > ${m.lowerExclusive}
          AND (${m.upperExclusive}::int IS NULL OR seq < ${m.upperExclusive})
          AND (${r}::int IS NULL OR seq < ${r})
          AND ((${a} = 'before' AND seq < ${o.seq}) OR (${a} = 'after' AND seq > ${o.seq}))
        ORDER BY
          CASE WHEN ${a} = 'before' THEN seq END DESC,
          CASE WHEN ${a} = 'after' THEN seq END ASC
        LIMIT ${6}
      `)).rows??[];return"before"===a?t.reverse():t})}else{let a=Math.max(0,Math.min(3,e.beforeTurns??2)),i=Math.max(0,Math.min(3,e.afterTurns??2));t=await (0,n.withTenant)(e.accountId,async()=>(await n.tenantDb.execute(s.sql`
        WITH around AS (
          (
            SELECT id, role, seq, parts, text_preview, created_at FROM ai_message
            WHERE account_id = ${e.accountId}::uuid
              AND conversation_id = ${e.conversationRef}::uuid
              AND is_active = true AND status = 'complete' AND role IN ('user', 'assistant')
              AND seq > ${m.lowerExclusive} AND seq < ${u}
            ORDER BY seq DESC LIMIT ${a}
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
              AND (${m.upperExclusive}::int IS NULL OR seq < ${m.upperExclusive})
              AND (${r}::int IS NULL OR seq < ${r})
            ORDER BY seq ASC LIMIT ${i}
          )
        )
        SELECT id::text AS id, role, seq, parts, text_preview AS "textPreview", created_at AS "createdAt"
        FROM around ORDER BY seq ASC LIMIT ${6}
      `)).rows??[])}t.length||d("not_found");let I=A(t);I.length||d("not_allowed");let E=t[0].seq,N=t.at(-1).seq,v=E>m.lowerExclusive+1,g=(null===m.upperExclusive||N<m.upperExclusive-1)&&(null===r||N<r-1);return{conversationRef:e.conversationRef,conversationTitle:a.title,messages:I,previousCursor:v?l({conversationId:e.conversationRef,seq:E,direction:"before"}):null,nextCursor:g?l({conversationId:e.conversationRef,seq:N,direction:"after"}):null,hasMoreBefore:v,hasMoreAfter:g}}[n,c]=u.then?(await u)():u,e.s(["readChatWindow",0,I,"searchChatHistory",0,m]),a()}catch(e){a(e)}},!1),488004,e=>{"use strict";var t=e.i(666680),a=e.i(658774),s=e.i(178347),n=e.i(282327),r=e.i(347697);let i="r4-v1",o=[/-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----/i,/\bsk-(?:proj-)?[A-Za-z0-9_-]{16,}\b/,/\bgithub_pat_[A-Za-z0-9_]{20,}\b/i,/\bgh[pousr]_[A-Za-z0-9]{20,}\b/,/\bxox[baprs]-[A-Za-z0-9-]{16,}\b/i,/\bAKIA[0-9A-Z]{16}\b/,/\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b/,/\b(?:password|passwd|api[_-]?key|client[_-]?secret|access[_-]?token|refresh[_-]?token)\s*[:=]\s*[^\s"'<>]{8,}/i,/\bauthorization\s*:\s*bearer\s+[^\s"'<>]{8,}/i,/https?:\/\/[^\s]+(?:X-Amz-Signature|X-Goog-Signature|[?&](?:token|signature|sig)=)[^\s&]*/i],c=/data:[^\s;,]{1,120}(?:;[^\s,]{0,120})?;base64,/i,u=/(?:[A-Za-z0-9+/]{256,}={0,2}|[A-Za-z0-9_-]{320,})/,d=/นักเรียน|เลขที่|รหัสนักเรียน|student|learner|attendance|คะแนน|score|grade|submission/i,l=/^\s*(?:\d{1,4}[.)\s,:|\t-]|[^\n]{1,80}[|\t,][^\n]{1,160})/;function p(e){return e.replace(/\r\n?/g,"\n").replace(/\u0000/g,"").trim()}function _(e){let t=p(e);return t?o.some(e=>e.test(t))?"secret":c.test(t)||u.test(t)?"binary_or_base64":!function(e){if(e.length<4e3||!d.test(e))return!1;let t=e.split("\n").filter(e=>e.trim().length>0);if(t.length<18)return!1;let a=t.filter(e=>l.test(e)).length;return a>=12||t.length>=40&&a>=8}(t)?null:"large_learner_dataset":"empty"}function m(e,t){let a=[],s=e.trim();for(;s&&(0,r.estimateTokens)(s)>t;){let e=function(e,t){let a=1,s=e.length,n=1;for(;a<=s;){let i=Math.floor((a+s)/2);(0,r.estimateTokens)(e.slice(0,i))<=t?(n=i,a=i+1):s=i-1}let i=e.slice(0,n),o=Math.max(i.lastIndexOf("\n"),i.lastIndexOf(" "));return o>=Math.floor(.6*n)?o:n}(s,t);a.push(s.slice(0,e).trim()),s=s.slice(e).trim()}return s&&a.push(s),a}function f(e){return"complete"===e.status&&("user"===e.role||"assistant"===e.role)}function A(e){if(_(e.content))return[];let a=function(e,t=1200){if(!Number.isFinite(t)||t<32)throw Error("ai_search_chunk_budget_invalid");let a=p(e);if(!a)return[];let s=a.split(/\n{2,}/).flatMap(e=>m(e,t)).filter(Boolean),n=[],i="";for(let e of s){let a=i?`${i}

${e}`:e;if((0,r.estimateTokens)(a)<=t){i=a;continue}i&&n.push(i),i=e}return i&&n.push(i),n.flatMap(e=>(0,r.estimateTokens)(e)<=t?[e]:m(e,t))}(e.content);return a.map((s,n)=>{var o,c;let u=(o=e.documentType,(0,t.createHash)("sha256").update(i).update("\0").update(o).update("\0").update(p(s)).digest("hex"));return{documentType:e.documentType,contextGeneration:e.contextGeneration,firstMessageId:e.firstMessageId,lastMessageId:e.lastMessageId,chunkIndex:n,chunkCount:a.length,content:s,contentHash:u,sourceKey:(c={documentType:e.documentType,contextGeneration:e.contextGeneration,firstMessageId:e.firstMessageId,lastMessageId:e.lastMessageId,chunkIndex:n,contentHash:u},(0,t.createHash)("sha256").update(i).update("\0").update(c.documentType).update("\0").update(String(c.contextGeneration)).update("\0").update(c.firstMessageId??"").update("\0").update(c.lastMessageId??"").update("\0").update(String(c.chunkIndex)).update("\0").update(c.contentHash).digest("hex")),tokenEstimate:(0,r.estimateTokens)(s),documentVersion:i}})}e.s(["AI_SEARCH_DOCUMENT_VERSION",0,i,"buildAiSearchDocumentDrafts",0,function(e){let t=function(e){let t=[{number:1,messages:[],privateAnalysis:!1}];for(let s of e){if((0,a.isContextResetParts)(s.parts)){t.push({number:t.at(-1).number+1,messages:[],privateAnalysis:!1});continue}let e=t.at(-1);e.messages.push(s),(0,n.hasPrivateAnalysisParts)(s.parts)&&(e.privateAnalysis=!0)}return t}(e.messages),r=[];for(let e of t){if(e.privateAnalysis)continue;let t=e.messages.filter(f).map(e=>({message:e,text:p((0,s.replayTextFromParts)(e.parts))}));for(let a of t){let t="user"===a.message.role?"user_message":"assistant_message";r.push(...A({documentType:t,contextGeneration:e.number,firstMessageId:a.message.id,lastMessageId:a.message.id,content:a.text}))}for(let a=0;a<t.length-1;a+=1){let s=t[a],n=t[a+1];"user"===s.message.role&&"assistant"===n.message.role&&(_(s.text)||_(n.text)||r.push(...A({documentType:"turn_pair",contextGeneration:e.number,firstMessageId:s.message.id,lastMessageId:n.message.id,content:`User:
${s.text}

Assistant:
${n.text}`})))}}let i=t.at(-1);if(e.summary&&i&&!i.privateAnalysis){let t=i.messages.filter(f),a=t.at(0)?.id??null,s=(e.summaryThroughMessageId&&t.some(t=>t.id===e.summaryThroughMessageId)?e.summaryThroughMessageId:t.at(-1)?.id)??null;r.push(...A({documentType:"conversation_summary",contextGeneration:i.number,firstMessageId:a,lastMessageId:s,content:e.summary}))}return r},"safeSearchMetadataText",0,function(e){let t=e?.trim()??"";return!t||_(t)?null:t},"searchContentRejectionReason",0,_])},890546,e=>e.a(async(t,a)=>{try{var s=e.i(875225);e.i(332577);var n=e.i(906342),r=e.i(419458),i=t([r]);async function o(e){return(0,r.withTenant)(e,async()=>{let[t]=await r.tenantDb.select({enabled:n.aiChatSearchSetting.enabled}).from(n.aiChatSearchSetting).where((0,s.eq)(n.aiChatSearchSetting.accountId,e)).limit(1);return t?.enabled??!0})}[r]=i.then?(await i)():i,e.s(["readAiChatSearchEnabled",0,o]),a()}catch(e){a(e)}},!1)];
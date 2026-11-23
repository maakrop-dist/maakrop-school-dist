module.exports=[220215,e=>{"use strict";function t(e){return e.slice(0,8)}e.s(["groupContiguousAttendancePeriods",0,function(e){let o=[...e].sort((e,t)=>e.internalPeriodNo-t.internalPeriodNo||e.id.localeCompare(t.id)),s=[];for(let e of o){let o=s.at(-1),r=o?.at(-1);o&&r&&(r.groupKey??null)===(e.groupKey??null)&&(r.roomId??null)===(e.roomId??null)&&(r.locationText??null)===(e.locationText??null)&&e.internalPeriodNo===r.internalPeriodNo+1&&t(r.endTime)===t(e.startTime)?o.push(e):s.push([e])}return s.map(e=>{let t=e[0],o=e[e.length-1];return{id:t.id,members:e,firstPeriodNo:t.periodNo,lastPeriodNo:o.periodNo,startTime:t.startTime,endTime:o.endTime}})}])},976520,e=>{"use strict";var t=e.i(220215);function o(e,t,o){return e??`missing:${t}:${o}`}function s(e,t){e.set(t,(e.get(t)??0)+1)}e.s(["groupAttendanceTermAuditRows",0,function(e,r){let d=new Map;for(let t of e){let e=function(e){let t=e.combinedGroupId?`combined:${e.combinedGroupId}`:`assignment:${e.teachingAssignmentId}`;return`${e.date}:${t}`}(t),o=d.get(e)??[];o.push(t),d.set(e,o)}let a=[];for(let[e,n]of d){let d=[...n].sort((e,t)=>e.internalPeriodNo-t.internalPeriodNo||e.classroomId.localeCompare(t.classroomId)||e.sourceSlotId.localeCompare(t.sourceSlotId)),i=new Map;for(let e of d)i.has(e.internalPeriodNo)||i.set(e.internalPeriodNo,e);let c=[...i.values()].map(t=>({id:t.sourceSlotId,internalPeriodNo:t.internalPeriodNo,periodNo:t.displayPeriodNo,startTime:o(t.startTime,t.sourceSlotId,"start"),endTime:o(t.endTime,t.sourceSlotId,"end"),groupKey:e,roomId:t.combinedGroupId?null:t.roomId,locationText:t.combinedGroupId?null:t.locationText,source:t}));for(let e of(0,t.groupContiguousAttendancePeriods)(c)){let t,o=new Set(e.members.map(e=>e.internalPeriodNo)),n=d.filter(e=>o.has(e.internalPeriodNo)),i=e.members[0].source,c=e.members.at(-1).source,l=[...new Set(n.map(e=>e.classroomId))].sort(),u=[...new Set(n.map(e=>e.classroomLabel))].sort(),m=new Map,I=new Map,p=new Set,h=0;for(let e of n){for(let t of(h+=e.recordCount,e.expectedStudentIds))s(m,t);for(let t of e.coveredStudentIds)s(I,t);for(let t of e.unmarkedStudentIds)p.add(t)}let b=m.size,N=[...m].filter(([e,t])=>(I.get(e)??0)===t).length,g=p.size,A=b>0&&N===b&&0===g,S=n.find(e=>e.sessionId)?.sessionId??null,f=n.length>0&&n.every(e=>e.sessionId&&("closed"===e.sessionStatus||"submitted"===e.sessionStatus)),_=n.length>0&&n.every(e=>e.sessionId&&"submitted"===e.sessionStatus),T=i.startTime?i.startTime.slice(0,5):null,y=c.endTime?c.endTime.slice(0,5):null;t=0===b?"not_applicable":i.date===r.date&&T&&T>r.hhmm&&!S?"upcoming_today":S?_?"submitted":0===h?"not_recorded":A?"complete":"incomplete":"not_recorded",a.push({date:i.date,sourceSlotId:e.id,combinedGroupId:i.combinedGroupId,teachingAssignmentId:i.teachingAssignmentId,subjectId:i.subjectId,subjectName:i.subjectName,classroomId:l[0]??i.classroomId,classroomIds:l,classroomLabel:u.join(" + "),classroomCount:l.length,internalPeriodNo:e.members[0].internalPeriodNo,internalPeriodEndNo:e.members.at(-1).internalPeriodNo,displayPeriodNo:e.firstPeriodNo,displayPeriodEndNo:e.lastPeriodNo,startTime:T,endTime:y,sessionId:S,state:t,operationalComplete:f||A,coverageComplete:A,expectedStudentCount:b,coveredStudentCount:N,unmarkedCount:g})}}return a.sort((e,t)=>e.date.localeCompare(t.date)||e.internalPeriodNo-t.internalPeriodNo||e.sourceSlotId.localeCompare(t.sourceSlotId))}])},215135,e=>e.a(async(t,o)=>{try{var s=e.i(875225),r=e.i(518899);e.i(332577);var d=e.i(960225),a=e.i(622035),n=e.i(419458),i=e.i(831917),c=e.i(199569),l=e.i(201617),u=e.i(976520),m=t([n,c]);[n,c]=m.then?(await m)():m;class h extends Error{code;constructor(e){super(e),this.code=e,this.name="AttendanceTermAuditError"}}function I(e){return Array.isArray(e)?e.filter(e=>"string"==typeof e):[]}async function p(e,t){return(0,n.withTenant)(e.accountId,async()=>{let o=(await (0,c.getTeacherContext)(e)).activeContext;if(!o)throw new h("missing_context");let[m]=await n.tenantDb.select({startDate:d.academicTerm.startDate,endDate:d.academicTerm.endDate}).from(d.academicTerm).where((0,s.eq)(d.academicTerm.id,o.academicTermId)).limit(1);if(!m?.startDate)throw new h("term_dates_required");let p=(0,i.schoolNow)(),b=t.dateFrom??m.startDate,N=m.endDate&&m.endDate<p.date?m.endDate:p.date,g=t.dateTo??N;if(b>g||b<m.startDate||m.endDate&&g>m.endDate||g>p.date)throw new h("invalid_range");let A=await n.tenantDb.select({id:a.teacherMembership.id}).from(a.teacherMembership).where((0,s.and)((0,s.eq)(a.teacherMembership.accountId,e.accountId),(0,s.eq)(a.teacherMembership.status,"active"),"school"===o.scopeKind?(0,s.eq)(a.teacherMembership.schoolId,o.schoolId):(0,s.and)((0,s.eq)(a.teacherMembership.workspaceId,o.workspaceId),(0,s.isNull)(a.teacherMembership.schoolId)))).limit(2);if(1!==A.length)throw new h("missing_context");let S=A[0].id,f="school"===o.scopeKind?r.sql`h.school_id = ${o.schoolId}::uuid`:r.sql`h.workspace_id = ${o.workspaceId}::uuid`,_="school"===o.scopeKind?r.sql`n.school_id = ${o.schoolId}::uuid`:r.sql`n.workspace_id = ${o.workspaceId}::uuid`,T="school"===o.scopeKind?r.sql`pd.school_id = ${o.schoolId}::uuid`:r.sql`pd.workspace_id = ${o.workspaceId}::uuid`,y=t.subjectId?r.sql`AND h.subject_id = ${t.subjectId}::uuid`:r.sql``,C=(await n.tenantDb.execute(r.sql`
      WITH expected AS (
        SELECT DISTINCT
          d.day::date AS "date",
          h.source_slot_id AS "sourceSlotId",
          h.combined_group_id AS "combinedGroupId",
          h.teaching_assignment_id AS "teachingAssignmentId",
          h.subject_id AS "subjectId",
          s.name AS "subjectName",
          h.classroom_id AS "classroomId",
          COALESCE(NULLIF(c.name, ''), c.education_level::text || ' ' || c.grade_number::text || '/' || c.room_number::text)
            AS "classroomLabel",
          h.room_id AS "roomId",
          h.location_text AS "locationText",
          h.period_no AS "internalPeriodNo",
          COALESCE(bp.display_no, pd.display_no, h.period_no) AS "displayPeriodNo",
          COALESCE(bp.start_time, pd.start_time) AS "startTime",
          COALESCE(bp.end_time, pd.end_time) AS "endTime"
        FROM generate_series(${b}::date, ${g}::date, interval '1 day') AS d(day)
        JOIN timetable_slot_history h
          ON h.academic_term_id = ${o.academicTermId}::uuid
         AND h.teacher_membership_id = ${S}::uuid
         AND h.day_of_week = EXTRACT(DOW FROM d.day)::integer
         AND h.valid_from <= d.day::date
         AND (h.valid_to IS NULL OR h.valid_to >= d.day::date)
         AND ${f}
        JOIN classroom c ON c.id = h.classroom_id
        JOIN subject s ON s.id = h.subject_id
        LEFT JOIN bell_period bp
          ON bp.bell_template_id = c.bell_template_id
         AND bp.period_no = h.period_no
        LEFT JOIN period_definition pd
          ON pd.period_no = h.period_no
         AND ${T}
        LEFT JOIN platform_holiday ph
          ON ph.date = d.day::date AND ph.active = true
        LEFT JOIN no_class_day n
          ON n.date = d.day::date
         AND ${_}
         AND (n.classroom_id IS NULL OR n.classroom_id = h.classroom_id)
        WHERE ph.id IS NULL
          AND n.id IS NULL
          AND COALESCE(bp.kind, pd.kind, 'class'::period_kind) = 'class'::period_kind
          ${y}
      )
      , applicable_roster AS (
        SELECT
          e."date", e."teachingAssignmentId", e."subjectId", e."classroomId", e."internalPeriodNo",
          en.student_id
        FROM expected e
        JOIN enrollment en
          ON en.classroom_id = e."classroomId"
         AND (en.start_date IS NULL OR en.start_date <= e."date")
         AND (en.end_date IS NULL OR en.end_date >= e."date")
        WHERE NOT EXISTS (
          SELECT 1 FROM study_suspension ss
          WHERE ss.student_id = en.student_id
            AND ss.start_date <= e."date"
            AND (ss.end_date IS NULL OR ss.end_date >= e."date")
        )
        GROUP BY
          e."date", e."teachingAssignmentId", e."subjectId", e."classroomId",
          e."internalPeriodNo", en.student_id
      ), sessions AS (
        SELECT
          e."date", e."teachingAssignmentId", e."subjectId", e."classroomId", e."internalPeriodNo",
          ses.id, ses.status
        FROM expected e
        LEFT JOIN attendance_session ses
          ON ses.teacher_membership_id = ${S}::uuid
         AND ses.classroom_id = e."classroomId"
         AND ses.subject_id = e."subjectId"
         AND ses.date = e."date"
         AND ses.period_no = e."internalPeriodNo"
         AND ses.session_kind = 'subject'
         AND (
           (e."combinedGroupId" IS NULL AND ses.combined_group_id IS NULL)
           OR ses.combined_group_id = e."combinedGroupId"
         )
      ), session_stats AS (
        SELECT
          ses.id,
          COUNT(DISTINCT ar.student_id) AS "recordCount",
          ARRAY_REMOVE(ARRAY_AGG(DISTINCT ar.student_id) FILTER (WHERE ar.status = 'unmarked'), NULL)
            AS "unmarkedStudentIds"
        FROM sessions ses
        LEFT JOIN attendance_record ar ON ar.session_id = ses.id
        GROUP BY ses.id
      ), coverage AS (
        SELECT
          r."date", r."teachingAssignmentId", r."subjectId", r."classroomId", r."internalPeriodNo",
          ARRAY_AGG(DISTINCT r.student_id) AS "expectedStudentIds",
          ARRAY_REMOVE(ARRAY_AGG(DISTINCT r.student_id) FILTER (WHERE ar.status <> 'unmarked'), NULL)
            AS "coveredStudentIds"
        FROM applicable_roster r
        LEFT JOIN sessions ses
          ON ses."date" = r."date"
         AND ses."teachingAssignmentId" = r."teachingAssignmentId"
         AND ses."subjectId" = r."subjectId"
         AND ses."classroomId" = r."classroomId"
         AND ses."internalPeriodNo" = r."internalPeriodNo"
        LEFT JOIN attendance_record ar ON ar.session_id = ses.id AND ar.student_id = r.student_id
        GROUP BY r."date", r."teachingAssignmentId", r."subjectId", r."classroomId", r."internalPeriodNo"
      )
      SELECT
        e.*,
        ses.id AS "sessionId",
        ses.status AS "sessionStatus",
        COALESCE(stats."recordCount", 0) AS "recordCount",
        COALESCE(cov."expectedStudentIds", ARRAY[]::uuid[]) AS "expectedStudentIds",
        COALESCE(cov."coveredStudentIds", ARRAY[]::uuid[]) AS "coveredStudentIds",
        COALESCE(stats."unmarkedStudentIds", ARRAY[]::uuid[]) AS "unmarkedStudentIds"
      FROM expected e
      LEFT JOIN sessions ses
        ON ses."date" = e."date"
       AND ses."teachingAssignmentId" = e."teachingAssignmentId"
       AND ses."subjectId" = e."subjectId"
       AND ses."classroomId" = e."classroomId"
       AND ses."internalPeriodNo" = e."internalPeriodNo"
      LEFT JOIN session_stats stats ON stats.id = ses.id
      LEFT JOIN coverage cov
        ON cov."date" = e."date"
       AND cov."teachingAssignmentId" = e."teachingAssignmentId"
       AND cov."subjectId" = e."subjectId"
       AND cov."classroomId" = e."classroomId"
       AND cov."internalPeriodNo" = e."internalPeriodNo"
      ORDER BY e."date" ASC, e."internalPeriodNo" ASC, e."subjectName" ASC, e."classroomId" ASC, e."sourceSlotId" ASC
    `)).rows.map(e=>{var t;let o;return{date:String(e.date),sourceSlotId:e.sourceSlotId,combinedGroupId:e.combinedGroupId,teachingAssignmentId:e.teachingAssignmentId,subjectId:e.subjectId,subjectName:e.subjectName,classroomId:e.classroomId,classroomLabel:e.classroomLabel,roomId:e.roomId,locationText:e.locationText,internalPeriodNo:Number(e.internalPeriodNo),displayPeriodNo:Number(e.displayPeriodNo),startTime:e.startTime?String(e.startTime).slice(0,5):null,endTime:e.endTime?String(e.endTime).slice(0,5):null,sessionId:e.sessionId,sessionStatus:e.sessionStatus,recordCount:(t=e.recordCount,o=Number(t),Number.isFinite(o)?Math.max(0,Math.trunc(o)):0),expectedStudentIds:I(e.expectedStudentIds),coveredStudentIds:I(e.coveredStudentIds),unmarkedStudentIds:I(e.unmarkedStudentIds)}}),E=(0,u.groupAttendanceTermAuditRows)(C,{date:p.date,hhmm:p.hhmm}),v=(t.classroomId?E.filter(e=>e.classroomIds.includes(t.classroomId)):E).map(({classroomIds:e,...t})=>({...t,manageUrl:t.combinedGroupId?`/terms/${o.academicTermId}/attendance/combined/${t.combinedGroupId}?date=${t.date}`:t.sessionId?`/terms/${o.academicTermId}/attendance/${t.sessionId}`:`/terms/${o.academicTermId}/attendance?${new URLSearchParams({date:t.date,subjectId:t.subjectId,classroomId:t.classroomId,sourceSlotId:t.sourceSlotId,displayPeriodNo:String(t.displayPeriodNo)}).toString()}`})),P=Object.fromEntries(["not_recorded","incomplete","complete","submitted","not_applicable","upcoming_today"].map(e=>[e,v.filter(t=>t.state===e).length])),O=v.filter(e=>!e.coverageComplete&&"not_applicable"!==e.state&&"upcoming_today"!==e.state),D=e=>[e.date,String(e.internalPeriodNo).padStart(4,"0"),e.combinedGroupId??e.teachingAssignmentId,e.classroomId].join(":"),L=[...t.includeComplete?v:O].sort((e,t)=>D(e).localeCompare(D(t))||e.sourceSlotId.localeCompare(t.sourceSlotId)),w=Math.min(Math.max(t.limit??100,1),200),R=[o.scopeKind,o.schoolId??o.workspaceId,o.academicTermId].join(":"),k={dateFrom:b,dateTo:g,classroomId:t.classroomId??null,subjectId:t.subjectId??null,includeComplete:t.includeComplete??!1},j=JSON.stringify(k),K=t.cursor?(0,l.decodeResourcePageCursor)(t.cursor,{resource:"ai_attendance_term_status",scopeKey:R,filterKey:j}):null;if(t.cursor&&!K)throw new h("invalid_cursor");let x=K?L.filter(e=>{let t=D(e);return t>K.sortKey||t===K.sortKey&&e.sourceSlotId>K.id}):L,M=x.slice(0,w),$=x.length>M.length,q=M.at(-1);return{scopeLabel:o.scopeLabel,termLabel:o.termLabel,dateFrom:b,dateTo:g,asOf:p.date,summary:{expectedLessonCount:v.length,gapCount:O.length,...P},totalMatching:L.length,returned:M.length,truncated:$,nextCursor:$&&q?(0,l.encodeResourcePageCursor)({resource:"ai_attendance_term_status",scopeKey:R,filterKey:j,sortKey:D(q),id:q.sourceSlotId}):null,appliedFilters:k,items:M,note:"Subject lessons only. Items are teacher-facing logical blocks: touching periods and combined classrooms are collapsed before counting gaps. Missing records and unmarked records are unknown, never absent. Upcoming lessons today are excluded from gaps. Querying this audit never creates an attendance session."}})}e.s(["getAttendanceTermAudit",0,p]),o()}catch(e){o(e)}},!1),199569,e=>e.a(async(t,o)=>{try{var s=e.i(875225),r=e.i(349129),d=e.i(419458);e.i(332577);var a=e.i(960225),n=e.i(244530),i=e.i(622035),c=t([d]);async function l(e){var t;let o,[c,l,u]=await Promise.all([d.tenantDb.select({id:i.workspace.id,label:i.workspace.schoolName}).from(i.workspace).where((0,s.eq)(i.workspace.ownerAccountId,e.accountId)).limit(1),d.tenantDb.select({schoolId:i.school.id,label:i.school.name}).from(i.teacherMembership).innerJoin(i.school,(0,s.eq)(i.teacherMembership.schoolId,i.school.id)).where((0,s.and)((0,s.eq)(i.teacherMembership.accountId,e.accountId),(0,s.eq)(i.teacherMembership.status,"active"))),d.tenantDb.select({scopeKind:n.integrationPreference.activeScopeKind,workspaceId:n.integrationPreference.activeWorkspaceId,schoolId:n.integrationPreference.activeSchoolId,locale:n.integrationPreference.locale}).from(n.integrationPreference).where((0,s.and)((0,s.eq)(n.integrationPreference.accountId,e.accountId),(0,s.eq)(n.integrationPreference.connectionId,e.connectionId))).limit(1)]),m=c[0],[I,p]=await Promise.all([m?d.tenantDb.select({id:a.academicTerm.id,label:a.academicTerm.label,isActive:a.academicTerm.isActive}).from(a.academicTerm).where((0,s.eq)(a.academicTerm.workspaceId,m.id)).orderBy((0,r.desc)(a.academicTerm.isActive),(0,r.desc)(a.academicTerm.year),(0,r.desc)(a.academicTerm.semester)):Promise.resolve([]),Promise.all(l.map(async e=>({schoolId:e.schoolId,terms:await d.tenantDb.select({id:a.academicTerm.id,label:a.academicTerm.label,isActive:a.academicTerm.isActive}).from(a.academicTerm).where((0,s.eq)(a.academicTerm.schoolId,e.schoolId)).orderBy((0,r.desc)(a.academicTerm.isActive),(0,r.desc)(a.academicTerm.year),(0,r.desc)(a.academicTerm.semester))})))]),h=[];for(let e of(m&&h.push({scopeKind:"personal",workspaceId:m.id,schoolId:null,label:m.label?.trim()||"พื้นที่ส่วนตัว",terms:I}),l))h.push({scopeKind:"school",workspaceId:null,schoolId:e.schoolId,label:e.label,terms:p.find(t=>t.schoolId===e.schoolId)?.terms??[]});let b=u[0],N=(b?h.find(e=>e.scopeKind===b.scopeKind&&e.workspaceId===b.workspaceId&&e.schoolId===b.schoolId):void 0)??(1===h.length?h[0]:void 0),g=N?.terms.filter(e=>e.isActive)??[],A=N&&1===g.length?(t=g[0].id,(o=N.terms.find(e=>e.id===t))?"personal"===N.scopeKind?{scopeKind:"personal",workspaceId:N.workspaceId,schoolId:null,academicTermId:o.id,scopeLabel:N.label,termLabel:o.label}:{scopeKind:"school",workspaceId:null,schoolId:N.schoolId,academicTermId:o.id,scopeLabel:N.label,termLabel:o.label}:null):null;return{connected:!0,displayName:e.displayName,locale:b?.locale==="en"?"en":"th",activeContext:A,availableScopes:h}}[d]=c.then?(await c)():c,e.s(["getTeacherContext",0,l]),o()}catch(e){o(e)}},!1),201617,e=>{"use strict";var t=e.i(666680);function o(){let e=process.env.MCP_CURSOR_SECRET||process.env.BETTER_AUTH_SECRET;if(!e)throw Error("MCP_CURSOR_SECRET or BETTER_AUTH_SECRET is required for pagination");return e}function s(){return(0,t.createHash)("sha256").update(`maakrop:mcp:pagination:${o()}`).digest()}function r(e){return(0,t.createHmac)("sha256",o()).update(`binding:${e}`).digest("base64url")}function d(e){return"string"==typeof e&&/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(e)}function a(e){let t=Buffer.from(e,"base64url");return t.toString("base64url")===e?t:null}e.s(["decodeResourcePageCursor",0,function(e,o){try{let[n,i,c,l,u]=e.split(".");if("v1"!==n||!i||!c||!l||u)return null;let m=a(i),I=a(c),p=a(l);if(!m||!I||!p||12!==m.length||16!==p.length)return null;let h=(0,t.createDecipheriv)("aes-256-gcm",s(),m);h.setAAD(Buffer.from("maakrop:mcp:resource-page:v1")),h.setAuthTag(p);let b=Buffer.concat([h.update(I),h.final()]).toString("utf8"),N=JSON.parse(b);if(1!==N.v||N.scope!==r(o.scopeKey)||N.filter!==r(o.filterKey)||N.resource!==o.resource||"string"!=typeof N.sortKey||N.sortKey.length>500||!d(N.id))return null;return{sortKey:N.sortKey,id:N.id}}catch{return null}},"decodeStudentPageCursor",0,function(e,o){try{let[n,i,c,l,u]=e.split(".");if("v1"!==n||!i||!c||!l||u)return null;let m=a(i),I=a(c),p=a(l);if(!m||!I||!p||12!==m.length||16!==p.length)return null;let h=(0,t.createDecipheriv)("aes-256-gcm",s(),m);h.setAAD(Buffer.from("maakrop:mcp:student-page:v1")),h.setAuthTag(p);let b=Buffer.concat([h.update(I),h.final()]).toString("utf8"),N=JSON.parse(b);if(1!==N.v||N.scope!==r(o.scopeKey)||N.filter!==r(o.filterKey)||!d(N.classroomId)||"number"!=typeof N.numberKey||!Number.isSafeInteger(N.numberKey)||!d(N.enrollmentId))return null;return{classroomId:N.classroomId,numberKey:N.numberKey,enrollmentId:N.enrollmentId}}catch{return null}},"encodeResourcePageCursor",0,function(e){let o={v:1,scope:r(e.scopeKey),filter:r(e.filterKey),resource:e.resource,sortKey:e.sortKey,id:e.id},d=(0,t.randomBytes)(12),a=(0,t.createCipheriv)("aes-256-gcm",s(),d);a.setAAD(Buffer.from("maakrop:mcp:resource-page:v1"));let n=Buffer.concat([a.update(JSON.stringify(o),"utf8"),a.final()]);return["v1",d.toString("base64url"),n.toString("base64url"),a.getAuthTag().toString("base64url")].join(".")},"encodeStudentPageCursor",0,function(e){let o={v:1,scope:r(e.scopeKey),filter:r(e.filterKey),classroomId:e.classroomId,numberKey:e.numberKey,enrollmentId:e.enrollmentId},d=(0,t.randomBytes)(12),a=(0,t.createCipheriv)("aes-256-gcm",s(),d);a.setAAD(Buffer.from("maakrop:mcp:student-page:v1"));let n=Buffer.concat([a.update(JSON.stringify(o),"utf8"),a.final()]);return["v1",d.toString("base64url"),n.toString("base64url"),a.getAuthTag().toString("base64url")].join(".")}])}];
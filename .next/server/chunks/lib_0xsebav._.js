module.exports=[826445,e=>{"use strict";var t=e.i(469719);let a=t.z.union([t.z.literal(2),t.z.literal(3),t.z.literal(4)]).catch(3),i=e=>t.z.string().trim().max(e).catch(""),r=t.z.string().max(6e3).catch("");t.z.object({subtitle:i(300).default(""),layout:t.z.enum(["banner","plain"]).catch("banner").default("banner")}),t.z.object({text:r.default(""),html:r.default(""),layout:t.z.enum(["text","text_photo"]).catch("text").default("text")}),t.z.object({cols:a.default(3),showNote:t.z.boolean().catch(!0).default(!0),showTags:t.z.boolean().catch(!0).default(!0),layout:t.z.enum(["grid","feature","list"]).catch("grid").default("grid")}),t.z.object({cols:a.default(3),ratio:t.z.enum(["natural","4:3","1:1","16:9"]).catch("natural").default("natural")}),t.z.object({auto:t.z.boolean().catch(!0).default(!0),items:t.z.array(t.z.object({label:i(60).default(""),value:i(30).default("")})).max(6).catch([]).default([])}),t.z.object({limit:t.z.number().int().min(1).max(20).catch(6).default(6),order:t.z.enum(["newest","oldest"]).catch("newest").default("newest")}),t.z.object({text:r.default(""),html:r.default("")}),t.z.object({caption:i(300).default("")}),t.z.object({cols:a.default(3)}),t.z.object({email:i(160).default(""),line:i(160).default(""),school:i(160).default("")}),t.z.object({style:t.z.enum(["line","space"]).catch("line").default("line")}),e.s([])},947704,e=>e.a(async(t,a)=>{try{e.i(666680);var i=e.i(875225),r=e.i(349129),s=e.i(518899),n=e.i(80232);e.i(332577);var o=e.i(634294),c=e.i(265542),l=e.i(419458);e.i(982318),e.i(826445);var u=e.i(969296),d=e.i(230335),h=e.i(185313),f=t([n,l,u]);[n,l,u]=f.then?(await f)():f;let y=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i,g=/^[a-z0-9]{20}$/;async function _(){return n.serviceDb.select({slug:c.teacherPortfolioSite.slug,updatedAt:c.teacherPortfolioSite.updatedAt}).from(c.teacherPortfolioSite).where((0,i.eq)(c.teacherPortfolioSite.visibility,"public")).orderBy((0,r.desc)(c.teacherPortfolioSite.updatedAt)).limit(2e3)}async function w(e,t){if(!g.test(e)||!y.test(t))return!1;let a=(await n.serviceDb.execute(s.sql`
    with site as (
      select id, cover_asset_id
      from teacher_portfolio_site
      where slug = ${e} and visibility <> 'private'
      limit 1
    )
    select exists (
      -- 1 + 2 · ผลงานที่ครูเลือกเอง: สื่อที่ติ๊กไว้ และภาพปกของผลงาน
      select 1
      from site
      join teacher_portfolio_entry e on e.site_id = site.id
      join teacher_work w on w.id = e.work_id and w.trashed_at is null
      where w.cover_asset_id = ${t}::uuid
         or exists (
              select 1
              from teacher_portfolio_entry_resource er
              join teacher_work_resource r on r.id = er.work_resource_id
              where er.entry_id = e.id and r.asset_id = ${t}::uuid
            )
      union all
      -- 3 · รูป/วิดีโอที่อยู่ในบล็อกโดยตรง
      select 1
      from site
      join teacher_portfolio_block_asset ba on ba.site_id = site.id
      where ba.asset_id = ${t}::uuid
      union all
      -- 4 · ผลงานที่ดึงสดจากชุดผลงานที่บล็อกผูกไว้
      select 1
      from site
      join teacher_portfolio_section s on s.site_id = site.id and s.collection_id is not null
      join teacher_work_collection_item ci on ci.collection_id = s.collection_id
      join teacher_work w on w.id = ci.work_id and w.trashed_at is null
      where w.cover_asset_id = ${t}::uuid
         or exists (
              select 1 from teacher_work_resource r
              where r.work_id = w.id and r.asset_id = ${t}::uuid
            )
      union all
      -- 5 · ภาพปกของไซต์เอง
      select 1 from site where site.cover_asset_id = ${t}::uuid
    ) as visible
  `)).rows;return a[0]?.visible===!0}async function b(e,t,a,r){if(!await w(e,t))return null;let[s]=await n.serviceDb.select({storageKey:o.teacherAssetVariant.storageKey,contentType:o.teacherAssetVariant.contentType,sizeBytes:o.teacherAssetVariant.sizeBytes}).from(o.teacherAsset).innerJoin(o.teacherAssetVariant,(0,i.eq)(o.teacherAssetVariant.assetId,o.teacherAsset.id)).where((0,i.and)((0,i.eq)(o.teacherAsset.id,t),(0,i.eq)(o.teacherAsset.status,"ready"),(0,i.eq)(o.teacherAssetVariant.kind,a),(0,i.eq)(o.teacherAssetVariant.status,"ready"),(0,i.eq)(o.teacherAssetVariant.pipelineVersion,h.TEACHER_ASSET_PIPELINE_VERSION))).limit(1);if(!s)return null;let c="video_web_preview"===a&&/^bytes=\d*-\d*$/.test(r?.headers.get("range")??"")?r?.headers.get("range")??void 0:void 0,l=await (0,d.getPrivateObjectStream)(s.storageKey,c);return l?new Response(l.stream,{status:l.contentRange?206:200,headers:{"Content-Type":l.contentType??s.contentType,...l.contentLength??s.sizeBytes?{"Content-Length":String(l.contentLength??s.sizeBytes)}:{},...l.contentRange?{"Content-Range":l.contentRange}:{},..."video_web_preview"===a?{"Accept-Ranges":"bytes"}:{},"Cache-Control":"public, max-age=300","X-Content-Type-Options":"nosniff"}}):null}async function m(e,t){if(!await w(e,t))return null;let[a]=await n.serviceDb.select({storageKey:o.teacherAsset.storageKey}).from(o.teacherAsset).where((0,i.and)((0,i.eq)(o.teacherAsset.id,t),(0,i.eq)(o.teacherAsset.kind,"html"),(0,i.eq)(o.teacherAsset.status,"ready"),(0,i.eq)(o.teacherAsset.contentType,"text/html"))).limit(1);if(!a)return null;let r=await (0,d.getPrivateObjectStream)(a.storageKey);return r?new Response(r.stream,{headers:{"Content-Type":"text/html; charset=utf-8",...null==r.contentLength?{}:{"Content-Length":String(r.contentLength)},"Cache-Control":"public, max-age=300","Referrer-Policy":"no-referrer","X-Content-Type-Options":"nosniff"}}):null}e.s(["deliverPublicPortfolioHtml",0,m,"deliverPublicPortfolioVariant",0,b,"listPublicTeacherPortfoliosForSitemap",0,_]),a()}catch(e){a(e)}},!1)];
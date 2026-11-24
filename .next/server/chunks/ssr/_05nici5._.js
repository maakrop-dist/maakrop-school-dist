module.exports=[618108,a=>a.a(async(b,c)=>{try{var d=a.i(137936),e=a.i(118558),f=a.i(548635),g=a.i(530385),h=a.i(131778);a.i(672769);var i=a.i(235960),j=a.i(305155),k=a.i(894478),l=a.i(727302),m=a.i(14978),n=a.i(901893),o=a.i(713095),p=b([h,j,k,n]);async function q(){if(!(await (0,j.requirePlatformAdmin)()).ok)return[];let a=await h.serviceDb.select().from(i.emailTemplate).orderBy((0,g.desc)(i.emailTemplate.createdAt)),b=m.SYSTEM_EMAIL_PRESETS.map(a=>({id:`system_${a.key}`,name:a.name,description:a.description,category:a.category,subject:a.subject,previewText:a.previewText,bodyHtml:a.bodyHtml,isSystem:!0,createdAt:new Date("2026-01-01"),updatedAt:new Date("2026-01-01")})),c=a.map(a=>({id:a.id,name:a.name,description:a.description,category:a.category,subject:a.subject,previewText:a.previewText,bodyHtml:a.bodyHtml,isSystem:a.isSystem,createdAt:a.createdAt,updatedAt:a.updatedAt}));return[...b,...c]}async function r(a){if(!(await (0,j.requirePlatformAdmin)()).ok)return null;if(a.startsWith("system_")){let b=a.replace("system_",""),c=m.SYSTEM_EMAIL_PRESETS.find(a=>a.key===b);return c?{id:a,name:c.name,description:c.description,category:c.category,subject:c.subject,previewText:c.previewText,bodyHtml:c.bodyHtml,isSystem:!0,createdAt:new Date("2026-01-01"),updatedAt:new Date("2026-01-01")}:null}let[b]=await h.serviceDb.select().from(i.emailTemplate).where((0,f.eq)(i.emailTemplate.id,a)).limit(1);return b?{id:b.id,name:b.name,description:b.description,category:b.category,subject:b.subject,previewText:b.previewText,bodyHtml:b.bodyHtml,isSystem:b.isSystem,createdAt:b.createdAt,updatedAt:b.updatedAt}:null}async function s(a){let b=await (0,j.requirePlatformAdmin)();if(!b.ok)return{ok:!1,error:"forbidden"};let c=b.ctx.account;if(!a.name.trim())return{ok:!1,error:"name_required"};let d=(0,l.sanitizeEmailHtml)(a.bodyHtml),[f]=await h.serviceDb.insert(i.emailTemplate).values({name:a.name.trim(),description:a.description?.trim()||null,category:a.category||"newsletter",subject:a.subject?.trim()||"",previewText:a.previewText?.trim()||null,bodyHtml:d,designJson:a.designJson,isSystem:!1,createdByAccountId:c.id,updatedByAccountId:c.id}).returning({id:i.emailTemplate.id});return await (0,n.linkEmailAssetsToOwner)({bodyHtml:d,templateId:f.id}),await (0,k.logAdminAction)({actorAccountId:c.id,action:"email_template_create",targetType:"email_template",targetId:f.id,metadata:{templateId:f.id,name:a.name}}),(0,e.revalidatePath)("/admin/communications/templates"),{ok:!0,id:f.id}}async function t(a,b){let c=await (0,j.requirePlatformAdmin)();if(!c.ok)return{ok:!1,error:"forbidden"};let d=c.ctx.account;if(a.startsWith("system_"))return{ok:!1,error:"cannot_edit_system_template"};let g=(0,l.sanitizeEmailHtml)(b.bodyHtml);return await h.serviceDb.update(i.emailTemplate).set({name:b.name.trim(),description:b.description?.trim()||null,category:b.category||"newsletter",subject:b.subject?.trim()||"",previewText:b.previewText?.trim()||null,bodyHtml:g,designJson:b.designJson,updatedByAccountId:d.id,updatedAt:new Date}).where((0,f.eq)(i.emailTemplate.id,a)),await (0,n.linkEmailAssetsToOwner)({bodyHtml:g,templateId:a}),await (0,k.logAdminAction)({actorAccountId:d.id,action:"email_template_update",targetType:"email_template",targetId:a,metadata:{templateId:a}}),(0,e.revalidatePath)("/admin/communications/templates"),{ok:!0}}async function u(a){let b=await (0,j.requirePlatformAdmin)();if(!b.ok)return{ok:!1,error:"forbidden"};let c=b.ctx.account;return a.startsWith("system_")?{ok:!1,error:"cannot_delete_system_template"}:(await h.serviceDb.delete(i.emailTemplate).where((0,f.eq)(i.emailTemplate.id,a)),await (0,k.logAdminAction)({actorAccountId:c.id,action:"email_template_delete",targetType:"email_template",targetId:a,metadata:{templateId:a}}),(0,e.revalidatePath)("/admin/communications/templates"),{ok:!0})}async function v(a){let b=await r(a);return b?await s({name:`${b.name} (สำเนา)`,description:b.description||void 0,category:b.category,subject:b.subject,previewText:b.previewText||void 0,bodyHtml:b.bodyHtml}):{ok:!1,error:"template_not_found"}}[h,j,k,n]=p.then?(await p)():p,(0,o.ensureServerEntryExports)([q,r,s,t,u,v]),(0,d.registerServerReference)(q,"0012b6bf207de7ce63e2955776bb85e71e6dbc6c92",null),(0,d.registerServerReference)(r,"40b0b6134bce3ccc1b69dbce0a6043d33c2e2e5eec",null),(0,d.registerServerReference)(s,"40a3d6a611e83100d1b4a06f38ee7bf10f46639aae",null),(0,d.registerServerReference)(t,"601b7f1f4dde226f8ae51271825a3fd00847caba74",null),(0,d.registerServerReference)(u,"408c95220f377334e3d865cfc9b334cedf6292b0c4",null),(0,d.registerServerReference)(v,"404f02c1040cfc26d17b5062656a770b30991da251",null),a.s(["createTemplateAction",0,s,"deleteTemplateAction",0,u,"duplicateTemplateAction",0,v,"getTemplateAction",0,r,"listTemplatesAction",0,q,"updateTemplateAction",0,t]),c()}catch(a){c(a)}},!1),14978,a=>{"use strict";var b=a.i(398554);let c="-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,'Helvetica Neue',Arial,'Noto Sans Thai','Sarabun',sans-serif",d=[{key:"official_announcement",name:"ประกาศทางการ (Official Announcement)",description:"รูปแบบเรียบหรู ทางการ สำหรับการสื่อสาร ประกาศนโยบาย หรือข้อความสำคัญจากแพลตฟอร์ม",category:"announcement",subject:"ประกาศสำคัญจาก {{app_url}}: หัวข้อประกาศถึง {{name}}",previewText:"ข้อความสำคัญถึงผู้ใช้งานระบบ ClassFlow",bodyHtml:`<!doctype html>
<html lang="th">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>ประกาศทางการ</title>
</head>
<body style="margin:0;padding:0;background:${b.emailBrand.bg};font-family:${c};-webkit-font-smoothing:antialiased;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${b.emailBrand.bg};">
  <tr><td align="center" style="padding:32px 12px;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;width:100%;">
      <tr><td style="padding:0 4px 20px;">
        <img src="${(0,b.appUrl)(b.EMAIL_LOGO.path)}" alt="${b.APP_NAME}" width="${b.EMAIL_LOGO.width}" height="${b.EMAIL_LOGO.height}" style="display:block;border:0;" />
      </td></tr>
      <tr><td style="background:${b.emailBrand.surface};border:1px solid ${b.emailBrand.border};border-radius:16px;padding:32px;">
        <h1 style="margin:0 0 16px;font-size:22px;line-height:1.4;font-weight:700;color:${b.emailBrand.text};">ประกาศจากทีมงาน ClassFlow</h1>
        <p style="margin:0 0 16px;font-size:15px;line-height:1.7;color:${b.emailBrand.text2};">เรียนคุณ {{name}},</p>
        <p style="margin:0 0 16px;font-size:15px;line-height:1.7;color:${b.emailBrand.text2};">ทางทีมงานขอแจ้งรายละเอียดสำคัญเกี่ยวกับการพัฒนาและให้บริการของระบบ ขอความกรุณาศึกษาข้อมูลและข้อปฏิบัติเพื่อความราบรื่นในการใช้งาน</p>
        <table role="presentation" cellpadding="0" cellspacing="0" style="margin:24px 0;">
          <tr><td align="center" style="border-radius:10px;background:${b.emailBrand.primary};">
            <a href="{{custom_link|https://classflow.in.th}}" target="_blank" rel="noopener noreferrer" style="display:inline-block;padding:12px 28px;font-family:${c};font-size:15px;font-weight:600;color:${b.emailBrand.onPrimary};text-decoration:none;border-radius:10px;">อ่านรายละเอียดเพิ่มเติม</a>
          </td></tr>
        </table>
        <p style="margin:0;font-size:14px;line-height:1.6;color:${b.emailBrand.text3};">ขอแสดงความนับถือ,<br>ทีมงาน ClassFlow</p>
      </td></tr>
      <tr><td style="padding:20px 4px;text-align:center;font-size:12px;line-height:1.6;color:${b.emailBrand.text3};">
        <p style="margin:0 0 4px;">คุณได้รับอีเมลนี้เนื่องจากคุณเป็นสมาชิกของ ${b.APP_NAME}</p>
        <p style="margin:0;"><a href="{{unsubscribe_url}}" style="color:${b.emailBrand.primary};text-decoration:underline;">ยกเลิกการรับข่าวสารทางอีเมล</a></p>
      </td></tr>
    </table>
  </td></tr>
</table>
</body>
</html>`},{key:"feature_showcase",name:"แนะนำฟีเจอร์ใหม่ (Feature Showcase)",description:"เน้นการ์ดภาพนำสายตา สรุปไฮไลต์ฟังก์ชันใหม่ พร้อมปุ่มทดลองใช้งานทันที",category:"feature",subject:"✨ แนะนำฟีเจอร์ใหม่ใน ClassFlow สำหรับคุณ {{name}}",previewText:"สัมผัสประสบการณ์ใหม่ที่ดีกว่าเดิมในการจัดการชั้นเรียน",bodyHtml:`<!doctype html>
<html lang="th">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>แนะนำฟีเจอร์ใหม่</title>
</head>
<body style="margin:0;padding:0;background:${b.emailBrand.bg};font-family:${c};-webkit-font-smoothing:antialiased;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${b.emailBrand.bg};">
  <tr><td align="center" style="padding:32px 12px;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;width:100%;">
      <tr><td style="padding:0 4px 20px;">
        <img src="${(0,b.appUrl)(b.EMAIL_LOGO.path)}" alt="${b.APP_NAME}" width="${b.EMAIL_LOGO.width}" height="${b.EMAIL_LOGO.height}" style="display:block;border:0;" />
      </td></tr>
      <tr><td style="background:${b.emailBrand.surface};border:1px solid ${b.emailBrand.border};border-radius:16px;padding:32px;">
        <span style="display:inline-block;padding:4px 10px;background:${b.emailBrand.gold};color:#000;border-radius:6px;font-size:12px;font-weight:700;margin-bottom:12px;">NEW RELEASE</span>
        <h1 style="margin:0 0 16px;font-size:24px;line-height:1.3;font-weight:700;color:${b.emailBrand.text};">ขอแนะนำฟีเจอร์ใหม่ล่าสุด</h1>
        <p style="margin:0 0 20px;font-size:15px;line-height:1.7;color:${b.emailBrand.text2};">สวัสดีคุณ {{name}}, เราได้อัปเดตระบบเพื่อให้คุณครูจัดการการเรียนการสอนและเอกสาร ปพ. ได้สะดวกรวดเร็วและมีประสิทธิภาพยิ่งขึ้น</p>
        <div style="background:${b.emailBrand.surface2};border-radius:12px;padding:20px;margin-bottom:24px;">
          <h2 style="margin:0 0 8px;font-size:16px;font-weight:600;color:${b.emailBrand.text};">🚀 ไฮไลต์ฟังก์ชันใหม่</h2>
          <ul style="margin:0;padding-left:20px;font-size:14px;line-height:1.8;color:${b.emailBrand.text2};">
            <li>ระบบตรวจการบ้านออนไลน์พร้อมเขียนโน้ตบน PDF</li>
            <li>การวิเคราะห์คะแนนและตัดเกรดอัตโนมัติ</li>
            <li>พิมพ์เอกสารทางราชการในคลิกเดียว</li>
          </ul>
        </div>
        <table role="presentation" cellpadding="0" cellspacing="0" style="margin:20px 0;">
          <tr><td align="center" style="border-radius:10px;background:${b.emailBrand.primary};">
            <a href="{{custom_link|https://classflow.in.th}}" target="_blank" rel="noopener noreferrer" style="display:inline-block;padding:12px 28px;font-family:${c};font-size:15px;font-weight:600;color:${b.emailBrand.onPrimary};text-decoration:none;border-radius:10px;">เข้าสู่ระบบเพื่อทดลองใช้</a>
          </td></tr>
        </table>
      </td></tr>
      <tr><td style="padding:20px 4px;text-align:center;font-size:12px;line-height:1.6;color:${b.emailBrand.text3};">
        <p style="margin:0 0 4px;">คุณได้รับอีเมลนี้เนื่องจากคุณเป็นสมาชิกของ ${b.APP_NAME}</p>
        <p style="margin:0;"><a href="{{unsubscribe_url}}" style="color:${b.emailBrand.primary};text-decoration:underline;">ยกเลิกการรับข่าวสารทางอีเมล</a></p>
      </td></tr>
    </table>
  </td></tr>
</table>
</body>
</html>`},{key:"monthly_newsletter",name:"จดหมายข่าวประจำเดือน (Monthly Newsletter)",description:"คอลัมน์สรุปข่าวสาร กิจกรรม บทความ และเรื่องน่ารู้ประจำเดือน",category:"newsletter",subject:"📰 ClassFlow Monthly Newsletter ประจำเดือน — ข้อมูลสำหรับคุณ {{name}}",previewText:"สรุปข่าวสารและเทคนิคการจัดการห้องเรียนประจำเดือนนี้",bodyHtml:`<!doctype html>
<html lang="th">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>จดหมายข่าวประจำเดือน</title>
</head>
<body style="margin:0;padding:0;background:${b.emailBrand.bg};font-family:${c};-webkit-font-smoothing:antialiased;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${b.emailBrand.bg};">
  <tr><td align="center" style="padding:32px 12px;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;width:100%;">
      <tr><td style="padding:0 4px 20px;">
        <img src="${(0,b.appUrl)(b.EMAIL_LOGO.path)}" alt="${b.APP_NAME}" width="${b.EMAIL_LOGO.width}" height="${b.EMAIL_LOGO.height}" style="display:block;border:0;" />
      </td></tr>
      <tr><td style="background:${b.emailBrand.surface};border:1px solid ${b.emailBrand.border};border-radius:16px;padding:32px;">
        <h1 style="margin:0 0 8px;font-size:22px;line-height:1.3;font-weight:700;color:${b.emailBrand.text};">จดหมายข่าว ClassFlow ประจำเดือน</h1>
        <p style="margin:0 0 24px;font-size:14px;color:${b.emailBrand.text3};">ส่งถึง: {{email}}</p>
        <p style="margin:0 0 20px;font-size:15px;line-height:1.7;color:${b.emailBrand.text2};">สวัสดีคุณ {{name}}, สรุปภาพรวมและสาระน่ารู้สำหรับการพัฒนาการศึกษาและการจัดการชั้นเรียนในเดือนนี้</p>
        <hr style="border:0;border-top:1px solid ${b.emailBrand.border};margin:24px 0;" />
        <h3 style="margin:0 0 8px;font-size:16px;color:${b.emailBrand.text};">📌 สาระเด่นประจำฉบับ</h3>
        <p style="margin:0 0 16px;font-size:14px;line-height:1.7;color:${b.emailBrand.text2};">เทคนิคการสร้างแผนการสอนที่สอดรับกับตัวชี้วัดกระทรวงศึกษาธิการ และการใช้ AI เข้ามาช่วยตรวจคำตอบอัตโนมัติ</p>
        <table role="presentation" cellpadding="0" cellspacing="0" style="margin:16px 0;">
          <tr><td align="center" style="border-radius:8px;background:${b.emailBrand.surface2};border:1px solid ${b.emailBrand.border};">
            <a href="{{app_url}}" target="_blank" rel="noopener noreferrer" style="display:inline-block;padding:10px 20px;font-family:${c};font-size:14px;font-weight:600;color:${b.emailBrand.text};text-decoration:none;">อ่านบทความทั้งหมด</a>
          </td></tr>
        </table>
      </td></tr>
      <tr><td style="padding:20px 4px;text-align:center;font-size:12px;line-height:1.6;color:${b.emailBrand.text3};">
        <p style="margin:0 0 4px;">คุณได้รับอีเมลนี้เนื่องจากคุณเป็นสมาชิกของ ${b.APP_NAME}</p>
        <p style="margin:0;"><a href="{{unsubscribe_url}}" style="color:${b.emailBrand.primary};text-decoration:underline;">ยกเลิกการรับข่าวสารทางอีเมล</a></p>
      </td></tr>
    </table>
  </td></tr>
</table>
</body>
</html>`}];a.s(["SYSTEM_EMAIL_PRESETS",0,d])}];